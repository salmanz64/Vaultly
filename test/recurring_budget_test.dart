import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/features/budgets/domain/recurring_budget.dart';
import 'package:vaultly/features/budgets/viewmodels/budget_history_viewmodel.dart';

void main() {
  const template = RecurringBudget(
    scopeKey: 'cat_food',
    categoryId: 'cat_food',
    amountMinor: 400000,
    carryForward: true,
    startYear: 2026,
    startMonth: 6,
  );

  test('recurring template applies from its start month onward', () {
    expect(template.appliesTo(DateTime(2026, 5)), isFalse);
    expect(template.appliesTo(DateTime(2026, 6)), isTrue);
    expect(template.appliesTo(DateTime(2026, 12)), isTrue);
    expect(template.appliesTo(DateTime(2027, 1)), isTrue);
  });

  test('template survives JSON round trip', () {
    final restored = RecurringBudget.fromJson(template.toJson());
    expect(restored.scopeKey, 'cat_food');
    expect(restored.amountMinor, 400000);
    expect(restored.carryForward, isTrue);
    expect(restored.startMonth, 6);
  });

  test('monthly history derives remaining balance', () {
    final within = MonthlyBudgetHistory(
      month: DateTime(2026, 6),
      budgetMinor: 400000,
      spentMinor: 150000,
    );
    final over = MonthlyBudgetHistory(
      month: DateTime(2026, 5),
      budgetMinor: 400000,
      spentMinor: 450000,
    );
    expect(within.remainingMinor, 250000);
    expect(within.withinLimit, isTrue);
    expect(over.remainingMinor, -50000);
    expect(over.withinLimit, isFalse);
  });
}
