import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/domain/enums.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/database/app_database.dart';
import '../../analytics/domain/analytics_report.dart';
import '../domain/dashboard_summary.dart';

/// The month shown everywhere in the app. Changing it re-builds the dashboard,
/// transaction list and budget list together.
final selectedMonthProvider =
    NotifierProvider<SelectedMonthNotifier, DateTime>(SelectedMonthNotifier.new);

class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void next() => state = AppDate.shiftMonth(state, 1);

  void previous() => state = AppDate.shiftMonth(state, -1);

  void select(DateTime month) => state = DateTime(month.year, month.month);

  void resetToCurrentMonth() => state = DateTime(DateTime.now().year, DateTime.now().month);
}

final transactionsForMonthProvider =
    StreamProvider.family<List<TransactionRow>, DateTime>((ref, month) {
  return ref.watch(transactionsRepositoryProvider).watchForMonth(month);
});

final allTransactionsProvider = StreamProvider<List<TransactionRow>>((ref) {
  return ref.watch(transactionsRepositoryProvider).watchAllConfirmed();
});

final budgetsForMonthProvider =
    StreamProvider.family<List<BudgetRow>, DateTime>((ref, month) {
  return ref.watch(budgetsRepositoryProvider).watchForMonth(month);
});

final categoriesProvider = StreamProvider<List<CategoryRow>>((ref) {
  return ref.watch(categoriesRepositoryProvider).watchAll();
});

final recentTransactionsProvider = StreamProvider<List<TransactionRow>>((ref) {
  return ref.watch(transactionsRepositoryProvider).watchRecent(limit: 6);
});

/// Six-month income/expense trend for the dashboard sparkline.
final dashboardTrendProvider = Provider<AnalyticsReport>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final now = DateTime.now();
  final rows = ref.watch(allTransactionsProvider).value ?? const [];
  final categories = ref.watch(categoriesProvider).value ?? const [];
  return AnalyticsCalculator.compute(
    rows: rows,
    allRows: rows,
    startInclusive: AppDate.shiftMonth(AppDate.monthStart(month), -5),
    endExclusive: AppDate.nextMonthStart(month),
    categories: categories,
    now: now,
  );
});

/// Net (income - expense) per bank account id, from all confirmed transactions.
final bankNetProvider = Provider<Map<String, int>>((ref) {
  final rows = ref.watch(allTransactionsProvider).value ?? const [];
  final map = <String, int>{};
  for (final row in rows) {
    final id = row.bankAccountId;
    if (id == null) continue;
    final delta = row.type.isIncome ? row.amountMinor : -row.amountMinor;
    map[id] = (map[id] ?? 0) + delta;
  }
  return map;
});

final dashboardProvider = Provider<DashboardSummary>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final monthRows =
      ref.watch(transactionsForMonthProvider(month)).value ?? const [];
  final allRows = ref.watch(allTransactionsProvider).value ?? const [];
  final budgets = ref.watch(budgetsForMonthProvider(month)).value ?? const [];
  final categories = ref.watch(categoriesProvider).value ?? const [];

  return DashboardCalculator.calculate(
    month: month,
    monthTransactions: monthRows,
    allTransactions: allRows,
    budgets: budgets,
    categories: categories,
  );
});
