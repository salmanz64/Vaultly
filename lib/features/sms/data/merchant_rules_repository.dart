import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/merchant_mappings_dao.dart';
import '../../../core/domain/enums.dart';
import '../domain/merchant_categorizer.dart';

/// Manages the configurable merchant → category rules, including rules learned
/// from the user's confirmation decisions.
class MerchantRulesRepository {
  MerchantRulesRepository(this._db);

  final AppDatabase _db;
  MerchantMappingsDao get _dao => _db.merchantMappingsDao;
  static const _uuid = Uuid();

  Stream<List<MerchantMappingRow>> watchAll() => _dao.watchAll();

  Future<void> createRule({
    required String merchantKey,
    required String displayName,
    required String categoryId,
    double confidence = 1.0,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final key = MerchantCategorizer.compact(merchantKey);
    if (key.isEmpty) return;
    await _dao.upsert(
      MerchantMappingsCompanion(
        id: Value(_uuid.v4()),
        merchantKey: Value(key),
        displayName: Value(displayName.trim()),
        categoryId: Value(categoryId),
        source: Value(MerchantSource.user),
        confidence: Value(confidence.clamp(0.0, 1.0).toDouble()),
        useCount: const Value(0),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> updateRule(MerchantMappingRow rule, String categoryId) =>
      _dao.upsert(
        MerchantMappingsCompanion(
          id: Value(rule.id),
          merchantKey: Value(rule.merchantKey),
          displayName: Value(rule.displayName),
          categoryId: Value(categoryId),
          source: Value(rule.source),
          confidence: Value(rule.confidence),
          useCount: Value(rule.useCount),
          createdAt: Value(rule.createdAt),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

  Future<void> deleteRule(String id) => _dao.deleteById(id);

  /// Called only after the user explicitly confirms a category for a merchant.
  /// Never called from automatic parsing, so uncertain guesses stay uncertain.
  Future<void> learn(String merchant, String categoryId) async {
    final key = MerchantCategorizer.compact(merchant);
    if (key.isEmpty) return;
    final existing = await _dao.find(key);
    final now = DateTime.now().millisecondsSinceEpoch;

    if (existing == null) {
      await _dao.upsert(
        MerchantMappingsCompanion(
          id: Value(_uuid.v4()),
          merchantKey: Value(key),
          displayName: Value(merchant.trim()),
          categoryId: Value(categoryId),
          source: Value(MerchantSource.learned),
          confidence: const Value(1.0),
          useCount: const Value(1),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      return;
    }

    await _dao.upsert(
      MerchantMappingsCompanion(
        id: Value(existing.id),
        merchantKey: Value(existing.merchantKey),
        displayName: Value(existing.displayName),
        categoryId: Value(categoryId),
        source: Value(
          existing.source == MerchantSource.builtIn
              ? MerchantSource.learned
              : existing.source,
        ),
        confidence: Value(
          (existing.confidence + 0.05).clamp(0.0, 1.0).toDouble(),
        ),
        useCount: Value(existing.useCount + 1),
        createdAt: Value(existing.createdAt),
        updatedAt: Value(now),
      ),
    );
  }
}
