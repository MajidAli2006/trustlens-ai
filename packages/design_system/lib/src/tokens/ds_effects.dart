import 'package:flutter/material.dart';

/// Layered shadow tokens for depth. Two soft, stacked shadows read as a single
/// natural lift (a tight contact shadow plus a wider ambient one) rather than
/// the flat drop shadow of a single `elevation`.
///
/// Shadows are brightness-aware: navy-tinted and faint in light mode, deeper and
/// neutral in dark mode where surfaces sit on a near-black canvas.
abstract final class DsShadows {
  /// Resting surface lift — used by cards.
  static List<BoxShadow> card(Brightness b) => b == Brightness.light
      ? const [
          BoxShadow(
            color: Color(0x0A0A1628),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
          BoxShadow(
            color: Color(0x12122033),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ];

  /// Stronger lift for hero panels and floating elements.
  static List<BoxShadow> raised(Brightness b) => b == Brightness.light
      ? const [
          BoxShadow(
            color: Color(0x14122033),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
          BoxShadow(
            color: Color(0x1F0A1628),
            blurRadius: 32,
            offset: Offset(0, 16),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 40,
            offset: Offset(0, 20),
          ),
        ];

  /// A soft coloured glow, used behind the risk gauge and key accents. The
  /// colour is the risk/brand tone; the spread keeps it as a halo, not a box.
  static List<BoxShadow> glow(Color color, {double opacity = 0.30}) => [
    BoxShadow(
      color: color.withValues(alpha: opacity),
      blurRadius: 40,
      spreadRadius: -6,
    ),
  ];
}
