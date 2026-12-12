import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/database/app_database.dart';
import 'package:vaultly/core/domain/enums.dart';
import 'package:vaultly/features/analytics/domain/analytics_report.dart';

TransactionRow _txn(
  String id,
  TransactionType type,
  int amount,
  DateTime date, {
  String? categoryId,
  String? merchant,
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return TransactionRow(
    id: id,
    title: id,
    amountMinor: amount,
    type: type,
    categoryId: categoryId,
    paymentMethod: PaymentMethod.upi,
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

CategoryRow _category(String id, String name) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return CategoryRow(
    id: id,
    name: name,
    iconName: 'restaurant',
    colorValue: 0xFFFF8A65,
    type: TransactionType.expense,
    isDefault: true,
    isArchived: false,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  final jan = DateTime(2026, 1, 5);
  final janWeek2 = DateTime(2026, 1, 12);
  final feb = DateTime(2026, 2, 10);
  final rows = [
    _txn('a', TransactionType.expense, 10000, jan,
        categoryId: 'cat_food', merchant: 'Swiggy'),
    _txn('b', TransactionType.expense, 20000, janWeek2,
        categoryId: 'cat_food', merchant: 'swiggy'),
    _txn('c', TransactionType.income, 100000, jan),
    _txn('d', TransactionType.expense, 50000, feb,
        categoryId: 'cat_transport', merchant: 'Uber'),
    _txn('e', TransactionType.expense, 9000, feb,
        merchant: null),
  ];

  AnalyticsReport build(List<TransactionRow> source, DateTime start, DateTime end) =>
      AnalyticsCalculator.compute(
        rows: source,
        allRows: rows,
        startInclusive: start,
        endExclusive: end,
        categories: [
          _category('cat_food', 'Food & Dining'),
          _category('cat_transport', 'Transportation'),
        ],
        now: DateTime(2026, 2, 15),
      );

  test('computes totals and average daily spend within the range', () {
    final report = build(rows, DateTime(2026, 1), DateTime(2026, 3));
    expect(report.incomeMinor, 100000);
    expect(report.expenseMinor, 89000);
    expect(report.transactionCount, 5);
    expect(report.netMinor, 11000);
    // 31 days in Jan + 15 days in Feb (capped at `now`) = 46 days.
    expect(report.averageDailyMinor, 89000 ~/ 46);
  });

  test('groups income and expense by month and week', () {
    final report = build(rows, DateTime(2026, 1), DateTime(2026, 3));
    expect(report.monthly.length, 2);
    expect(report.monthly.first.expenseMinor, 30000);
    expect(report.monthly.first.incomeMinor, 100000);
    expect(report.monthly.last.expenseMinor, 59000);
    expect(report.weekly.length, greaterThanOrEqualTo(2));
  });

  test('ranks categories by spend and merchants by frequency', () {
    final report = build(rows, DateTime(2026, 1), DateTime(2026, 3));
    expect(report.categories.first.name, 'Transportation');
    expect(report.categories.first.amountMinor, 50000);
    expect(
      report.categories.any((c) => c.name == 'Uncategorised'),
      isTrue,
    );

    final swiggy = report.merchants.firstWhere((m) => m.name == 'Swiggy');
    expect(swiggy.count, 2);
    expect(swiggy.totalMinor, 30000);
  });

  test('month-over-month uses the last month in range vs the prior month', () {
    final report = build(rows, DateTime(2026, 2), DateTime(2026, 3));
    expect(report.lastMonthExpenseMinor, 59000);
    expect(report.previousMonthExpenseMinor, 30000);
    expect(report.monthOverMonthChange, closeTo(96.67, 0.01));
  });

  test('ignores transactions outside the selected range', () {
    final report = build(rows, DateTime(2026, 2), DateTime(2026, 3));
    expect(report.transactionCount, 2);
    expect(report.expenseMinor, 59000);
    expect(report.incomeMinor, 0);
  });
}
