import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/utils/money.dart';

void main() {
  group('Money', () {
    test('parses Indian-formatted rupee strings into paise', () {
      expect(Money.parse('₹1,250.50'), 125050);
      expect(Money.parse('1,250'), 125000);
      expect(Money.parse('  99.9 '), 9990);
    });

    test('rejects invalid amounts', () {
      expect(Money.parse('abc'), isNull);
      expect(Money.parse('-10'), isNull);
      expect(Money.parse(''), isNull);
    });

    test('formats paise back to rupees', () {
      expect(Money.format(125000), '₹1,250');
      expect(Money.format(125050), '₹1,250.50');
    });

    test('axis labels take rupees, not paise', () {
      expect(Money.formatAxis(10), '₹10');
      expect(Money.formatAxis(2062.5), isNot(contains('1031')));
    });
  });
}
