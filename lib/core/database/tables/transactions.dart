import 'package:drift/drift.dart';

import '../converters.dart';
import 'categories.dart';
import 'sms_records.dart';

@DataClassName('TransactionRow')
@TableIndex(name: 'idx_txn_date', columns: {#transactionDate})
@TableIndex(name: 'idx_txn_category', columns: {#categoryId})
@TableIndex(name: 'idx_txn_type', columns: {#type})
@TableIndex(name: 'idx_txn_dedupe', columns: {#dedupeKey}, unique: true)
@TableIndex(name: 'idx_txn_reference', columns: {#referenceId})
@TableIndex(name: 'idx_txn_pending', columns: {#isConfirmed})
@TableIndex(name: 'idx_txn_bank', columns: {#bankAccountId})
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get type => text().map(const TransactionTypeConverter())();
  TextColumn get categoryId => text()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.setNull)();
  TextColumn get bankAccountId => text().nullable()();
  TextColumn get paymentMethod =>
      text().map(const PaymentMethodConverter())();
  TextColumn get merchantName => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get transactionDate => integer()();
  TextColumn get source => text().map(const TransactionSourceConverter())();
  TextColumn get referenceId => text().nullable()();
  TextColumn get dedupeKey => text().nullable()();
  TextColumn get smsRecordId => text()
      .nullable()
      .references(SmsRecords, #id, onDelete: KeyAction.setNull)();
  RealColumn get confidence => real().nullable()();
  BoolColumn get isConfirmed => boolean().withDefault(const Constant(true))();
  BoolColumn get isIgnored => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
