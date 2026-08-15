import 'package:flutter/material.dart';

/// Centralized color palette for JurnalFX.
///
/// The accent gradient is blue/purple (per product spec); green/red are
/// reserved exclusively for profit/loss indicators so traders can scan
/// numbers at a glance without ambiguity.
class AppColors {
  AppColors._();

  // Brand accent (gradient blue -> purple), used for actions/highlights,
  // never for profit/loss so it can't be confused with gain/loss color.
  static const Color accentBlue = Color(0xFF3E7BFA);
  static const Color accentPurple = Color(0xFF8B5CF6);
  static const LinearGradient accentGradient = LinearGradient(
    colors: [accentBlue, accentPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Profit / loss — consistent everywhere (charts, calendar, cards).
  static const Color profit = Color(0xFF16C784);
  static const Color profitDim = Color(0xFF0E8F5F);
  static const Color loss = Color(0xFFEF4444);
  static const Color lossDim = Color(0xFFB23A3A);
  static const Color neutral = Color(0xFF8A8F98);

  // Dark theme surfaces
  static const Color darkBg = Color(0xFF0E1015);
  static const Color darkSurface = Color(0xFF161923);
  static const Color darkSurfaceAlt = Color(0xFF1F2330);
  static const Color darkBorder = Color(0xFF2A2E3B);
  static const Color darkTextPrimary = Color(0xFFF2F3F5);
  static const Color darkTextSecondary = Color(0xFFA0A4B0);

  // Light theme surfaces
  static const Color lightBg = Color(0xFFF5F6FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFEFF1F6);
  static const Color lightBorder = Color(0xFFE1E4EB);
  static const Color lightTextPrimary = Color(0xFF14161C);
  static const Color lightTextSecondary = Color(0xFF6B707C);

  /// Green intensity for a profit day in the calendar, scaled 0..1 by
  /// how large the profit is relative to the month's best day.
  static Color profitShade(double intensity) {
    final t = intensity.clamp(0.0, 1.0);
    return Color.lerp(const Color(0xFF123B2C), profit, 0.35 + t * 0.65)!;
  }

  /// Red intensity for a loss day in the calendar.
  static Color lossShade(double intensity) {
    final t = intensity.clamp(0.0, 1.0);
    return Color.lerp(const Color(0xFF3B1414), loss, 0.35 + t * 0.65)!;
  }
}
