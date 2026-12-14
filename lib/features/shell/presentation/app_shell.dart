import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_strings.dart';
import '../../analytics/presentation/analytics_screen.dart';
import '../../budgets/presentation/budgets_screen.dart';
import '../../home/presentation/home_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../transactions/presentation/add_transaction_sheet.dart';
import '../../transactions/presentation/transactions_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.account_balance_wallet_outlined),
      selectedIcon: Icon(Icons.account_balance_wallet_rounded),
      label: AppStrings.home,
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long_rounded),
      label: AppStrings.transactions,
    ),
    NavigationDestination(
      icon: Icon(Icons.savings_outlined),
      selectedIcon: Icon(Icons.savings_rounded),
      label: AppStrings.budgets,
    ),
    NavigationDestination(
      icon: Icon(Icons.insert_chart_outlined_rounded),
      selectedIcon: Icon(Icons.insert_chart_rounded),
      label: AppStrings.analytics,
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings_rounded),
      label: AppStrings.settings,
    ),
  ];

  static const _pages = [
    HomeScreen(),
    TransactionsScreen(),
    BudgetsScreen(),
    AnalyticsScreen(),
    SettingsScreen(),
  ];

  void _openAddSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const TransactionFormSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            brightness == Brightness.dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        // Full top inset: content must never sit under the clock, battery or
        // notification icons (including punch-hole/notch cameras).
        body: SafeArea(
          child: IndexedStack(
            index: _index,
            children: [
              for (var i = 0; i < _pages.length; i++)
                AnimatedOpacity(
                  opacity: _index == i ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: _pages[i],
                ),
            ],
          ),
        ),
        floatingActionButton: (_index == 0 || _index == 1)
            ? FloatingActionButton.extended(
                onPressed: _openAddSheet,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add entry'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: _destinations,
        ),
      ),
    );
  }
}
