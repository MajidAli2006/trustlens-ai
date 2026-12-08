import 'package:flutter/material.dart';

import '../tokens/ds_colors.dart';
import '../tokens/ds_spacing.dart';
import '../tokens/ds_typography.dart';
import 'trust_colors.dart';

/// Builds the light and dark [ThemeData] for TrustLens, wiring the semantic
/// [TrustColors] extension, typography and component defaults into one place.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light, TrustColors.light);
  static ThemeData dark() => _build(Brightness.dark, TrustColors.dark);

  static ThemeData _build(Brightness brightness, TrustColors t) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: DsColors.navy700,
          brightness: brightness,
        ).copyWith(
          primary: t.brand,
          onPrimary: t.onBrand,
          secondary: t.accent,
          onSecondary: t.onAccent,
          surface: t.surface,
          onSurface: t.textPrimary,
          error: t.riskCriticalFg,
          outline: t.border,
        );

    final textTheme = DsTypography.buildTextTheme(t.textPrimary);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.canvas,
      canvasColor: t.canvas,
      textTheme: textTheme,
      fontFamily: DsTypography.fontFamily,
      extensions: [t],
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: t.canvas,
        foregroundColor: t.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: t.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadii.lg),
          side: BorderSide(color: t.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: t.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: DsSpacing.lg,
          vertical: DsSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadii.md),
          borderSide: BorderSide(color: t.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadii.md),
          borderSide: BorderSide(color: t.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadii.md),
          borderSide: BorderSide(color: t.focus, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadii.md),
          borderSide: BorderSide(color: t.riskCriticalFg),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DsRadii.md),
          borderSide: BorderSide(color: t.riskCriticalFg, width: 2),
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: t.textMuted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: t.textSecondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.brand,
          foregroundColor: t.onBrand,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: DsSpacing.xl),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DsRadii.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.brand,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: DsSpacing.xl),
          side: BorderSide(color: t.borderStrong),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DsRadii.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: t.accent,
          textStyle: textTheme.labelLarge,
          minimumSize: const Size(0, 44),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.surfaceVariant,
        side: BorderSide(color: t.border),
        labelStyle: textTheme.labelMedium?.copyWith(color: t.textSecondary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadii.pill),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.surfaceRaised,
        contentTextStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadii.md),
        ),
      ),
    );
  }
}
