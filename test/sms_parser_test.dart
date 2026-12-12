import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/domain/enums.dart';
import 'package:vaultly/features/sms/domain/sms_parser.dart';

final _now = DateTime(2026, 12, 12, 10, 30);

SmsParseResult parse(String sender, String body) =>
    SmsParser().parse(sender: sender, body: body, timestamp: _now);

void main() {
  group('bank-specific transaction SMS', () {
    test('parses an HDFC UPI debit without mistaking balance for amount', () {
      final result = parse(
        'HDFCBK',
        'HDFC Bank: Rs.450.00 debited from account XXXX1234 on 12-Dec-26 '
        'towards merchant Swiggy via UPI. UPI Ref No 412345678901. '
        'Available balance Rs.12,345.67',
      );
      expect(result.isTransaction, isTrue, reason: result.reason);
      final txn = result.candidate!;
      expect(txn.amountMinor, 45000);
      expect(txn.type, TransactionType.expense);
      expect(txn.bankKey, 'hdfc');
      expect(txn.merchantName, 'Swiggy');
      expect(txn.referenceId, '412345678901');
      expect(txn.paymentMethod, PaymentMethod.upi);
      expect(txn.date, _now);
      expect(txn.confidence, greaterThan(0.7));
    });

    test('parses an SBI credit as income', () {
      final result = parse(
        'SBIBNK',
        'SBI: Rs 5,000.00 credited to your account from Ravi Kumar via UPI '
        'on 12 Dec 26. Ref No 987654321012.',
      );
      expect(result.isTransaction, isTrue, reason: result.reason);
      final txn = result.candidate!;
      expect(txn.type, TransactionType.income);
      expect(txn.amountMinor, 500000);
      expect(txn.referenceId, '987654321012');
    });

    test('parses a PhonePe payment with a merchant', () {
      final result = parse(
        'PHONEPE',
        'PhonePe: You paid Rs.199 to Amazon via UPI. Ref 123456789012.',
      );
      expect(result.isTransaction, isTrue, reason: result.reason);
      expect(result.candidate!.amountMinor, 19900);
      expect(result.candidate!.merchantName, 'Amazon');
      expect(result.candidate!.bankKey, 'phonepe');
    });
  });

  group('messages that must be ignored', () {
    test('OTP messages', () {
      expect(
        parse('HDFCBK', 'Your OTP for HDFC is 123456. Do not share.').reason,
        contains('excluded phrase'),
      );
    });

    test('promotional messages', () {
      expect(
        parse(
          'OFFERS',
          'Get 50% cashback offer on your next UPI payment. '
          'Reply STOP to unsubscribe.',
        ).reason,
        contains('excluded phrase'),
      );
    });

    test('failed debits', () {
      expect(
        parse(
          'HDFCBK',
          'HDFC: Rs.500 debit failed due to insufficient balance. '
          'UPI Ref No 412345678901.',
        ).reason,
        contains('excluded phrase'),
      );
    });

    test('reversals are not new transactions', () {
      expect(
        parse(
          'SBIBNK',
          'Rs.300 reversed back to your account for failed UPI transaction.',
        ).reason,
        contains('excluded phrase'),
      );
    });

    test('balance alerts with no direction', () {
      expect(
        parse(
          'HDFCBK',
          'Your HDFC account balance is Rs.25,000 as on 12 Dec 26.',
        ).reason,
        contains('No transaction direction'),
      );
    });
  });

  test('handles refunds as credits', () {
    final result = parse(
      'PAYTM',
      'Paytm: Rs.250 refund credited to your wallet from Amazon. '
      'Ref 123456789012.',
    );
    expect(result.isTransaction, isTrue, reason: result.reason);
    expect(result.candidate!.type, TransactionType.income);
    expect(result.candidate!.amountMinor, 25000);
  });

  test('falls back to a generic parser for unknown senders', () {
    final result = parse(
      'UNKNOWN',
      'Rs.120.50 paid to Uber via UPI. Ref No 112233445566.',
    );
    expect(result.isTransaction, isTrue, reason: result.reason);
    final txn = result.candidate!;
    expect(txn.amountMinor, 12050);
    expect(txn.bankKey, 'generic');
    expect(txn.merchantName, 'Uber');
    expect(txn.confidence, lessThan(0.9));
  });

  test('dedupe key uses the reference when available', () {
    final txn = parse(
      'HDFCBK',
      'HDFC: Rs.100 debited to Swiggy. UPI Ref No ABCDEF123456.',
    ).candidate!;
    expect(txn.dedupeKey, 'ref:ABCDEF123456');
  });
}
