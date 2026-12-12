import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sms_records.dart';
import '../../domain/enums.dart';

part 'sms_records_dao.g.dart';

@DriftAccessor(tables: [SmsRecords])
class SmsRecordsDao extends DatabaseAccessor<AppDatabase>
    with _$SmsRecordsDaoMixin {
  SmsRecordsDao(super.db);

  Future<SmsRecordRow?> findByHash(String hash) =>
      (select(smsRecords)..where((t) => t.messageHash.equals(hash)))
          .getSingleOrNull();

  Stream<List<SmsRecordRow>> watchRecent({int limit = 30}) =>
      (select(smsRecords)
            ..orderBy([(t) => OrderingTerm.desc(t.receivedAt)])
            ..limit(limit))
          .watch();

  Stream<int> watchPendingCount() =>
      (select(smsRecords)
            ..where((t) => t.status.equals(SmsProcessingStatus.detected.name)))
          .watch()
          .map((rows) => rows.length);

  Future<void> insertRecord(SmsRecordsCompanion companion) =>
      into(smsRecords).insert(companion);

  Future<void> updateStatus(
    String id,
    SmsProcessingStatus status, {
    String? transactionId,
  }) =>
      (update(smsRecords)..where((t) => t.id.equals(id))).write(
        SmsRecordsCompanion(
          status: Value(status),
          transactionId: Value(transactionId),
        ),
      );

  /// Complete removal of retained SMS-derived metadata (privacy control).
  Future<int> deleteAll() => delete(smsRecords).go();
}
