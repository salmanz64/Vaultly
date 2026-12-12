import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/sms_records_dao.dart';
import '../../../core/domain/enums.dart';
import '../domain/sms_parser.dart';
import 'sms_channel.dart';

enum SmsProcessingResult { detected, duplicate, ignored }

class SmsRepository {
  SmsRepository({
    required this.db,
    SmsParser? parser,
  }) : parser = parser ?? SmsParser();

  final AppDatabase db;
  final SmsParser parser;
  static const _uuid = Uuid();
  SmsRecordsDao get _smsDao => db.smsRecordsDao;

  /// Hashes the message body first; the body itself is never written to disk.
  Future<SmsProcessingResult> process(IncomingSms message) async {
    final hash = sha256
        .convert(utf8.encode(message.body.trim().toLowerCase()))
        .toString();
    if (await _smsDao.findByHash(hash) != null) {
      return SmsProcessingResult.duplicate;
    }

    final parseResult = parser.parse(
      sender: message.sender,
      body: message.body,
      timestamp: message.timestamp,
    );
    final now = DateTime.now().millisecondsSinceEpoch;

    if (!parseResult.isTransaction) {
      // OTPs, promotions, balance alerts and failures are discarded entirely —
      // not even a hash is retained, so no OTP-derived data touches the DB.
      return SmsProcessingResult.ignored;
    }

    final candidate = parseResult.candidate!;
    final dedupeKey = candidate.dedupeKey;
    if (dedupeKey != null &&
        await db.transactionsDao.findByDedupeKey(dedupeKey) != null) {
      await _smsDao.insertRecord(
        SmsRecordsCompanion.insert(
          id: _uuid.v4(),
          messageHash: hash,
          bankKey: Value(candidate.bankKey),
          receivedAt: message.timestamp.millisecondsSinceEpoch,
          detectedAmountMinor: Value(candidate.amountMinor),
          direction: Value(
            candidate.type.isIncome ? SmsDirection.credit : SmsDirection.debit,
          ),
          merchantName: Value(candidate.merchantName),
          referenceId: Value(candidate.referenceId),
          status: SmsProcessingStatus.duplicate,
          createdAt: now,
        ),
      );
      return SmsProcessingResult.duplicate;
    }

    final smsRecordId = _uuid.v4();
    final transactionId = _uuid.v4();
    await db.transaction(() async {
      await _smsDao.insertRecord(
        SmsRecordsCompanion.insert(
          id: smsRecordId,
          messageHash: hash,
          bankKey: Value(candidate.bankKey),
          receivedAt: message.timestamp.millisecondsSinceEpoch,
          detectedAmountMinor: Value(candidate.amountMinor),
          direction: Value(
            candidate.type.isIncome ? SmsDirection.credit : SmsDirection.debit,
          ),
          merchantName: Value(candidate.merchantName),
          referenceId: Value(candidate.referenceId),
          status: SmsProcessingStatus.detected,
          transactionId: Value(transactionId),
          createdAt: now,
        ),
      );
      await db.transactionsDao.insertTransaction(
        TransactionsCompanion(
          id: Value(transactionId),
          title: Value(candidate.merchantName ??
              (candidate.type.isIncome ? 'Money received' : 'UPI payment')),
          amountMinor: Value(candidate.amountMinor),
          type: Value(candidate.type),
          categoryId: const Value(null),
          paymentMethod: Value(candidate.paymentMethod),
          merchantName: Value(candidate.merchantName),
          transactionDate: Value(candidate.date.millisecondsSinceEpoch),
          source: Value(TransactionSource.sms),
          referenceId: Value(candidate.referenceId),
          dedupeKey: Value(dedupeKey),
          confidence: Value(candidate.confidence),
          isConfirmed: const Value(false),
          isIgnored: const Value(false),
          smsRecordId: Value(smsRecordId),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    });
    return SmsProcessingResult.detected;
  }

  Future<int> processAll(List<IncomingSms> messages) async {
    var detected = 0;
    for (final message in messages) {
      final result = await process(message);
      if (result == SmsProcessingResult.detected) detected++;
    }
    return detected;
  }

  /// Imports a message pasted or shared by the user (permission-free fallback).
  Future<SmsProcessingResult> importText(String body, {String? sender}) =>
      process(
        IncomingSms(
          sender: sender ?? 'shared',
          body: body,
          timestamp: DateTime.now(),
        ),
      );

  Future<void> markIgnored(String transactionId) async {
    final row = await db.transactionsDao.findById(transactionId);
    if (row == null) return;
    await db.transactionsDao.updateFields(
      transactionId,
      TransactionsCompanion(
        isIgnored: const Value(true),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    if (row.smsRecordId != null) {
      await _smsDao.updateStatus(
        row.smsRecordId!,
        SmsProcessingStatus.ignored,
      );
    }
  }

  Future<void> markConfirmed(String transactionId, String? categoryId) async {
    await db.transactionsDao.updateFields(
      transactionId,
      TransactionsCompanion(
        categoryId: Value(categoryId),
        isConfirmed: const Value(true),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
    final row = await db.transactionsDao.findById(transactionId);
    if (row?.smsRecordId != null) {
      await _smsDao.updateStatus(
        row!.smsRecordId!,
        SmsProcessingStatus.imported,
        transactionId: transactionId,
      );
    }
  }
}
