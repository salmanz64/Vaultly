import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/transactions_dao.dart';
import '../../../core/domain/enums.dart';

/// Input for a manually entered transaction. Keeping this separate from the
/// generated Drift row means the UI never has to construct low-level
/// `Companion` objects.
class NewTransaction {
  const NewTransaction({
    required this.title,
    required this.amountMinor,
    required this.type,
    required this.categoryId,
    required this.paymentMethod,
    required this.date,
    this.merchantName,
    this.description,
    this.notes,
    this.bankAccountId,
    this.referenceId,
    this.source = TransactionSource.manual,
    this.confidence,
    this.isConfirmed = true,
    this.dedupeKey,
  });

  final String title;
  final int amountMinor;
  final TransactionType type;
  final String? categoryId;
  final PaymentMethod paymentMethod;
  final DateTime date;
  final String? merchantName;
  final String? description;
  final String? notes;
  final String? bankAccountId;
  final String? referenceId;
  final TransactionSource source;
  final double? confidence;
  final bool isConfirmed;
  final String? dedupeKey;
}

class TransactionsRepository {
  TransactionsRepository(this._db);

  final AppDatabase _db;
  TransactionsDao get _dao => _db.transactionsDao;
  static const _uuid = Uuid();

  Stream<List<TransactionRow>> watchRecent({int limit = 15}) =>
      _dao.watchRecent(limit: limit);

  Stream<List<TransactionRow>> watchForMonth(DateTime month) =>
      _dao.watchForMonth(month);

  Stream<List<TransactionRow>> watchAllConfirmed() => _dao.watchAllConfirmed();

  Stream<List<TransactionRow>> watchPending() => _dao.watchPending();

  Future<TransactionRow?> findById(String id) => _dao.findById(id);

  Future<String> add(NewTransaction input) async {
    final id = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    await _dao.insertTransaction(
      TransactionsCompanion(
        id: Value(id),
        title: Value(input.title.trim()),
        amountMinor: Value(input.amountMinor),
        type: Value(input.type),
        categoryId: Value(input.categoryId),
        paymentMethod: Value(input.paymentMethod),
        merchantName: Value(input.merchantName?.trim()),
        description: Value(input.description?.trim()),
        notes: Value(input.notes?.trim()),
        bankAccountId: Value(input.bankAccountId),
        transactionDate: Value(input.date.millisecondsSinceEpoch),
        source: Value(input.source),
        referenceId: Value(input.referenceId),
        dedupeKey: Value(input.dedupeKey),
        confidence: Value(input.confidence),
        isConfirmed: Value(input.isConfirmed),
        isIgnored: const Value(false),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    return id;
  }

  Future<void> update(TransactionRow row) => _dao.updateTransaction(row);

  Future<void> assignCategory(String id, String categoryId) =>
      _dao.updateFields(
        id,
        TransactionsCompanion(
          categoryId: Value(categoryId),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

  /// Edits the user-editable fields while preserving source, dedupe key and
  /// confirmation state (important for transactions detected from SMS later).
  Future<void> updateFields(String id, NewTransaction input) =>
      _dao.updateFields(
        id,
        TransactionsCompanion(
          title: Value(input.title.trim()),
          amountMinor: Value(input.amountMinor),
          type: Value(input.type),
          categoryId: Value(input.categoryId),
          paymentMethod: Value(input.paymentMethod),
          merchantName: Value(input.merchantName?.trim()),
          description: Value(input.description?.trim()),
          notes: Value(input.notes?.trim()),
          bankAccountId: Value(input.bankAccountId),
          transactionDate: Value(input.date.millisecondsSinceEpoch),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

  Future<void> delete(String id) => _dao.deleteTransaction(id);

  Future<void> confirm(String id, {String? categoryId}) async {
    final row = await _dao.findById(id);
    if (row == null) return;
    await _dao.updateTransaction(
      row.copyWith(
        isConfirmed: true,
        categoryId: Value(categoryId ?? row.categoryId),
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> ignore(String id) async {
    final row = await _dao.findById(id);
    if (row == null) return;
    await _dao.updateTransaction(
      row.copyWith(
        isIgnored: true,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}
