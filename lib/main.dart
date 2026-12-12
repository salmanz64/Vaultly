import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'app.dart';
import 'core/notifications/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // DateFormat/NumberFormat with the 'en_IN' locale need their locale data
  // loaded explicitly. Without this, the first dashboard/analytics build
  // throws: "Locale data has not been initialized, call
  // initializeDateFormatting(<locale>)".
  await initializeDateFormatting('en_IN', null);
  await initializeDateFormatting('en_US', null);
  Intl.defaultLocale = 'en_IN';

  await NotificationService(FlutterLocalNotificationsPlugin()).initialize();
  runApp(const ProviderScope(child: VaultlyApp()));
}
