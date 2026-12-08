import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_risk.dart';
import '../tokens/ds_spacing.dart';

/// An inline, non-blocking banner for disclaimers, limitations and consent
/// notices (e.g. "Sender identity has not been independently verified").
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    required this.message,
    this.tone = RiskTone.neutral,
    this.icon,
    this.title,
    super.key,
  });

  final String message;
  final RiskTone tone;
  final IconData? icon;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final fg = t.riskForeground(tone);
    final bg = tone == RiskTone.neutral
        ? t.surfaceVariant
        : t.riskBackground(tone);

    return Container(
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DsRadii.md),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? tone.icon, size: 18, color: fg),
          const SizedBox(width: DsSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: t.textPrimary),
                  ),
                Text(
                  message,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: t.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
