import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

/// A compact KPI tile for the dashboard stat row.
class StatTile extends StatelessWidget {
  const StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final RiskTone tone;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final fg = tone == RiskTone.neutral ? t.accent : t.riskForeground(tone);
    final bg = tone == RiskTone.neutral
        ? t.accent.withValues(alpha: 0.12)
        : t.riskBackground(tone);

    return Semantics(
      label: '$value $label',
      child: AppCard(
        padding: const EdgeInsets.all(DsSpacing.lg),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(DsRadii.md),
                border: Border.all(color: fg.withValues(alpha: 0.18)),
              ),
              child: Icon(icon, color: fg, size: 22),
            ),
            const SizedBox(width: DsSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    style: context.texts.headlineMedium?.copyWith(height: 1.1),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.labelMedium?.copyWith(
                      color: t.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
