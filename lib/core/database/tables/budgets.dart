import 'package:drift/drift.dart';

import 'categories.dart';

@DataClassName('BudgetRow')
@TableIndex(name: 'idx_budget_scope', columns: {#scopeKey, #year, #month}, unique: true)
@TableIndex(name: 'idx_budget_period', columns: {#year, #month})
class Budgets extends Table {
  TextColumn get id => text()();

  /// `scopeKey` is either a category id or `'__overall__'`. It gives us a
  /// unique constraint that also works for the overall budget (SQLite treats
  /// NULLs as distinct in UNIQUE indexes).
  TextColumn get scopeKey => text()();
  TextColumn get categoryId => text()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.cascade)();
  IntColumn get year => integer()();
  IntColumn get month => integer()();
  IntColumn get amountMinor => integer()();
  BoolColumn get carryForward => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
