import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/categories_dao.dart';
import '../../../core/domain/enums.dart';

class CategoriesRepository {
  CategoriesRepository(this._db);

  final AppDatabase _db;
  CategoriesDao get _dao => _db.categoriesDao;
  static const _uuid = Uuid();

  Stream<List<CategoryRow>> watchAll({bool includeArchived = false}) =>
      _dao.watchAll(includeArchived: includeArchived);

  Stream<List<CategoryRow>> watchByType(TransactionType type) =>
      _dao.watchByType(type);

  Future<CategoryRow?> findById(String id) => _dao.findById(id);

  Future<void> create({
    required String name,
    required String iconName,
    required int colorValue,
    required TransactionType type,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _dao.insertCategory(
      CategoriesCompanion.insert(
        id: _uuid.v4(),
        name: name.trim(),
        iconName: iconName,
        colorValue: colorValue,
        type: type,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> update(CategoryRow category) => _dao.updateCategory(category);

  /// Deleting a category must never orphan transactions: everything is moved
  /// to [reassignToId] (or left uncategorised when null) in the same DB
  /// transaction that removes the category.
  Future<void> deleteSafely(String id, String? reassignToId) async {
    if (reassignToId == id) {
      throw ArgumentError.value(reassignToId, 'reassignToId', 'Cannot reassign to the deleted category');
    }
    await _db.transaction(() async {
      if (reassignToId != null) {
        await _db.transactionsDao.reassignCategory(id, reassignToId);
      }
      await _dao.deleteCategory(id);
    });
  }

  Future<void> setArchived(String id, {required bool archived}) =>
      _dao.archiveCategory(id, archived: archived);

  Future<int> count() => _dao.count();

  /// Used by the delete dialog to warn about affected transactions.
  Future<int> transactionCount(String categoryId) =>
      _db.transactionsDao.countForCategory(categoryId);
}
