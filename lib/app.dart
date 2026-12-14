import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_strings.dart';
import 'core/domain/enums.dart';
import 'core/theme/app_theme.dart';
import 'features/budgets/viewmodels/budget_alerts.dart';
import 'features/onboarding/presentation/welcome_screen.dart';
import 'features/settings/presentation/app_lock_screen.dart';
import 'features/settings/viewmodels/app_lock_controller.dart';
import 'features/settings/data/preferences_repository.dart';
import 'features/settings/viewmodels/monthly_summary_watcher.dart';
import 'features/settings/viewmodels/settings_viewmodel.dart';
import 'features/shell/presentation/app_shell.dart';
import 'features/sms/viewmodels/sms_controller.dart';

class VaultlyApp extends ConsumerWidget {
  const VaultlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesControllerProvider);
    // Instantiate the watcher so budget threshold notifications work even
    // when the Budgets tab is not open.
    ref.watch(budgetAlertWatcherProvider);
    // Keep SMS observation alive across every tab when it is enabled.
    ref.watch(incomingSmsProvider);
    ref.watch(monthlySummaryWatcherProvider);
    final themeMode = preferences.value?.themeMode ?? AppThemeMode.system;
    final lockEnabled = ref.watch(appLockEnabledProvider).value ?? false;
    final unlocked = ref.watch(appUnlockedProvider);

    final Widget home;
    if (preferences.isLoading && !preferences.hasValue) {
      home = const Scaffold(body: SizedBox.shrink());
    } else {
      final prefs = preferences.value ?? AppPreferences.defaults;
      if (!prefs.hasSeenWelcome) {
        home = WelcomeScreen(
          onContinue: () => ref
              .read(preferencesControllerProvider.notifier)
              .setHasSeenWelcome(true),
        );
      } else if (lockEnabled && !unlocked) {
        home = const AppLockScreen();
      } else {
        home = const AppShell();
      }
    }

    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      home: home,
    );
  }
}
