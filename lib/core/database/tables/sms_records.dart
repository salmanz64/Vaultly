import 'package:drift/drift.dart';

import '../converters.dart';

/// Privacy note: we deliberately persist only a one-way hash of the SMS body
/// plus the *extracted* fields. The message text itself is never retained.
@DataClassName('SmsRecordRow')
@TableIndex(name: 'idx_sms_hash', columns: {#messageHash}, unique: true)
@TableIndex(name: 'idx_sms_status', columns: {#status})
@TableIndex(name: 'idx_sms_received', columns: {#receivedAt})
class SmsRecords extends Table {
  TextColumn get id => text()();
  TextColumn get messageHash => text()();
  TextColumn get bankKey => text().nullable()();
  IntColumn get receivedAt => integer()();
  IntColumn get detectedAmountMinor => integer().nullable()();
  TextColumn get direction =>
      text().nullable().map(const SmsDirectionConverter())();
  TextColumn get merchantName => text().nullable()();
  TextColumn get referenceId => text().nullable()();
  TextColumn get status => text().map(const SmsProcessingStatusConverter())();
  TextColumn get transactionId => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
