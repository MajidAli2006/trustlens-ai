import 'package:flutter/material.dart';

import '../tokens/ds_colors.dart';
import '../tokens/ds_risk.dart';

/// Semantic colour roles for TrustLens, resolved per [Brightness] and exposed to
/// widgets via [ThemeExtension]. Read these with `context.trust` rather than
/// referencing raw palette swatches.
@immutable
class TrustColors extends ThemeExtension<TrustColors> {
  const TrustColors({
    required this.brand,
    required this.onBrand,
    required this.accent,
    required this.onAccent,
    required this.canvas,
    required this.surface,
    required this.surfaceVariant,
    required this.surfaceRaised,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.borderStrong,
    required this.focus,
    required this.riskLowFg,
    required this.riskLowBg,
    required this.riskCautionFg,
    required this.riskCautionBg,
    required this.riskHighFg,
    required this.riskHighBg,
    required this.riskCriticalFg,
    required this.riskCriticalBg,
    required this.riskInconclusiveFg,
    required this.riskInconclusiveBg,
  });

  final Color brand;
  final Color onBrand;
  final Color accent;
  final Color onAccent;

  final Color canvas;
  final Color surface;
  final Color surfaceVariant;
  final Color surfaceRaised;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  final Color border;
  final Color borderStrong;
  final Color focus;

  final Color riskLowFg;
  final Color riskLowBg;
  final Color riskCautionFg;
  final Color riskCautionBg;
  final Color riskHighFg;
  final Color riskHighBg;
  final Color riskCriticalFg;
  final Color riskCriticalBg;
  final Color riskInconclusiveFg;
  final Color riskInconclusiveBg;

  /// Foreground (text/icon) colour for a risk tone.
  Color riskForeground(RiskTone tone) => switch (tone) {
    RiskTone.low => riskLowFg,
    RiskTone.caution => riskCautionFg,
    RiskTone.high => riskHighFg,
    RiskTone.critical => riskCriticalFg,
    RiskTone.inconclusive => riskInconclusiveFg,
    RiskTone.neutral => textSecondary,
  };

  /// Container/background colour for a risk tone.
  Color riskBackground(RiskTone tone) => switch (tone) {
    RiskTone.low => riskLowBg,
    RiskTone.caution => riskCautionBg,
    RiskTone.high => riskHighBg,
    RiskTone.critical => riskCriticalBg,
    RiskTone.inconclusive => riskInconclusiveBg,
    RiskTone.neutral => surfaceVariant,
  };

  /// Deep-navy gradient for hero surfaces. Held the same in light and dark so
  /// the primary command surface stays consistent across themes.
  Gradient get heroGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0C1C33), Color(0xFF17324F), Color(0xFF123B4C)],
    stops: [0.0, 0.58, 1.0],
  );

  /// Primary foreground (text and icons) over [heroGradient]. Fixed across
  /// brightnesses because the hero is the same deep navy in both.
  Color get heroForeground => const Color(0xFFF1F6FD);

  /// Raised control surface over [heroGradient], and the colour of content on
  /// top of it.
  Color get heroSurface => const Color(0xFFF1F6FD);
  Color get onHeroSurface => const Color(0xFF0A1628);

  /// Subtle gradient for the primary call-to-action, brand drifting toward the
  /// teal accent.
  Gradient get brandGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [brand, Color.lerp(brand, accent, 0.4)!],
  );

  static const TrustColors light = TrustColors(
    brand: DsColors.navy700,
    onBrand: DsColors.white,
    accent: DsColors.teal600,
    onAccent: DsColors.white,
    canvas: DsColors.neutral50,
    surface: DsColors.white,
    surfaceVariant: DsColors.neutral100,
    surfaceRaised: DsColors.white,
    textPrimary: DsColors.neutral900,
    textSecondary: DsColors.neutral600,
    textMuted: DsColors.neutral500,
    border: DsColors.neutral200,
    borderStrong: DsColors.neutral300,
    focus: DsColors.teal500,
    riskLowFg: DsColors.green600,
    riskLowBg: DsColors.green100,
    // Darkened amber: brighter amber600 only reaches ~3.5:1 on riskCautionBg,
    // below WCAG AA for small text. This deepened tone clears 4.5:1.
    riskCautionFg: Color(0xFF8A5A12),
    riskCautionBg: DsColors.amber100,
    riskHighFg: DsColors.orange600,
    riskHighBg: Color(0xFFFBE2D4),
    riskCriticalFg: DsColors.red600,
    riskCriticalBg: DsColors.red100,
    riskInconclusiveFg: DsColors.slate500,
    riskInconclusiveBg: DsColors.slate100,
  );

  static const TrustColors dark = TrustColors(
    brand: DsColors.teal400,
    onBrand: DsColors.navy900,
    accent: DsColors.teal400,
    onAccent: DsColors.navy900,
    canvas: DsColors.navy900,
    surface: DsColors.navy800,
    surfaceVariant: DsColors.navy700,
    surfaceRaised: DsColors.navy700,
    textPrimary: Color(0xFFEAF1FA),
    textSecondary: Color(0xFFAFC0D4),
    textMuted: Color(0xFF8396AC),
    border: Color(0xFF26405F),
    borderStrong: Color(0xFF35557B),
    focus: DsColors.teal400,
    riskLowFg: DsColors.green500,
    riskLowBg: Color(0xFF123524),
    riskCautionFg: DsColors.amber500,
    riskCautionBg: Color(0xFF3A2E0C),
    riskHighFg: DsColors.orange500,
    riskHighBg: Color(0xFF3E2413),
    riskCriticalFg: DsColors.red500,
    riskCriticalBg: Color(0xFF3B1513),
    riskInconclusiveFg: Color(0xFF9FB0C4),
    riskInconclusiveBg: Color(0xFF203247),
  );

  @override
  TrustColors copyWith({
    Color? brand,
    Color? onBrand,
    Color? accent,
    Color? onAccent,
    Color? canvas,
    Color? surface,
    Color? surfaceVariant,
    Color? surfaceRaised,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? borderStrong,
    Color? focus,
    Color? riskLowFg,
    Color? riskLowBg,
    Color? riskCautionFg,
    Color? riskCautionBg,
    Color? riskHighFg,
    Color? riskHighBg,
    Color? riskCriticalFg,
    Color? riskCriticalBg,
    Color? riskInconclusiveFg,
    Color? riskInconclusiveBg,
  }) {
    return TrustColors(
      brand: brand ?? this.brand,
      onBrand: onBrand ?? this.onBrand,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      focus: focus ?? this.focus,
      riskLowFg: riskLowFg ?? this.riskLowFg,
      riskLowBg: riskLowBg ?? this.riskLowBg,
      riskCautionFg: riskCautionFg ?? this.riskCautionFg,
      riskCautionBg: riskCautionBg ?? this.riskCautionBg,
      riskHighFg: riskHighFg ?? this.riskHighFg,
      riskHighBg: riskHighBg ?? this.riskHighBg,
      riskCriticalFg: riskCriticalFg ?? this.riskCriticalFg,
      riskCriticalBg: riskCriticalBg ?? this.riskCriticalBg,
      riskInconclusiveFg: riskInconclusiveFg ?? this.riskInconclusiveFg,
      riskInconclusiveBg: riskInconclusiveBg ?? this.riskInconclusiveBg,
    );
  }

  @override
  TrustColors lerp(ThemeExtension<TrustColors>? other, double t) {
    if (other is! TrustColors) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return TrustColors(
      brand: c(brand, other.brand),
      onBrand: c(onBrand, other.onBrand),
      accent: c(accent, other.accent),
      onAccent: c(onAccent, other.onAccent),
      canvas: c(canvas, other.canvas),
      surface: c(surface, other.surface),
      surfaceVariant: c(surfaceVariant, other.surfaceVariant),
      surfaceRaised: c(surfaceRaised, other.surfaceRaised),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textMuted: c(textMuted, other.textMuted),
      border: c(border, other.border),
      borderStrong: c(borderStrong, other.borderStrong),
      focus: c(focus, other.focus),
      riskLowFg: c(riskLowFg, other.riskLowFg),
      riskLowBg: c(riskLowBg, other.riskLowBg),
      riskCautionFg: c(riskCautionFg, other.riskCautionFg),
      riskCautionBg: c(riskCautionBg, other.riskCautionBg),
      riskHighFg: c(riskHighFg, other.riskHighFg),
      riskHighBg: c(riskHighBg, other.riskHighBg),
      riskCriticalFg: c(riskCriticalFg, other.riskCriticalFg),
      riskCriticalBg: c(riskCriticalBg, other.riskCriticalBg),
      riskInconclusiveFg: c(riskInconclusiveFg, other.riskInconclusiveFg),
      riskInconclusiveBg: c(riskInconclusiveBg, other.riskInconclusiveBg),
    );
  }
}

/// Ergonomic access to [TrustColors] and text styles from any [BuildContext].
extension TrustThemeX on BuildContext {
  TrustColors get trust =>
      Theme.of(this).extension<TrustColors>() ?? TrustColors.light;
  TextTheme get texts => Theme.of(this).textTheme;
}
