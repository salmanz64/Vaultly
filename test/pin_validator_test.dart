import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/security/pin_validator.dart';
import 'package:vaultly/core/utils/string_similarity.dart';

void main() {
  group('PinValidator', () {
    test('accepts 4 to 8 digit PINs', () {
      expect(PinValidator.isValid('1234'), isTrue);
      expect(PinValidator.isValid('12345678'), isTrue);
    });

    test('rejects short, long and non-numeric PINs', () {
      expect(PinValidator.error('123'), isNotNull);
      expect(PinValidator.error('123456789'), isNotNull);
      expect(PinValidator.error('abcd'), contains('digits only'));
    });
  });

  group('StringSimilarity', () {
    test('levenshtein detects small typos', () {
      expect(StringSimilarity.levenshtein('swiggy', 'swiggy'), 0);
      expect(StringSimilarity.levenshtein('swiggy', 'swigy'), 1);
    });

    test('token similarity is order independent', () {
      expect(
        StringSimilarity.tokenSimilarity('big basket', 'basket big'),
        1.0,
      );
    });

    test('combined similarity stays within 0..1', () {
      final value = StringSimilarity.combined('amazon', 'amazn');
      expect(value, greaterThanOrEqualTo(0));
      expect(value, lessThanOrEqualTo(1));
    });
  });
}
