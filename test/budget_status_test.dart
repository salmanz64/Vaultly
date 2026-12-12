import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/database/app_database.dart';
import 'package:vaultly/core/domain/enums.dart';
import 'package:vaultly/features/budgets/domain/budget_status.dart';

BudgetRow _budget({
  required String scope,
  String? categoryId,
  required int amount,
  bool carryForward = false,
  int year = 2026,
  int month = 2,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return BudgetRow(
    id: '${scope}_$year-$month',
    scopeKey: scope,
    categoryId: categoryId,
    year: year,
    month: month,
    amountMinor: amount,
    carryForward: carryForward,
    createdAt: now,
    updatedAt: now,
  );
}

CategoryRow _category(String id, String name) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return CategoryRow(
    id: id,
    name: name,
    iconName: 'restaurant',
    colorValue: 0xFFFF8A65,
    type: TransactionType.expense,
    isDefault: true,
    isArchived: false,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  final current = _budget(scope: '__overall__', amount: 200000);
  final previous = _budget(
    scope: '__overall__',
    amount: 200000,
    year: 2026,
    month: 1,
  );

  test('adds unused previous budget when carry-forward is enabled', () {
    final withCarry = current.copyWith(carryForward: true);
    final snapshots = BudgetCalculator.calculate(
      month: DateTime(2026, 2),
      currentBudgets: [withCarry],
      previousBudgets: [previous],
      overallSpentMinor: 50000,
      previousOverallSpentMinor: 150000,
      categorySpendMinor: const {},
      previousCategorySpendMinor: const {},
      categories: const [],
    );
    expect(snapshots.single.baseBudgetMinor, 200000);
    expect(snapshots.single.carriedInMinor, 50000);
    expect(snapshots.single.effectiveBudgetMinor, 250000);
    expect(snapshots.single.remainingMinor, 200000);
  });

  test('never carries a negative leftover and ignores disabled carry-forward', () {
    final withCarry = current.copyWith(carryForward: true);
    final snapshots = BudgetCalculator.calculate(
      month: DateTime(2026, 2),
      currentBudgets: [withCarry, current],
      previousBudgets: [previous],
      overallSpentMinor: 0,
      previousOverallSpentMinor: 300000,
      categorySpendMinor: const {},
      previousCategorySpendMinor: const {},
      categories: const [],
    );
    // 200000 + 0 carried, and the disabled duplicate stays at base.
    expect(snapshots.first.carriedInMinor, 0);
    expect(snapshots.every((s) => s.effectiveBudgetMinor == 200000), isTrue);
  });

  test('maps spend to the correct threshold levels', () {
    final snapshots = [150000, 180000, 200000, 250000].map((spent) {
      return BudgetCalculator.calculate(
        month: DateTime(2026, 2),
        currentBudgets: [current],
        previousBudgets: const [],
        overallSpentMinor: spent,
        previousOverallSpentMinor: 0,
        categorySpendMinor: const {},
        previousCategorySpendMinor: const {},
        categories: const [],
      ).single;
    }).toList();

    expect(snapshots[0].threshold, BudgetThreshold.warning75);
    expect(snapshots[1].threshold, BudgetThreshold.warning90);
    expect(snapshots[2].threshold, BudgetThreshold.reached100);
    expect(snapshots[3].threshold, BudgetThreshold.exceeded);
    expect(snapshots[3].remainingMinor, -50000);
  });

  test('joins category spend and places overall first', () {
    final categoryBudget = _budget(
      scope: 'cat_food',
      categoryId: 'cat_food',
      amount: 100000,
    );
    final snapshots = BudgetCalculator.calculate(
      month: DateTime(2026, 2),
      currentBudgets: [categoryBudget, current],
      previousBudgets: const [],
      overallSpentMinor: 30000,
      previousOverallSpentMinor: 0,
      categorySpendMinor: const {'cat_food': 40000},
      previousCategorySpendMinor: const {},
      categories: [_category('cat_food', 'Food & Dining')],
    );

    expect(snapshots.first.isOverall, isTrue);
    final food = snapshots.last;
    expect(food.name, 'Food & Dining');
    expect(food.spentMinor, 40000);
    expect(food.remainingMinor, 60000);
    expect(food.threshold, BudgetThreshold.none);
  });
}
