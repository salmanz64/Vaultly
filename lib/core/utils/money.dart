import 'package:intl/intl.dart';

/// All monetary values are persisted as integer **paise** to avoid floating
/// point drift. This class is the only place where paise become a displayed
/// rupee string.
abstract final class Money {
  static const int paisePerRupee = 100;

  static int fromRupees(num rupees) => (rupees * paisePerRupee).round();

  static double toRupees(int minor) => minor / paisePerRupee;

  static String format(int minor, {bool compact = false}) {
    final rupees = toRupees(minor);
    if (compact && rupees.abs() >= 10000) {
      return '₹${NumberFormat.compact(locale: 'en_IN').format(rupees)}';
    }
    final decimals = minor % paisePerRupee == 0 ? 0 : 2;
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: decimals,
    ).format(rupees);
  }

  /// Always shows a leading sign — useful for transaction rows.
  static String formatSigned(int minor) {
    final prefix = minor < 0 ? '−' : '+';
    return '$prefix${format(minor.abs())}';
  }

  /// Formats a chart-axis value that is already expressed in rupees.
  static String formatAxis(double rupees) =>
      format(fromRupees(rupees), compact: true);

  static String formatPercent(double value) =>
      '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)}%';

  /// Parses user-entered text such as "1,250.50" or "₹1,250" into paise.
  /// Returns `null` when the text is not a valid positive amount.
  static int? parse(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[₹,\s]'), '');
    final value = double.tryParse(cleaned);
    if (value == null || value.isNegative || value.isNaN || value.isInfinite) {
      return null;
    }
    return fromRupees(value);
  }
}
