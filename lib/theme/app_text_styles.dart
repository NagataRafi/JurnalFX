import 'package:flutter/material.dart';

/// Text styles tuned for financial figures: tabular numerals so digits
/// align in columns/lists (P/L, balances, pip counts).
class AppTextStyles {
  AppTextStyles._();

  static const List<FontFeature> _tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle figureLarge(Color color) => TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: color,
        fontFeatures: _tabularFigures,
        letterSpacing: -0.5,
      );

  static TextStyle figureMedium(Color color) => TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: _tabularFigures,
      );

  static TextStyle figureSmall(Color color) => TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: _tabularFigures,
      );

  static TextStyle label(Color color) => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: color,
        letterSpacing: 0.2,
      );

  static TextStyle sectionTitle(Color color) => TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: color,
      );
}
