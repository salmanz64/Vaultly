import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/notifications/notification_messages.dart';

void main() {
  test('detected transaction notification pluralises correctly', () {
    final one = NotificationMessages.detectedTransactions(1);
    final many = NotificationMessages.detectedTransactions(3);
    expect(one.title, '1 transaction awaiting review');
    expect(many.title, '3 transactions awaiting review');
    expect(many.body, contains('Open Vaultly'));
  });

  test('monthly summary includes totals and top category', () {
    final message = NotificationMessages.monthlySummary(
      month: 'January 2026',
      incomeMinor: 500000,
      expenseMinor: 320000,
      topCategory: 'Food & Dining',
    );
    expect(message.title, contains('January 2026'));
    expect(message.body, contains('₹5,000'));
    expect(message.body, contains('₹3,200'));
    expect(message.body, contains('Food & Dining'));
    expect(message.body, contains('+₹1,800'));
  });

  test('budget alert includes spent and limit', () {
    final message = NotificationMessages.budgetAlert(
      name: 'Food & Dining',
      label: '90% used',
      spentMinor: 360000,
      budgetMinor: 400000,
    );
    expect(message.title, contains('90% used'));
    expect(message.body, contains('₹3,600'));
    expect(message.body, contains('₹4,000'));
  });
}
