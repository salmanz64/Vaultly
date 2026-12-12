import 'package:intl/intl.dart';

import '../domain/enums.dart';

/// Date helpers with explicit local-time month boundaries. Passing an
/// exclusive end of month everywhere avoids classic "last day at 23:59"
/// off-by-one bugs in budget and analytics queries.
abstract final class AppDate {
  static DateTime monthStart(DateTime date) =>
      DateTime(date.year, date.month, 1);

  static DateTime nextMonthStart(DateTime date) =>
      DateTime(date.year, date.month + 1, 1);

  static DateTime startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  /// Monday-based week start, used by the weekly spending chart.
  static DateTime weekStart(DateTime date) {
    final day = startOfDay(date);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  static int daysBetween(DateTime from, DateTime to) =>
      to.difference(from).inDays;

  static bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  static String monthLabel(DateTime date) =>
      DateFormat('MMMM yyyy', 'en_IN').format(date);

  static String shortMonthLabel(DateTime date) =>
      DateFormat('MMM', 'en_IN').format(date);

  static String dayLabel(DateTime date) =>
      DateFormat('EEE, d MMM', 'en_IN').format(date);

  static String fullDayLabel(DateTime date) =>
      DateFormat('EEEE, d MMMM y', 'en_IN').format(date);

  static String timeLabel(DateTime date) => DateFormat('h:mm a').format(date);

  static String relativeLabel(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (isToday(date)) return 'Today, ${timeLabel(date)}';
    final yesterday = now.subtract(const Duration(days: 1));
    if (date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day) {
      return 'Yesterday';
    }
    return dayLabel(date);
  }

  static DateTime shiftMonth(DateTime date, int months) =>
      DateTime(date.year, date.month + months, 1);

  static int monthsBetween(DateTime from, DateTime to) =>
      (to.year - from.year) * 12 + (to.month - from.month);

  /// Used by budget carry-forward calculations.
  static DateTime previousMonth(DateTime date) => shiftMonth(date, -1);

  static String budgetPeriodKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  static String monthRangeLabel(DateTime date) {
    final start = monthStart(date);
    final end = nextMonthStart(date).subtract(const Duration(days: 1));
    return '${DateFormat('d MMM', 'en_IN').format(start)} – '
        '${DateFormat('d MMM', 'en_IN').format(end)}';
  }

  static TransactionType typeFromDirection(bool isCredit) =>
      isCredit ? TransactionType.income : TransactionType.expense;
}
