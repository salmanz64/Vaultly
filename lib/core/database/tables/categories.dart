import 'package:drift/drift.dart';

import '../converters.dart';

@DataClassName('CategoryRow')
@TableIndex(name: 'idx_categories_type', columns: {#type})
@TableIndex(name: 'idx_categories_archived', columns: {#isArchived})
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get iconName => text()();
  IntColumn get colorValue => integer()();
  TextColumn get type => text().map(const TransactionTypeConverter())();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
