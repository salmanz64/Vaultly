import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/budgets.dart';
import '../../utils/app_date.dart';

part 'budgets_dao.g.dart';

@DriftAccessor(tables: [Budgets])
class BudgetsDao extends DatabaseAccessor<AppDatabase> with _$BudgetsDaoMixin {
  BudgetsDao(super.db);

  static const String overallScope = '__overall__';

  Stream<List<BudgetRow>> watchForMonth(DateTime month) =>
      (select(budgets)
            ..where((t) => t.year.equals(month.year) & t.month.equals(month.month))
            ..orderBy([(t) => OrderingTerm.asc(t.scopeKey)]))
          .watch();

  Future<List<BudgetRow>> forMonth(DateTime month) =>
      (select(budgets)
            ..where((t) => t.year.equals(month.year) & t.month.equals(month.month)))
          .get();

  Future<BudgetRow?> findScope(String scopeKey, DateTime month) =>
      (select(budgets)
            ..where((t) =>
                t.scopeKey.equals(scopeKey) &
                t.year.equals(month.year) &
                t.month.equals(month.month)))
          .getSingleOrNull();

  Future<BudgetRow?> overall(DateTime month) => findScope(overallScope, month);

  Future<void> upsert(BudgetsCompanion companion) =>
      into(budgets).insert(companion, mode: InsertMode.insertOrReplace);

  Future<void> setOverall(DateTime month, int amountMinor,
          {bool carryForward = false}) =>
      upsert(BudgetsCompanion(
        id: Value('budget_overall_${AppDate.budgetPeriodKey(month)}'),
        scopeKey: const Value(overallScope),
        categoryId: const Value(null),
        year: Value(month.year),
        month: Value(month.month),
        amountMinor: Value(amountMinor),
        carryForward: Value(carryForward),
        createdAt: Value(DateTime.now().millisecondsSinceEpoch),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ));

  Future<int> deleteById(String id) =>
      (delete(budgets)..where((t) => t.id.equals(id))).go();
}
