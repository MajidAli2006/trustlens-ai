import 'package:design_system/design_system.dart';
import 'package:detection/detection.dart';
import 'package:flutter/material.dart';

import '../../../analysis/presentation/risk_view.dart';

/// An accessible stacked bar of checks by risk level, with a legend and a full
/// textual alternative (so the chart is never colour-only).
class RiskDistributionBar extends StatelessWidget {
  const RiskDistributionBar({required this.riskLevels, super.key});

  final List<RiskLevel> riskLevels;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    const order = [
      RiskLevel.critical,
      RiskLevel.high,
      RiskLevel.caution,
      RiskLevel.low,
      RiskLevel.inconclusive,
    ];
    final counts = {for (final l in order) l: 0};
    for (final level in riskLevels) {
      counts[level] = (counts[level] ?? 0) + 1;
    }
    final total = riskLevels.length;

    if (total == 0) {
      return Text(
        'No checks yet — your risk distribution will appear here.',
        style: context.texts.bodyMedium?.copyWith(color: t.textMuted),
      );
    }

    final present = order.where((l) => counts[l]! > 0).toList();
    final textual = present.map((l) => '${counts[l]} ${l.label}').join(', ');

    return Semantics(
      label: 'Risk distribution of $total checks: $textual.',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(DsRadii.pill),
              child: SizedBox(
                height: 14,
                child: Row(
                  children: [
                    for (final l in present)
                      Expanded(
                        flex: counts[l]!,
                        child: Container(color: t.riskForeground(l.tone)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: DsSpacing.md),
            Wrap(
              spacing: DsSpacing.lg,
              runSpacing: DsSpacing.sm,
              children: [
                for (final l in order)
                  _LegendDot(
                    color: t.riskForeground(l.tone),
                    label: l.label,
                    count: counts[l]!,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.count,
  });

  final Color color;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: DsSpacing.xs),
        Text(
          '$label · $count',
          style: context.texts.labelMedium?.copyWith(color: t.textSecondary),
        ),
      ],
    );
  }
}
