import '../../../core/database/app_database.dart';
import '../../../core/domain/enums.dart';
import '../../../core/utils/app_date.dart';

class MonthlyPoint {
  const MonthlyPoint({
    required this.month,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final DateTime month;
  final int incomeMinor;
  final int expenseMinor;

  String get label => AppDate.shortMonthLabel(month);
}

class WeeklyPoint {
  const WeeklyPoint({
    required this.weekStart,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final DateTime weekStart;
  final int incomeMinor;
  final int expenseMinor;

  String get label =>
      '${weekStart.day}/${weekStart.month}';
}

class CategoryTotal {
  const CategoryTotal({
    required this.categoryId,
    required this.name,
    required this.iconName,
    required this.colorValue,
    required this.amountMinor,
    required this.count,
  });

  final String? categoryId;
  final String name;
  final String iconName;
  final int colorValue;
  final int amountMinor;
  final int count;
}

class MerchantFrequency {
  const MerchantFrequency({
    required this.name,
    required this.count,
    required this.totalMinor,
  });

  final String name;
  final int count;
  final int totalMinor;
}

/// Everything the analytics UI needs, computed from a row set. Pure Dart so
/// charts never contain invented numbers.
class AnalyticsReport {
  const AnalyticsReport({
    required this.startInclusive,
    required this.endExclusive,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.transactionCount,
    required this.averageDailyMinor,
    required this.monthly,
    required this.weekly,
    required this.categories,
    required this.merchants,
    required this.previousMonthExpenseMinor,
    required this.lastMonthExpenseMinor,
  });

  final DateTime startInclusive;
  final DateTime endExclusive;
  final int incomeMinor;
  final int expenseMinor;
  final int transactionCount;
  final int averageDailyMinor;
  final List<MonthlyPoint> monthly;
  final List<WeeklyPoint> weekly;
  final List<CategoryTotal> categories;
  final List<MerchantFrequency> merchants;
  final int previousMonthExpenseMinor;
  final int lastMonthExpenseMinor;

  int get netMinor => incomeMinor - expenseMinor;

  double? get monthOverMonthChange => previousMonthExpenseMinor == 0
      ? null
      : (lastMonthExpenseMinor - previousMonthExpenseMinor) /
          previousMonthExpenseMinor *
          100;

  List<CategoryTotal> get topCategories => categories.take(6).toList();
  List<MerchantFrequency> get topMerchants => merchants.take(6).toList();
}

class AnalyticsCalculator {
  static AnalyticsReport compute({
    required List<TransactionRow> rows,
    required List<TransactionRow> allRows,
    required DateTime startInclusive,
    required DateTime endExclusive,
    required List<CategoryRow> categories,
    required DateTime now,
  }) {
    final inRange = rows.where((row) {
      final date = DateTime.fromMillisecondsSinceEpoch(row.transactionDate);
      return !date.isBefore(startInclusive) && date.isBefore(endExclusive);
    }).toList();

    var income = 0;
    var expense = 0;
    final monthlyMap = <String, MonthlyPoint>{};
    final weeklyMap = <String, WeeklyPoint>{};
    final categoryMap = <String?, _Accumulator>{};
    final merchantMap = <String, _Accumulator>{};
    final categoryLookup = {for (final c in categories) c.id: c};

    for (final row in inRange) {
      final date = DateTime.fromMillisecondsSinceEpoch(row.transactionDate);
      final isIncome = row.type.isIncome;
      if (isIncome) {
        income += row.amountMinor;
      } else {
        expense += row.amountMinor;
      }

      final monthKey = '${date.year}-${date.month}';
      final month = monthlyMap.putIfAbsent(
        monthKey,
        () => MonthlyPoint(
          month: DateTime(date.year, date.month),
          incomeMinor: 0,
          expenseMinor: 0,
        ),
      );
      monthlyMap[monthKey] = MonthlyPoint(
        month: month.month,
        incomeMinor: month.incomeMinor + (isIncome ? row.amountMinor : 0),
        expenseMinor: month.expenseMinor + (isIncome ? 0 : row.amountMinor),
      );

      final week = AppDate.weekStart(date);
      final weekKey = '${week.year}-${week.month}-${week.day}';
      final point = weeklyMap.putIfAbsent(
        weekKey,
        () => WeeklyPoint(
          weekStart: week,
          incomeMinor: 0,
          expenseMinor: 0,
        ),
      );
      weeklyMap[weekKey] = WeeklyPoint(
        weekStart: point.weekStart,
        incomeMinor: point.incomeMinor + (isIncome ? row.amountMinor : 0),
        expenseMinor: point.expenseMinor + (isIncome ? 0 : row.amountMinor),
      );

      if (!isIncome) {
        final current = categoryMap[row.categoryId] ?? _Accumulator();
        categoryMap[row.categoryId] = current + row.amountMinor;
        final merchant = row.merchantName?.trim();
        if (merchant != null && merchant.isNotEmpty) {
          final merchantKey = merchant.toLowerCase();
          final currentMerchant = merchantMap[merchantKey] ?? _Accumulator();
          merchantMap[merchantKey] = currentMerchant + row.amountMinor;
        }
      }
    }

    final days = _dayCount(startInclusive, endExclusive, now);
    final average = days <= 0 ? 0 : expense ~/ days;

    final categoryTotals = categoryMap.entries.map((entry) {
      final category = categoryLookup[entry.key];
      return CategoryTotal(
        categoryId: entry.key,
        name: category?.name ?? 'Uncategorised',
        iconName: category?.iconName ?? 'category',
        colorValue: category?.colorValue ?? 0xFF90A4AE,
        amountMinor: entry.value.total,
        count: entry.value.count,
      );
    }).toList()
      ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

    final merchantTotals = merchantMap.entries.map((entry) {
      final key = entry.key;
      final display = key.split(' ').map(
            (part) => part.isEmpty ? part : part[0].toUpperCase() + part.substring(1),
          ).join(' ');
      return MerchantFrequency(
        name: display,
        count: entry.value.count,
        totalMinor: entry.value.total,
      );
    }).toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    final lastMonth = AppDate.monthStart(
      DateTime(endExclusive.year, endExclusive.month, 1)
          .subtract(const Duration(days: 1)),
    );
    final priorMonth = AppDate.previousMonth(lastMonth);
    final lastExpense = _expenseForMonth(allRows, lastMonth);
    final previousExpense = _expenseForMonth(allRows, priorMonth);

    return AnalyticsReport(
      startInclusive: startInclusive,
      endExclusive: endExclusive,
      incomeMinor: income,
      expenseMinor: expense,
      transactionCount: inRange.length,
      averageDailyMinor: average,
      monthly: _sorted(monthlyMap.values.toList(), (p) => p.month).toList(),
      weekly: _sorted(weeklyMap.values.toList(), (p) => p.weekStart).toList(),
      categories: categoryTotals,
      merchants: merchantTotals,
      previousMonthExpenseMinor: previousExpense,
      lastMonthExpenseMinor: lastExpense,
    );
  }

  static int _expenseForMonth(List<TransactionRow> rows, DateTime month) {
    final start = AppDate.monthStart(month).millisecondsSinceEpoch;
    final end = AppDate.nextMonthStart(month).millisecondsSinceEpoch;
    return rows
        .where((row) =>
            row.type.isExpense &&
            row.transactionDate >= start &&
            row.transactionDate < end)
        .fold<int>(0, (sum, row) => sum + row.amountMinor);
  }

  static int _dayCount(DateTime start, DateTime end, DateTime now) {
    final cappedEnd = end.isAfter(now) ? now.add(const Duration(days: 1)) : end;
    return cappedEnd.difference(start).inDays.clamp(1, 1 << 20).toInt();
  }

  static Iterable<T> _sorted<T>(List<T> items, DateTime Function(T) date) {
    final sorted = [...items]..sort((a, b) => date(a).compareTo(date(b)));
    if (sorted.length <= 24) return sorted;
    return sorted.skip(sorted.length - 24);
  }
}

class _Accumulator {
  const _Accumulator({this.total = 0, this.count = 0});

  final int total;
  final int count;

  _Accumulator operator +(int amount) =>
      _Accumulator(total: total + amount, count: count + 1);
}
