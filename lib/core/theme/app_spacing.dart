import 'package:flutter/material.dart';

/// 4-point spacing scale used everywhere in the app.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const double cardRadius = 20;
  static const double chipRadius = 12;
  static const double buttonRadius = 14;
  static const double sheetRadius = 28;

  static const EdgeInsets screenPadding =
      EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md);
  static const EdgeInsets cardPadding = EdgeInsets.all(AppSpacing.lg);
}
