import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/notifications/notification_messages.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/domain/enums.dart';
import '../../../core/utils/app_date.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../data/preferences_repository.dart';
import 'settings_viewmodel.dart';

/// Sends one recap notification for the previous month, once, when the app is
/// opened in a new month and monthly summaries are enabled.
final monthlySummaryWatcherProvider = Provider<MonthlySummaryWatcher>((ref) {
  final watcher = MonthlySummaryWatcher(ref);
  ref.listen<AsyncValue<AppPreferences>>(
    preferencesControllerProvider,
    (previous, next) {
      if (next.value?.notifyMonthlySummary ?? false) watcher.check();
    },
  );
  return watcher;
});

class MonthlySummaryWatcher {
  MonthlySummaryWatcher(this._ref);

  final Ref _ref;
  bool _running = false;

  Future<void> check() async {
    if (_running) return;
    _running = true;
    try {
      final prefs = _ref.read(preferencesControllerProvider).value;
      if (prefs == null || !prefs.notifyMonthlySummary) return;

      final lastMonth = AppDate.previousMonth(DateTime.now());
      final key =
          'monthly_summary_sent:${AppDate.budgetPeriodKey(lastMonth)}';
      final repo = _ref.read(preferencesRepositoryProvider);
      final sent = await repo.getValue<bool>(
        key,
        (raw) => raw is bool ? raw : false,
      );
      if (sent == true) return;

      final rows = await _ref.read(allTransactionsProvider.future);
      final categories = await _ref.read(categoriesProvider.future);
      final start = AppDate.monthStart(lastMonth).millisecondsSinceEpoch;
      final end =
          AppDate.nextMonthStart(lastMonth).millisecondsSinceEpoch;
      var income = 0;
      var expense = 0;
      final categorySpend = <String, int>{};

      for (final row in rows) {
        if (row.transactionDate < start || row.transactionDate >= end) continue;
        if (row.type.isIncome) {
          income += row.amountMinor;
        } else {
          expense += row.amountMinor;
          if (row.categoryId != null) {
            categorySpend[row.categoryId!] =
                (categorySpend[row.categoryId!] ?? 0) + row.amountMinor;
          }
        }
      }

      String? topCategory;
      if (categorySpend.isNotEmpty) {
        final topId = categorySpend.entries
            .reduce((a, b) => a.value > b.value ? a : b)
            .key;
        topCategory = categories
            .where((c) => c.id == topId)
            .map((c) => c.name)
            .cast<String?>()
            .firstOrNull;
      }

      final message = NotificationMessages.monthlySummary(
        month: AppDate.monthLabel(lastMonth),
        incomeMinor: income,
        expenseMinor: expense,
        topCategory: topCategory,
      );
      await _ref.read(notificationServiceProvider).showMonthlySummary(
            title: message.title,
            body: message.body,
          );
      await repo.setValue<bool>(key, true);
    } catch (_) {
      // A failed summary notification must never break the app.
    } finally {
      _running = false;
    }
  }
}
