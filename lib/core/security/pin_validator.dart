/// Pure PIN rules — kept separate from the platform channel for testing.
abstract final class PinValidator {
  static const minLength = 4;
  static const maxLength = 8;

  static String? error(String pin) {
    if (pin.length < minLength || pin.length > maxLength) {
      return 'Use between $minLength and $maxLength digits';
    }
    if (!RegExp(r'^\d+$').hasMatch(pin)) return 'Use digits only';
    return null;
  }

  static bool isValid(String pin) => error(pin) == null;
}
