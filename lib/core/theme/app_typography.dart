import 'package:flutter/material.dart';

/// Typography scale. We lean on the platform font (Roboto on Android) but
/// tighten tracking on large numbers so financial figures look intentional.
abstract final class AppTypography {
  static TextTheme textTheme(Brightness brightness) {
    final highEmphasis = brightness == Brightness.dark
        ? Colors.white
        : const Color(0xFF101918);
    final mediumEmphasis = brightness == Brightness.dark
        ? const Color(0xFFB8C6C3)
        : const Color(0xFF52615E);

    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 40,
        height: 1.1,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.5,
        color: highEmphasis,
      ),
      displayMedium: TextStyle(
        fontSize: 32,
        height: 1.15,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
        color: highEmphasis,
      ),
      headlineLarge: TextStyle(
        fontSize: 26,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: highEmphasis,
      ),
      headlineMedium: TextStyle(
        fontSize: 21,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: highEmphasis,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: highEmphasis,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: highEmphasis,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: highEmphasis,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        height: 1.45,
        color: mediumEmphasis,
      ),
      bodyMedium: TextStyle(
        fontSize: 13.5,
        height: 1.4,
        color: mediumEmphasis,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.35,
        color: mediumEmphasis,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}
