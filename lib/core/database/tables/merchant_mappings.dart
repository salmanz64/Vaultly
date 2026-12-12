import 'package:drift/drift.dart';

import '../converters.dart';
import 'categories.dart';

@DataClassName('MerchantMappingRow')
@TableIndex(name: 'idx_merchant_key', columns: {#merchantKey}, unique: true)
class MerchantMappings extends Table {
  TextColumn get id => text()();
  TextColumn get merchantKey => text()();
  TextColumn get displayName => text()();
  TextColumn get categoryId => text()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.setNull)();
  TextColumn get source => text().map(const MerchantSourceConverter())();
  RealColumn get confidence => real().withDefault(const Constant(1.0))();
  IntColumn get useCount => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
