import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/notifications/notification_service.dart';
import '../../settings/data/preferences_repository.dart';
import '../../settings/viewmodels/settings_viewmodel.dart';
import '../domain/budget_status.dart';
import 'budgets_viewmodel.dart';

/// Watches budget snapshots and posts a local notification when a budget
/// crosses a threshold. The last notified level is stored locally so a user is
/// notified once per threshold, not on every rebuild or app launch.
final budgetAlertWatcherProvider = Provider<BudgetAlertWatcher>((ref) {
  final watcher = BudgetAlertWatcher(ref);

  ref.listen<List<BudgetSnapshot>>(budgetSnapshotsProvider, (previous, next) {
    watcher.check(next);
  });
  ref.listen<AsyncValue<AppPreferences>>(
    preferencesControllerProvider,
    (previous, next) {
      final prefs = next.value;
      if (prefs != null) watcher.check(ref.read(budgetSnapshotsProvider));
    },
  );
  ref.onDispose(watcher.dispose);
  return watcher;
});

class BudgetAlertWatcher {
  BudgetAlertWatcher(this._ref);

  final Ref _ref;
  bool _checking = false;

  static String _key(String alertKey) => 'budget_alert_level:$alertKey';

  static int _notificationId(String alertKey) => alertKey.codeUnits.fold<int>(
        0,
        (sum, code) => (sum + code) % 100000,
      );

  Future<void> dispose() async {}

  Future<void> check(List<BudgetSnapshot> snapshots) async {
    if (_checking) return;
    _checking = true;
    try {
      final prefs = _ref.read(preferencesControllerProvider).value;
      if (prefs == null || !prefs.notifyBudgetWarnings) return;
      final repo = _ref.read(preferencesRepositoryProvider);

      for (final snapshot in snapshots) {
        final key = _key(snapshot.alertKey);
        final level = snapshot.threshold.level;
        final stored = await repo.getValue<int>(
          key,
          (raw) => raw is int ? raw : 0,
        );

        if (level == 0) {
          if (stored != null && stored != 0) {
            await repo.setValue<int>(key, 0);
          }
          continue;
        }
        if (stored != null && stored >= level) continue;

        await _ref.read(notificationServiceProvider).showBudgetAlert(
              id: _notificationId(snapshot.alertKey),
              title: '${snapshot.name}: ${snapshot.threshold.label}',
              body: BudgetCalculator.formatThresholdMessage(snapshot),
            );
        await repo.setValue<int>(key, level);
      }
    } catch (_) {
      // Notification failures must never break budget tracking.
    } finally {
      _checking = false;
    }
  }
}
