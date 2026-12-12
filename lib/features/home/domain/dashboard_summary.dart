import '../../../core/database/app_database.dart';
import '../../../core/domain/enums.dart';
import '../../../core/utils/app_date.dart';

class CategorySpend {
  const CategorySpend({
    required this.categoryId,
    required this.name,
    required this.iconName,
    required this.colorValue,
    required this.amountMinor,
    required this.budgetMinor,
  });

  final String? categoryId;
  final String name;
  final String iconName;
  final int colorValue;
  final int amountMinor;
  final int budgetMinor;

  double get utilization =>
      budgetMinor <= 0 ? 0 : amountMinor / budgetMinor;
}

/// Pure calculation object — no Flutter, no database, easy to unit test.
class DashboardSummary {
  const DashboardSummary({
    required this.month,
    required this.expenseMinor,
    required this.incomeMinor,
    required this.todayExpenseMinor,
    required this.lifetimeBalanceMinor,
    required this.overallBudgetMinor,
    required this.categorySpend,
    required this.transactionCount,
  });

  final DateTime month;
  final int expenseMinor;
  final int incomeMinor;
  final int todayExpenseMinor;
  final int lifetimeBalanceMinor;
  final int overallBudgetMinor;
  final List<CategorySpend> categorySpend;
  final int transactionCount;

  int get netMinor => incomeMinor - expenseMinor;

  int get remainingBudgetMinor => overallBudgetMinor - expenseMinor;

  double get utilization => overallBudgetMinor <= 0
      ? 0
      : (expenseMinor / overallBudgetMinor).clamp(0.0, 1.0).toDouble();

  bool get hasBudget => overallBudgetMinor > 0;

  List<CategorySpend> get topCategories => [...categorySpend]
    ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
}

class DashboardCalculator {
  static DashboardSummary calculate({
    required DateTime month,
    required List<TransactionRow> monthTransactions,
    required List<TransactionRow> allTransactions,
    required List<BudgetRow> budgets,
    required List<CategoryRow> categories,
  }) {
    var expense = 0;
    var income = 0;
    var today = 0;
    final byCategory = <String?, int>{};

    for (final row in monthTransactions) {
      if (row.type.isExpense) {
        expense += row.amountMinor;
        byCategory[row.categoryId] =
            (byCategory[row.categoryId] ?? 0) + row.amountMinor;
        if (AppDate.isToday(
            DateTime.fromMillisecondsSinceEpoch(row.transactionDate))) {
          today += row.amountMinor;
        }
      } else {
        income += row.amountMinor;
      }
    }

    var lifetime = 0;
    for (final row in allTransactions) {
      lifetime += row.type.isIncome ? row.amountMinor : -row.amountMinor;
    }

    final budgetByCategory = <String, int>{
      for (final budget in budgets)
        if (budget.categoryId != null) budget.categoryId!: budget.amountMinor,
    };
    final overall = budgets
        .where((b) => b.categoryId == null)
        .fold<int>(0, (sum, b) => sum + b.amountMinor);

    final categoryLookup = {for (final c in categories) c.id: c};
    final spend = byCategory.entries.map((entry) {
      final category = categoryLookup[entry.key];
      return CategorySpend(
        categoryId: entry.key,
        name: category?.name ?? 'Uncategorised',
        iconName: category?.iconName ?? 'category',
        colorValue: category?.colorValue ?? 0xFF90A4AE,
        amountMinor: entry.value,
        budgetMinor: entry.key == null ? 0 : (budgetByCategory[entry.key] ?? 0),
      );
    }).toList();

    return DashboardSummary(
      month: month,
      expenseMinor: expense,
      incomeMinor: income,
      todayExpenseMinor: today,
      lifetimeBalanceMinor: lifetime,
      overallBudgetMinor: overall,
      categorySpend: spend,
      transactionCount: monthTransactions.length,
    );
  }
}
