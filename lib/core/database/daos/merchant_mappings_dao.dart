import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/merchant_mappings.dart';
import '../../domain/enums.dart';

part 'merchant_mappings_dao.g.dart';

@DriftAccessor(tables: [MerchantMappings])
class MerchantMappingsDao extends DatabaseAccessor<AppDatabase>
    with _$MerchantMappingsDaoMixin {
  MerchantMappingsDao(super.db);

  Stream<List<MerchantMappingRow>> watchAll() =>
      (select(merchantMappings)
            ..orderBy([(t) => OrderingTerm.asc(t.merchantKey)]))
          .watch();

  Future<List<MerchantMappingRow>> getAll() => select(merchantMappings).get();

  Future<MerchantMappingRow?> find(String normalizedKey) =>
      (select(merchantMappings)
            ..where((t) => t.merchantKey.equals(normalizedKey)))
          .getSingleOrNull();

  Future<void> upsert(MerchantMappingsCompanion companion) =>
      into(merchantMappings)
          .insert(companion, mode: InsertMode.insertOrReplace);

  Future<void> learn(String normalizedKey, String displayName, String categoryId,
      {double confidence = 1.0}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return upsert(MerchantMappingsCompanion(
      id: Value('merchant_${normalizedKey.replaceAll(RegExp(r'[^a-z0-9]'), '_')}'),
      merchantKey: Value(normalizedKey),
      displayName: Value(displayName),
      categoryId: Value(categoryId),
      source: Value(MerchantSource.learned),
      confidence: Value(confidence),
      useCount: const Value(1),
      createdAt: Value(now),
      updatedAt: Value(now),
    ));
  }

  Future<void> recordUse(String normalizedKey) => customStatement(
        'UPDATE merchant_mappings SET use_count = use_count + 1, '
        'updated_at = ? WHERE merchant_key = ?',
        [DateTime.now().millisecondsSinceEpoch, normalizedKey],
      );

  Future<int> deleteById(String id) =>
      (delete(merchantMappings)..where((t) => t.id.equals(id))).go();
}
