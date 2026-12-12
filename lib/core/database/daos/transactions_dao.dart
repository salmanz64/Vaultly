import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/transactions.dart';
import '../../domain/enums.dart';
import '../../utils/app_date.dart';

part 'transactions_dao.g.dart';

@DriftAccessor(tables: [Transactions])
class TransactionsDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionsDaoMixin {
  TransactionsDao(super.db);

  Stream<List<TransactionRow>> watchRecent({int limit = 15}) =>
      (select(transactions)
            ..where((t) => t.isIgnored.equals(false) & t.isConfirmed.equals(true))
            ..orderBy([(t) => OrderingTerm.desc(t.transactionDate)])
            ..limit(limit))
          .watch();

  Stream<List<TransactionRow>> watchForMonth(DateTime month) =>
      (select(transactions)
            ..where((t) =>
                t.isIgnored.equals(false) &
                t.isConfirmed.equals(true) &
                t.transactionDate.isBiggerOrEqualValue(
                  AppDate.monthStart(month).millisecondsSinceEpoch,
                ) &
                t.transactionDate.isSmallerThanValue(
                  AppDate.nextMonthStart(month).millisecondsSinceEpoch,
                ))
            ..orderBy([(t) => OrderingTerm.desc(t.transactionDate)]))
          .watch();

  /// All confirmed rows across every month — used for lifetime savings.
  Stream<List<TransactionRow>> watchAllConfirmed() =>
      (select(transactions)
            ..where((t) => t.isIgnored.equals(false) & t.isConfirmed.equals(true)))
          .watch();

  Stream<List<TransactionRow>> watchPending() =>
      (select(transactions)
            ..where((t) => t.isConfirmed.equals(false) & t.isIgnored.equals(false))
            ..orderBy([(t) => OrderingTerm.desc(t.transactionDate)]))
          .watch();

  Future<List<TransactionRow>> allForMonth(DateTime month) =>
      (select(transactions)
            ..where((t) =>
                t.isIgnored.equals(false) &
                t.isConfirmed.equals(true) &
                t.transactionDate.isBiggerOrEqualValue(
                  AppDate.monthStart(month).millisecondsSinceEpoch,
                ) &
                t.transactionDate.isSmallerThanValue(
                  AppDate.nextMonthStart(month).millisecondsSinceEpoch,
                ))
            ..orderBy([(t) => OrderingTerm.desc(t.transactionDate)]))
          .get();

  Future<TransactionRow?> findById(String id) =>
      (select(transactions)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<TransactionRow?> findByDedupeKey(String key) =>
      (select(transactions)..where((t) => t.dedupeKey.equals(key)))
          .getSingleOrNull();

  /// Sum of `amountMinor` in a half-open time window. Pass [type] to restrict
  /// to income or expense, and [categoryId] for per-budget spend.
  Stream<int> watchSumMinor({
    required DateTime startInclusive,
    required DateTime endExclusive,
    TransactionType? type,
    String? categoryId,
  }) {
    final sum = transactions.amountMinor.sum();
    final query = selectOnly(transactions)
      ..addColumns([sum])
      ..where(transactions.isIgnored.equals(false) &
          transactions.isConfirmed.equals(true) &
          transactions.transactionDate.isBiggerOrEqualValue(
            startInclusive.millisecondsSinceEpoch,
          ) &
          transactions.transactionDate.isSmallerThanValue(
            endExclusive.millisecondsSinceEpoch,
          ));
    if (type != null) query.where(transactions.type.equals(type.name));
    if (categoryId != null) {
      query.where(transactions.categoryId.equals(categoryId));
    }
    // Aggregate queries return exactly one row, so use watchSingle() —
    // watch() would give us Stream<List<int>>.
    return query.map((row) => row.read<int>(sum) ?? 0).watchSingle();
  }

  Future<int> sumMinor({
    required DateTime startInclusive,
    required DateTime endExclusive,
    TransactionType? type,
    String? categoryId,
  }) async {
    final sum = transactions.amountMinor.sum();
    final query = selectOnly(transactions)
      ..addColumns([sum])
      ..where(transactions.isIgnored.equals(false) &
          transactions.isConfirmed.equals(true) &
          transactions.transactionDate.isBiggerOrEqualValue(
            startInclusive.millisecondsSinceEpoch,
          ) &
          transactions.transactionDate.isSmallerThanValue(
            endExclusive.millisecondsSinceEpoch,
          ));
    if (type != null) query.where(transactions.type.equals(type.name));
    if (categoryId != null) {
      query.where(transactions.categoryId.equals(categoryId));
    }
    final row = await query.getSingle();
    return row.read(sum) ?? 0;
  }

  Future<void> insertTransaction(TransactionsCompanion companion) =>
      into(transactions).insert(companion);

  Future<bool> updateTransaction(TransactionRow row) =>
      update(transactions).replace(row);

  Future<int> deleteTransaction(String id) =>
      (delete(transactions)..where((t) => t.id.equals(id))).go();

  /// Reassigns every transaction of a category before that category is removed.
  Future<int> reassignCategory(String fromId, String toId) =>
      (update(transactions)..where((t) => t.categoryId.equals(fromId))).write(
            TransactionsCompanion(
              categoryId: Value(toId),
              updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
            ),
          );

  Future<int> countForCategory(String categoryId) async =>
      (await (select(transactions)
            ..where((t) => t.categoryId.equals(categoryId)))
          .get())
          .length;

  Future<void> updateFields(String id, TransactionsCompanion companion) =>
      (update(transactions)..where((t) => t.id.equals(id))).write(companion);

  Future<int> countAll() async => (await select(transactions).get()).length;

  Future<int> deleteAll() => delete(transactions).go();
}
