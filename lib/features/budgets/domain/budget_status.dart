import '../../../core/database/app_database.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money.dart';

enum BudgetThreshold { none, warning75, warning90, reached100, exceeded }

extension BudgetThresholdX on BudgetThreshold {
  String get label => switch (this) {
        BudgetThreshold.none => 'On track',
        BudgetThreshold.warning75 => '75% used',
        BudgetThreshold.warning90 => '90% used',
        BudgetThreshold.reached100 => 'Budget reached',
        BudgetThreshold.exceeded => 'Over budget',
      };

  String get message => switch (this) {
        BudgetThreshold.none => 'Your spending is within a healthy range.',
        BudgetThreshold.warning75 => 'You have used three quarters of this budget.',
        BudgetThreshold.warning90 => 'Only a little of this budget is left.',
        BudgetThreshold.reached100 => 'You have reached this budget.',
        BudgetThreshold.exceeded => 'You have exceeded this budget.',
      };

  int get level => switch (this) {
        BudgetThreshold.none => 0,
        BudgetThreshold.warning75 => 1,
        BudgetThreshold.warning90 => 2,
        BudgetThreshold.reached100 => 3,
        BudgetThreshold.exceeded => 4,
      };
}

/// A budget plus all derived values for a specific month. Pure Dart so the
/// threshold/carry-forward rules are unit-testable without Flutter or SQLite.
class BudgetSnapshot {
  const BudgetSnapshot({
    required this.budget,
    required this.name,
    required this.iconName,
    required this.colorValue,
    required this.isOverall,
    required this.spentMinor,
    required this.baseBudgetMinor,
    required this.carriedInMinor,
  });

  final BudgetRow budget;
  final String name;
  final String iconName;
  final int colorValue;
  final bool isOverall;
  final int spentMinor;
  final int baseBudgetMinor;
  final int carriedInMinor;

  int get effectiveBudgetMinor => baseBudgetMinor + carriedInMinor;

  int get remainingMinor => effectiveBudgetMinor - spentMinor;

  double get utilization => effectiveBudgetMinor <= 0
      ? 0
      : (spentMinor / effectiveBudgetMinor).clamp(0.0, 1.0).toDouble();

  double get rawUtilization =>
      effectiveBudgetMinor <= 0 ? 0 : spentMinor / effectiveBudgetMinor;

  BudgetThreshold get threshold {
    if (effectiveBudgetMinor <= 0) return BudgetThreshold.none;
    if (spentMinor > effectiveBudgetMinor) return BudgetThreshold.exceeded;
    if (spentMinor == effectiveBudgetMinor) return BudgetThreshold.reached100;
    if (rawUtilization >= 0.9) return BudgetThreshold.warning90;
    if (rawUtilization >= 0.75) return BudgetThreshold.warning75;
    return BudgetThreshold.none;
  }

  bool get hasWarning => threshold.level > 0;

  String get periodKey => AppDate.budgetPeriodKey(
        DateTime(budget.year, budget.month),
      );

  String get alertKey =>
      '$periodKey:${isOverall ? '__overall__' : budget.categoryId}';
}

class BudgetCalculator {
  /// Builds snapshots for the requested month.
  ///
  /// Carry-forward is opt-in per budget: when enabled, unused funds from the
  /// previous month's *same scope* are added to this month's effective limit.
  static List<BudgetSnapshot> calculate({
    required DateTime month,
    required List<BudgetRow> currentBudgets,
    required List<BudgetRow> previousBudgets,
    required int overallSpentMinor,
    required int previousOverallSpentMinor,
    required Map<String, int> categorySpendMinor,
    required Map<String, int> previousCategorySpendMinor,
    required List<CategoryRow> categories,
  }) {
    final categoryLookup = {for (final c in categories) c.id: c};
    final previousByScope = {for (final b in previousBudgets) b.scopeKey: b};
    final snapshots = <BudgetSnapshot>[];

    for (final budget in currentBudgets) {
      final isOverall = budget.categoryId == null;
      final category = categoryLookup[budget.categoryId];
      final spent = isOverall
          ? overallSpentMinor
          : (categorySpendMinor[budget.categoryId] ?? 0);
      final previous = previousByScope[budget.scopeKey];
      final previousSpent = isOverall
          ? previousOverallSpentMinor
          : (previousCategorySpendMinor[budget.categoryId] ?? 0);
      final carried = budget.carryForward && previous != null
          ? (previous.amountMinor - previousSpent)
              .clamp(0, previous.amountMinor)
              .toInt()
          : 0;

      snapshots.add(
        BudgetSnapshot(
          budget: budget,
          name: isOverall ? 'Overall monthly budget' : (category?.name ?? 'Category'),
          iconName: isOverall ? 'savings' : (category?.iconName ?? 'category'),
          colorValue: isOverall ? 0xFF0B6E63 : (category?.colorValue ?? 0xFF90A4AE),
          isOverall: isOverall,
          spentMinor: spent,
          baseBudgetMinor: budget.amountMinor,
          carriedInMinor: carried,
        ),
      );
    }

    // Overall first, then categories alphabetically.
    snapshots.sort((a, b) {
      if (a.isOverall != b.isOverall) return a.isOverall ? -1 : 1;
      return a.name.compareTo(b.name);
    });
    return snapshots;
  }

  static String formatThresholdMessage(BudgetSnapshot snapshot) =>
      '${snapshot.name}: ${snapshot.threshold.label}. '
      '${Money.format(snapshot.spentMinor)} of '
      '${Money.format(snapshot.effectiveBudgetMinor)} used.';
}
