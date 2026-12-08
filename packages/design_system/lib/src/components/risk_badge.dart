import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_risk.dart';
import '../tokens/ds_spacing.dart';

/// A compact, accessible status pill for a [RiskTone]. Always pairs the tone
/// colour with its icon and a text label so meaning never depends on colour.
class RiskBadge extends StatelessWidget {
  const RiskBadge({
    required this.tone,
    this.label,
    this.dense = false,
    super.key,
  });

  final RiskTone tone;

  /// Overrides the default [RiskTone.label] (e.g. a severity word).
  final String? label;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final fg = t.riskForeground(tone);
    final bg = t.riskBackground(tone);
    final text = label ?? tone.label;

    return Semantics(
      label: 'Risk status: $text',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: dense ? DsSpacing.sm : DsSpacing.md,
          vertical: dense ? DsSpacing.xxs : DsSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(DsRadii.pill),
          border: Border.all(color: fg.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tone.icon, size: dense ? 14 : 16, color: fg),
            SizedBox(width: dense ? DsSpacing.xs : DsSpacing.sm),
            Text(
              text,
              style:
                  (dense
                          ? Theme.of(context).textTheme.labelSmall
                          : Theme.of(context).textTheme.labelMedium)
                      ?.copyWith(color: fg, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
