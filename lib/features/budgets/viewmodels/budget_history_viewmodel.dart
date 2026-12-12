import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/budgets_dao.dart';
import '../../../core/domain/enums.dart';
import '../../../core/utils/app_date.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import 'budgets_viewmodel.dart';

class MonthlyBudgetHistory {
  const MonthlyBudgetHistory({
    required this.month,
    required this.budgetMinor,
    required this.spentMinor,
  });

  final DateTime month;
  final int budgetMinor;
  final int spentMinor;

  bool get hasBudget => budgetMinor > 0;
  int get remainingMinor => budgetMinor - spentMinor;
  bool get withinLimit => remainingMinor >= 0;

  double get utilization =>
      budgetMinor <= 0 ? 0 : (spentMinor / budgetMinor).clamp(0.0, 1.0).toDouble();
}

final budgetHistoryScopeProvider =
    NotifierProvider<BudgetHistoryScopeNotifier, String>(
  BudgetHistoryScopeNotifier.new,
);

class BudgetHistoryScopeNotifier extends Notifier<String> {
  @override
  String build() => BudgetsDao.overallScope;

  void select(String scope) => state = scope;
}

/// Budget vs spend for the last six months, including the selected one.
/// Can show the overall budget or any single category; uses effective budgets
/// so recurring templates appear here too.
final monthlyBudgetHistoryProvider = Provider<List<MonthlyBudgetHistory>>((ref) {
  final selected = ref.watch(selectedMonthProvider);
  final scope = ref.watch(budgetHistoryScopeProvider);
  final isOverall = scope == BudgetsDao.overallScope;
  final result = <MonthlyBudgetHistory>[];

  for (var offset = 0; offset < 6; offset++) {
    final month = AppDate.shiftMonth(AppDate.monthStart(selected), -offset);
    final rows =
        ref.watch(transactionsForMonthProvider(month)).value ?? const [];
    final budgets =
        ref.watch(effectiveBudgetsProvider(month)).value ?? const <BudgetRow>[];

    final spent = rows
        .where(
          (row) =>
              row.type.isExpense &&
              (isOverall || row.categoryId == scope),
        )
        .fold<int>(0, (sum, row) => sum + row.amountMinor);
    final budget = budgets
        .where(
          (row) =>
              isOverall ? row.categoryId == null : row.categoryId == scope,
        )
        .fold<int>(0, (sum, row) => sum + row.amountMinor);

    result.add(
      MonthlyBudgetHistory(
        month: month,
        budgetMinor: budget,
        spentMinor: spent,
      ),
    );
  }
  return result;
});
