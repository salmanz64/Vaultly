import '../utils/money.dart';

/// Pure message builders so notification copy can be unit-tested without
/// invoking the platform channel.
class NotificationMessages {
  const NotificationMessages();

  static ({String title, String body}) detectedTransactions(int count) {
    final noun = count == 1 ? 'transaction' : 'transactions';
    return (
      title: '$count $noun awaiting review',
      body: 'Open Vaultly to confirm or ignore the detected $noun.',
    );
  }

  static ({String title, String body}) monthlySummary({
    required String month,
    required int incomeMinor,
    required int expenseMinor,
    String? topCategory,
  }) {
    final net = incomeMinor - expenseMinor;
    final categoryLine =
        topCategory == null ? '' : ' Your biggest category was $topCategory.';
    return (
      title: 'Your $month money recap',
      body: 'You earned ${Money.format(incomeMinor)} and spent '
          '${Money.format(expenseMinor)}. Net: ${Money.formatSigned(net)}.'
          '$categoryLine',
    );
  }

  static ({String title, String body}) budgetAlert({
    required String name,
    required String label,
    required int spentMinor,
    required int budgetMinor,
  }) =>
      (
        title: '$name: $label',
        body: '${Money.format(spentMinor)} of ${Money.format(budgetMinor)} used.',
      );
}
