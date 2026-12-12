import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/database/app_database.dart';
import 'package:vaultly/core/domain/enums.dart';
import 'package:vaultly/features/home/domain/dashboard_summary.dart';

TransactionRow _txn({
  required String id,
  required TransactionType type,
  required int amountMinor,
  required DateTime date,
  String? categoryId,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return TransactionRow(
    id: id,
    title: id,
    amountMinor: amountMinor,
    type: type,
    categoryId: categoryId,
    paymentMethod: PaymentMethod.upi,
    merchantName: null,
    description: null,
    notes: null,
    transactionDate: date.millisecondsSinceEpoch,
    source: TransactionSource.manual,
    referenceId: null,
    dedupeKey: null,
    smsRecordId: null,
    confidence: null,
    isConfirmed: true,
    isIgnored: false,
    createdAt: now,
    updatedAt: now,
  );
}

CategoryRow _category(String id, String name, int color) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return CategoryRow(
    id: id,
    name: name,
    iconName: 'category',
    colorValue: color,
    type: TransactionType.expense,
    isDefault: true,
    isArchived: false,
    createdAt: now,
    updatedAt: now,
  );
}

BudgetRow _budget(String id, String scope, String? categoryId, int amount) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return BudgetRow(
    id: id,
    scopeKey: scope,
    categoryId: categoryId,
    year: DateTime.now().year,
    month: DateTime.now().month,
    amountMinor: amount,
    carryForward: false,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  final month = DateTime(DateTime.now().year, DateTime.now().month);
  final today = DateTime.now();

  test('computes income, expense, savings and today spend', () {
    final rows = [
      _txn(id: 'a', type: TransactionType.income, amountMinor: 500000, date: month),
      _txn(id: 'b', type: TransactionType.expense, amountMinor: 120000, date: today, categoryId: 'cat_food'),
      _txn(id: 'c', type: TransactionType.expense, amountMinor: 30000, date: month, categoryId: 'cat_food'),
    ];
    final summary = DashboardCalculator.calculate(
      month: month,
      monthTransactions: rows,
      allTransactions: rows,
      budgets: [_budget('b1', '__overall__', null, 400000)],
      categories: [_category('cat_food', 'Food & Dining', 0xFFFF8A65)],
    );

    expect(summary.incomeMinor, 500000);
    expect(summary.expenseMinor, 150000);
    expect(summary.todayExpenseMinor, 120000);
    expect(summary.lifetimeBalanceMinor, 350000);
    expect(summary.remainingBudgetMinor, 250000);
    expect(summary.utilization, closeTo(0.375, 0.001));
    expect(summary.transactionCount, 3);
  });

  test('groups category spend and applies category budgets', () {
    final rows = [
      _txn(id: 'a', type: TransactionType.expense, amountMinor: 100000, date: month, categoryId: 'cat_food'),
      _txn(id: 'b', type: TransactionType.expense, amountMinor: 50000, date: month, categoryId: 'cat_food'),
      _txn(id: 'c', type: TransactionType.expense, amountMinor: 20000, date: month),
    ];
    final summary = DashboardCalculator.calculate(
      month: month,
      monthTransactions: rows,
      allTransactions: rows,
      budgets: [_budget('b1', 'cat_food', 'cat_food', 200000)],
      categories: [_category('cat_food', 'Food & Dining', 0xFFFF8A65)],
    );

    final food = summary.categorySpend.singleWhere((s) => s.categoryId == 'cat_food');
    expect(food.amountMinor, 150000);
    expect(food.budgetMinor, 200000);
    expect(food.utilization, closeTo(0.75, 0.001));

    final uncategorised = summary.categorySpend.singleWhere((s) => s.categoryId == null);
    expect(uncategorised.name, 'Uncategorised');
    expect(uncategorised.amountMinor, 20000);
    expect(summary.topCategories.first.categoryId, 'cat_food');
  });

  test('handles empty months without dividing by zero', () {
    final summary = DashboardCalculator.calculate(
      month: month,
      monthTransactions: const [],
      allTransactions: const [],
      budgets: const [],
      categories: const [],
    );
    expect(summary.expenseMinor, 0);
    expect(summary.utilization, 0);
    expect(summary.hasBudget, isFalse);
    expect(summary.categorySpend, isEmpty);
  });
}
