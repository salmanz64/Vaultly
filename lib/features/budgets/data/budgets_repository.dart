import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/budgets_dao.dart';
import '../../../core/utils/app_date.dart';
import '../domain/recurring_budget.dart';

class BudgetsRepository {
  BudgetsRepository(this._db);

  final AppDatabase _db;
  BudgetsDao get _dao => _db.budgetsDao;

  Stream<List<BudgetRow>> watchForMonth(DateTime month) =>
      _dao.watchForMonth(month);

  Future<BudgetRow?> overall(DateTime month) => _dao.overall(month);

  Future<BudgetRow?> categoryBudget(String categoryId, DateTime month) =>
      _dao.findScope(categoryId, month);

  Future<void> setOverall(DateTime month, int amountMinor,
          {bool carryForward = false}) =>
      _dao.setOverall(month, amountMinor, carryForward: carryForward);

  Future<void> removeOverall(DateTime month) async {
    final budget = await overall(month);
    if (budget != null) await remove(budget.id);
  }

  Future<void> setCategoryBudget(
    String categoryId,
    DateTime month,
    int amountMinor, {
    bool carryForward = false,
  }) =>
      _dao.upsert(
        BudgetsCompanion(
          id: Value(
            'budget_${categoryId}_${AppDate.budgetPeriodKey(month)}',
          ),
          scopeKey: Value(categoryId),
          categoryId: Value(categoryId),
          year: Value(month.year),
          month: Value(month.month),
          amountMinor: Value(amountMinor),
          carryForward: Value(carryForward),
          createdAt: Value(DateTime.now().millisecondsSinceEpoch),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

  /// A zero amount removes the budget instead of storing a meaningless row.
  Future<void> setCategoryBudgetOrRemove(
    String categoryId,
    DateTime month,
    int amountMinor, {
    bool carryForward = false,
  }) async {
    if (amountMinor <= 0) {
      final existing = await categoryBudget(categoryId, month);
      if (existing != null) await remove(existing.id);
      return;
    }
    await setCategoryBudget(
      categoryId,
      month,
      amountMinor,
      carryForward: carryForward,
    );
  }

  Future<void> remove(String id) => _dao.deleteById(id);

  // --- Recurring templates -------------------------------------------------
  // Stored as one JSON value in user_preferences so no schema migration is
  // needed. Templates apply from the month they were created onward.

  static const _recurringKey = 'recurring_budgets';

  Future<List<RecurringBudget>> recurringAll() async {
    final raw = await _db.userPreferencesDao.getValue<List<dynamic>?>(
      _recurringKey,
      (value) => value is List ? value : null,
    );
    if (raw == null) return const [];
    return raw
        .whereType<Map>()
        .map((map) => RecurringBudget.fromJson(Map<String, dynamic>.from(map)))
        .toList();
  }

  Future<void> upsertRecurring(RecurringBudget template) async {
    final current = await recurringAll();
    current.removeWhere((item) => item.scopeKey == template.scopeKey);
    current.add(template);
    await _db.userPreferencesDao.setValue<List<Map<String, dynamic>>>(
      _recurringKey,
      current.map((item) => item.toJson()).toList(),
    );
  }

  Future<void> removeRecurring(String scopeKey) async {
    final current = await recurringAll();
    current.removeWhere((item) => item.scopeKey == scopeKey);
    await _db.userPreferencesDao.setValue<List<Map<String, dynamic>>>(
      _recurringKey,
      current.map((item) => item.toJson()).toList(),
    );
  }
}
