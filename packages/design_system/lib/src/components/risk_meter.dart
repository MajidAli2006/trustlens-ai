import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_motion.dart';
import '../tokens/ds_risk.dart';

/// The signature risk visualisation: a 270° gauge showing the transparent,
/// rules-based risk index (0–100) coloured by [tone].
///
/// A null [index] means the assessment was inconclusive — the gauge shows a
/// neutral track and a dash rather than implying a score of zero.
///
/// Accessible: the whole widget exposes a single semantic label describing the
/// level and index; the arc is decorative.
class RiskMeter extends StatelessWidget {
  const RiskMeter({
    required this.tone,
    required this.levelLabel,
    required this.index,
    this.size = 184,
    this.animate = true,
    super.key,
  });

  final RiskTone tone;
  final String levelLabel;
  final int? index;
  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final fg = t.riskForeground(tone);
    final track = t.border;
    final fraction = (index ?? 0).clamp(0, 100) / 100.0;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = animate
        ? DsMotion.resolve(DsMotion.slow, reduceMotion: reduceMotion)
        : Duration.zero;

    final semantics = index == null
        ? 'Risk assessment inconclusive. No risk index available.'
        : 'Risk level $levelLabel. Risk index $index out of 100.';

    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: index == null ? 0 : fraction),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return CustomPaint(
              painter: _GaugePainter(
                fraction: value,
                color: fg,
                track: track,
                showValue: index != null,
              ),
              child: Center(
                // Scale the readout down rather than overflow the fixed gauge
                // box at large accessibility text scales.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: size * 0.14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(tone.icon, color: fg, size: size * 0.16),
                        const SizedBox(height: 4),
                        Text(
                          index == null ? '—' : '$index',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(color: t.textPrimary, height: 1),
                        ),
                        Text(
                          index == null ? 'no index' : '/ 100',
                          style: Theme.of(
                            context,
                          ).textTheme.labelSmall?.copyWith(color: t.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.fraction,
    required this.color,
    required this.track,
    required this.showValue,
  });

  final double fraction;
  final Color color;
  final Color track;
  final bool showValue;

  static const double _startAngle = math.pi * 0.75; // 135°, lower-left
  static const double _sweepAngle = math.pi * 1.5; // 270°

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.09;
    final rect = Offset.zero & size;
    final inset = rect.deflate(stroke / 2 + 2);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(inset, _startAngle, _sweepAngle, false, trackPaint);

    if (showValue && fraction > 0) {
      final sweep = _sweepAngle * fraction;
      // A gradient from a lighter tint into the full tone, rotated to begin at
      // the gauge's start angle, gives the arc depth rather than a flat band.
      final shader = SweepGradient(
        startAngle: 0,
        endAngle: _sweepAngle,
        colors: [Color.lerp(color, Colors.white, 0.42)!, color],
        transform: const GradientRotation(_startAngle),
      ).createShader(inset);

      // Soft glow pass underneath the crisp arc.
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 7);
      canvas.drawArc(inset, _startAngle, sweep, false, glowPaint);

      final valuePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = shader;
      canvas.drawArc(inset, _startAngle, sweep, false, valuePaint);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.fraction != fraction ||
      old.color != color ||
      old.track != track ||
      old.showValue != showValue;
}
