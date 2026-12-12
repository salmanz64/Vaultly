import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'notification_messages.dart';

/// Thin wrapper around local notifications. No notification payload ever
/// leaves the device, and budgets are the only notification source in Phase 3.
class NotificationService {
  NotificationService(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  static const channelId = 'vaultly_budget_alerts';
  static const _detectedChannelId = 'vaultly_detected_transactions';
  static const _summaryChannelId = 'vaultly_monthly_summary';
  static const _detectedNotificationId = 2001;
  static const _summaryNotificationId = 2002;

  Future<void> initialize() async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: settings);
  }

  Future<bool?> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission();
  }

  Future<void> showBudgetAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    const android = AndroidNotificationDetails(
      channelId,
      'Budget alerts',
      channelDescription: 'Warnings when a budget nears or exceeds its limit',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: android),
    );
  }

  Future<void> showDetectedTransactions(int count) async {
    final message = NotificationMessages.detectedTransactions(count);
    const android = AndroidNotificationDetails(
      _detectedChannelId,
      'Detected transactions',
      channelDescription: 'Transactions found in SMS and awaiting review',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );
    await _plugin.show(
      id: _detectedNotificationId,
      title: message.title,
      body: message.body,
      notificationDetails: const NotificationDetails(android: android),
    );
  }

  Future<void> showMonthlySummary({
    required String title,
    required String body,
  }) async {
    const android = AndroidNotificationDetails(
      _summaryChannelId,
      'Monthly summaries',
      channelDescription: 'A recap of your previous month',
      importance: Importance.low,
      priority: Priority.low,
      icon: '@mipmap/ic_launcher',
    );
    await _plugin.show(
      id: _summaryNotificationId,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(android: android),
    );
  }
}

final notificationServiceProvider = Provider<NotificationService>(
  (ref) => NotificationService(FlutterLocalNotificationsPlugin()),
);
