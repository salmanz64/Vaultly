import 'package:flutter/material.dart';

/// Vaultly's design tokens. A deep teal seed reads as calm and trustworthy for
/// a finance product, while the semantic colours stay distinct in both themes.
abstract final class AppColors {
  static const Color seed = Color(0xFF0B6E63);
  static const Color income = Color(0xFF0E9F6E);
  static const Color expense = Color(0xFFE5484D);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF3B82F6);

  static const Color lightSurface = Color(0xFFF7F9F8);
  static const Color darkSurface = Color(0xFF0E1514);

  static const Color incomeSoft = Color(0x1A0E9F6E);
  static const Color expenseSoft = Color(0x1AE5484D);
  static const Color warningSoft = Color(0x1AF59E0B);

  /// A gentle gradient used by the balance hero card.
  static const List<Color> heroGradient = [
    Color(0xFF0B6E63),
    Color(0xFF0F9385),
    Color(0xFF14B8A6),
  ];

  static const List<Color> heroGradientDark = [
    Color(0xFF083F3B),
    Color(0xFF0B6E63),
    Color(0xFF0F766E),
  ];
}
