import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/di/providers.dart';
import '../data/merchant_rules_repository.dart';
import '../data/sms_channel.dart';
import '../data/sms_repository.dart';
import '../domain/merchant_categorizer.dart';
import '../../settings/viewmodels/settings_viewmodel.dart';

final smsChannelProvider = Provider<SmsChannel>((ref) => const SmsChannel());

final smsRepositoryProvider = Provider<SmsRepository>(
  (ref) => SmsRepository(db: ref.watch(appDatabaseProvider)),
);

final merchantCategorizerProvider =
    Provider<MerchantCategorizer>((ref) => const MerchantCategorizer());

final merchantRulesRepositoryProvider = Provider<MerchantRulesRepository>(
  (ref) => MerchantRulesRepository(ref.watch(appDatabaseProvider)),
);

final pendingTransactionsProvider =
    StreamProvider<List<TransactionRow>>((ref) {
  return ref.watch(transactionsRepositoryProvider).watchPending();
});

final smsMappingsProvider = StreamProvider<List<MerchantMappingRow>>((ref) {
  return ref.watch(merchantMappingsDaoProvider).watchAll();
});

final smsPermissionProvider = FutureProvider<bool>((ref) async {
  final granted = await ref.watch(smsChannelProvider).hasPermission();
  return granted;
});

final pendingReviewCountProvider = StreamProvider<int>((ref) {
  return ref.watch(smsRecordsDaoProvider).watchPendingCount().map((count) => count);
});

/// Permission + scanning + live observation, all opt-in.
final smsControllerProvider = Provider<SmsController>((ref) {
  return SmsController(ref);
});

class SmsController {
  SmsController(this._ref);

  final Ref _ref;

  SmsChannel get _channel => _ref.read(smsChannelProvider);
  SmsRepository get _repository => _ref.read(smsRepositoryProvider);

  bool get isSupported => _channel.isSupported;

  /// Only call after showing the in-app explanation screen.
  Future<bool> requestPermission() async {
    final granted = await _channel.requestPermission();
    _ref.invalidate(smsPermissionProvider);
    if (granted) {
      await _channel.startObserving();
      await scanRecent();
    }
    return granted;
  }

  /// One-time backfill of recent eligible messages (bounded by the
  /// user-configurable SMS backfill window, default 90 days).
  Future<int> scanRecent() async {
    if (!await _channel.hasPermission()) return 0;
    final prefs = await _ref.read(preferencesControllerProvider.future);
    final messages = await _channel.readRecent(
      limit: 150,
      since: DateTime.now().subtract(Duration(days: prefs.smsBackfillDays)),
    );
    final detected = await _repository.processAll(messages);
    if (detected > 0 && await _wantsDetectedAlerts()) {
      await _ref
          .read(notificationServiceProvider)
          .showDetectedTransactions(detected);
    }
    return detected;
  }

  Future<bool> _wantsDetectedAlerts() async {
    final prefs = await _ref.read(preferencesControllerProvider.future);
    return prefs.notifyDetectedTransactions;
  }

  Future<void> stopObserving() => _channel.stopObserving();
}

/// Subscribes to newly arriving SMS while SMS tracking is enabled. Watching
/// this provider from the app root keeps detection working on every tab.
final incomingSmsProvider = StreamProvider<SmsProcessingResult>((ref) async* {
  final prefs = await ref.read(preferencesControllerProvider.future);
  if (!prefs.smsTrackingEnabled) return;

  final channel = ref.watch(smsChannelProvider);
  if (!await channel.hasPermission()) return;
  await channel.startObserving();
  // Backfill messages that arrived while the app was closed.
  await ref.read(smsControllerProvider).scanRecent();

  yield* channel.watchIncoming().asyncMap((message) async {
    final result = await ref.read(smsRepositoryProvider).process(message);
    if (result == SmsProcessingResult.detected) {
      final current = ref.read(preferencesControllerProvider).value;
      if (current?.notifyDetectedTransactions ?? false) {
        final count = ref.read(pendingReviewCountProvider).value ?? 0;
        await ref
            .read(notificationServiceProvider)
            .showDetectedTransactions(count);
      }
    }
    return result;
  });
});
