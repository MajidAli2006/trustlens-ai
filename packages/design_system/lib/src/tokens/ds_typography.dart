import 'package:flutter/material.dart';

/// Typographic scale. Sizes, weights and line-heights are fixed here; colour is
/// applied by the active [ThemeData] so text adapts to light/dark automatically.
///
/// We use the platform default font family for reliability and performance; a
/// bespoke typeface can be slotted in by setting [fontFamily] in one place.
abstract final class DsTypography {
  static const String? fontFamily = null; // platform default

  static TextTheme buildTextTheme(Color color) {
    const muted = FontWeight.w500;
    const strong = FontWeight.w600;
    const heavy = FontWeight.w700;

    TextStyle s(
      double size,
      FontWeight weight,
      double height, {
      double spacing = 0,
    }) => TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color,
    );

    return TextTheme(
      displayLarge: s(40, heavy, 1.12, spacing: -0.5),
      displayMedium: s(32, heavy, 1.16, spacing: -0.4),
      displaySmall: s(28, strong, 1.2, spacing: -0.3),
      headlineMedium: s(24, strong, 1.25),
      headlineSmall: s(20, strong, 1.3),
      titleLarge: s(18, strong, 1.35),
      titleMedium: s(16, strong, 1.4),
      titleSmall: s(14, strong, 1.4),
      bodyLarge: s(16, FontWeight.w400, 1.5),
      bodyMedium: s(14, FontWeight.w400, 1.5),
      bodySmall: s(13, FontWeight.w400, 1.45),
      labelLarge: s(14, strong, 1.2, spacing: 0.1),
      labelMedium: s(12, muted, 1.2, spacing: 0.2),
      labelSmall: s(11, muted, 1.2, spacing: 0.4),
    );
  }
}
