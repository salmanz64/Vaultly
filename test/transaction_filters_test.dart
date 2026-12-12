import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/database/app_database.dart';
import 'package:vaultly/core/domain/enums.dart';
import 'package:vaultly/features/transactions/viewmodels/transactions_viewmodel.dart';

TransactionRow _txn(
  String id,
  TransactionType type,
  int amount,
  DateTime date, {
  String? categoryId,
  String? merchant,
  PaymentMethod payment = PaymentMethod.upi,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return TransactionRow(
    id: id,
    title: id,
    amountMinor: amount,
    type: type,
    categoryId: categoryId,
    paymentMethod: payment,
    merchantName: merchant,
    description: null,
    notes: null,
    transactionDate: date.millisecondsSinceEpoch,
    source: TransactionSource.manual,
    referenceId: null,
    dedupeKey: null,
    smsRecordId: null,
    confidence: null,
    isConfirmed: true,
    isIgnored: false,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  final january = DateTime(2026, 1, 5);
  final february = DateTime(2026, 2, 10);
  final rows = [
    _txn('coffee', TransactionType.expense, 15000, january,
        categoryId: 'cat_food', merchant: 'Swiggy'),
    _txn('salary', TransactionType.income, 500000, february,
        categoryId: 'cat_salary', payment: PaymentMethod.bankTransfer),
    _txn('bus', TransactionType.expense, 5000, february,
        categoryId: 'cat_transport', payment: PaymentMethod.cash),
  ];
  const names = {
    'cat_food': 'food & dining',
    'cat_salary': 'salary',
    'cat_transport': 'transportation',
  };

  test('sorts by amount in both directions', () {
    final desc = applyTransactionFilters(
      rows: rows,
      filters: const TransactionFilters(sort: TransactionSort.amountDesc),
      categoryNames: names,
    );
    expect(desc.map((r) => r.id).toList(), ['salary', 'coffee', 'bus']);

    final asc = applyTransactionFilters(
      rows: rows,
      filters: const TransactionFilters(sort: TransactionSort.amountAsc),
      categoryNames: names,
    );
    expect(asc.map((r) => r.id).toList(), ['bus', 'coffee', 'salary']);
  });

  test('filters by type, payment method and category', () {
    final expenses = applyTransactionFilters(
      rows: rows,
      filters: const TransactionFilters(type: TransactionType.expense),
      categoryNames: names,
    );
    expect(expenses.length, 2);
    expect(expenses.any((r) => r.type.isIncome), isFalse);

    final cash = applyTransactionFilters(
      rows: rows,
      filters: const TransactionFilters(paymentMethod: PaymentMethod.cash),
      categoryNames: names,
    );
    expect(cash.single.id, 'bus');

    final food = applyTransactionFilters(
      rows: rows,
      filters: const TransactionFilters(categoryId: 'cat_food'),
      categoryNames: names,
    );
    expect(food.single.id, 'coffee');
  });

  test('searches merchant and category names case-insensitively', () {
    final byMerchant = applyTransactionFilters(
      rows: rows,
      filters: const TransactionFilters(query: 'swig'),
      categoryNames: names,
    );
    expect(byMerchant.single.id, 'coffee');

    final byCategory = applyTransactionFilters(
      rows: rows,
      filters: const TransactionFilters(query: 'TRANSPORT'),
      categoryNames: names,
    );
    expect(byCategory.single.id, 'bus');
  });

  test('date range includes both endpoints', () {
    final inRange = applyTransactionFilters(
      rows: rows,
      filters: TransactionFilters(
        from: DateTime(2026, 1, 1),
        to: DateTime(2026, 1, 31),
      ),
      categoryNames: names,
    );
    expect(inRange.map((r) => r.id).toList(), ['coffee']);
  });

  test('copyWith can clear nullable filters', () {
    const filters = TransactionFilters(
      type: TransactionType.expense,
      categoryId: 'cat_food',
    );
    final cleared = filters.copyWith(type: null, categoryId: null);
    expect(cleared.type, isNull);
    expect(cleared.categoryId, isNull);
    expect(cleared.hasActive, isFalse);
  });
}
