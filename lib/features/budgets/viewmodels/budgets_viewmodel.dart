import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/budgets_dao.dart';
import '../../../core/di/providers.dart';
import '../../../core/domain/enums.dart';
import '../../../core/utils/app_date.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../domain/budget_status.dart';
import '../domain/recurring_budget.dart';

final recurringBudgetsProvider = FutureProvider<List<RecurringBudget>>((ref) {
  return ref.watch(budgetsRepositoryProvider).recurringAll();
});

/// Explicit budgets for a month plus any recurring templates that apply.
/// A template never overrides a budget the user set explicitly for that month.
final effectiveBudgetsProvider =
    FutureProvider.family<List<BudgetRow>, DateTime>((ref, month) async {
  final explicit =
      (await ref.watch(budgetsForMonthProvider(month).future)).toList();
  final templates = await ref.watch(recurringBudgetsProvider.future);
  final covered = explicit.map((budget) => budget.scopeKey).toSet();
  final now = DateTime.now().millisecondsSinceEpoch;

  for (final template in templates) {
    if (covered.contains(template.scopeKey) ||
        !template.appliesTo(month)) {
      continue;
    }
    final isOverall = template.scopeKey == BudgetsDao.overallScope;
    explicit.add(
      BudgetRow(
        id: 'recurring_${template.scopeKey}_${AppDate.budgetPeriodKey(month)}',
        scopeKey: template.scopeKey,
        categoryId: isOverall ? null : template.scopeKey,
        year: month.year,
        month: month.month,
        amountMinor: template.amountMinor,
        carryForward: template.carryForward,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
  return explicit;
});

/// All budgets for the selected month, with spend joined from transactions and
/// carry-forward resolved from the previous month. Rebuilds automatically when
/// any transaction is added, edited or deleted.
final budgetSnapshotsProvider = Provider<List<BudgetSnapshot>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final previousMonth = AppDate.previousMonth(month);

  final rows = ref.watch(transactionsForMonthProvider(month)).value ?? const [];
  final previousRows =
      ref.watch(transactionsForMonthProvider(previousMonth)).value ?? const [];
  final budgets =
      ref.watch(effectiveBudgetsProvider(month)).value ?? const <BudgetRow>[];
  final previousBudgets =
      ref.watch(effectiveBudgetsProvider(previousMonth)).value ??
          const <BudgetRow>[];
  final categories = ref.watch(categoriesProvider).value ?? const [];

  var overallSpent = 0;
  var previousOverallSpent = 0;
  final categorySpend = <String, int>{};
  final previousCategorySpend = <String, int>{};

  for (final row in rows) {
    if (!row.type.isExpense) continue;
    overallSpent += row.amountMinor;
    if (row.categoryId != null) {
      categorySpend[row.categoryId!] =
          (categorySpend[row.categoryId!] ?? 0) + row.amountMinor;
    }
  }
  for (final row in previousRows) {
    if (!row.type.isExpense) continue;
    previousOverallSpent += row.amountMinor;
    if (row.categoryId != null) {
      previousCategorySpend[row.categoryId!] =
          (previousCategorySpend[row.categoryId!] ?? 0) + row.amountMinor;
    }
  }

  return BudgetCalculator.calculate(
    month: month,
    currentBudgets: budgets,
    previousBudgets: previousBudgets,
    overallSpentMinor: overallSpent,
    previousOverallSpentMinor: previousOverallSpent,
    categorySpendMinor: categorySpend,
    previousCategorySpendMinor: previousCategorySpend,
    categories: categories,
  );
});

final overallBudgetProvider = Provider<BudgetSnapshot?>((ref) {
  final snapshots = ref.watch(budgetSnapshotsProvider);
  for (final snapshot in snapshots) {
    if (snapshot.isOverall) return snapshot;
  }
  return null;
});

final categoryBudgetSnapshotsProvider = Provider<List<BudgetSnapshot>>((ref) =>
    ref
        .watch(budgetSnapshotsProvider)
        .where((snapshot) => !snapshot.isOverall)
        .toList());
