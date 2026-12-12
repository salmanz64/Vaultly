import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/categories.dart';
import '../../domain/enums.dart';

part 'categories_dao.g.dart';

@DriftAccessor(tables: [Categories])
class CategoriesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoriesDaoMixin {
  CategoriesDao(super.db);

  Stream<List<CategoryRow>> watchAll({bool includeArchived = false}) {
    final query = select(categories);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    query.orderBy([
      (t) => OrderingTerm.asc(t.type),
      (t) => OrderingTerm.asc(t.name),
    ]);
    return query.watch();
  }

  Stream<List<CategoryRow>> watchByType(TransactionType type) =>
      (select(categories)
            ..where(
              (t) => t.type.equals(type.name) & t.isArchived.equals(false),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch();

  Future<List<CategoryRow>> getAll() => select(categories).get();

  Future<CategoryRow?> findById(String id) =>
      (select(categories)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> count() async => (await select(categories).get()).length;

  Future<void> insertCategory(CategoriesCompanion companion) =>
      into(categories).insert(companion, mode: InsertMode.insertOrReplace);

  Future<bool> updateCategory(CategoryRow category) =>
      update(categories).replace(category);

  Future<int> deleteCategory(String id) =>
      (delete(categories)..where((t) => t.id.equals(id))).go();

  Future<void> archiveCategory(String id, {required bool archived}) =>
      (update(categories)..where((t) => t.id.equals(id))).write(
            CategoriesCompanion(
              isArchived: Value(archived),
              updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
            ),
          );
}
