import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_risk.dart';
import '../tokens/ds_spacing.dart';
import 'risk_badge.dart';

/// Displays one analysis finding: a severity badge, the quoted evidence that
/// triggered it, a plain-language explanation, and the detection source.
///
/// Evidence text is shown verbatim inside a quoted block; callers should pass
/// already-defanged URLs so nothing is accidentally tappable.
class EvidenceCard extends StatelessWidget {
  const EvidenceCard({
    required this.tone,
    required this.severityLabel,
    required this.title,
    required this.explanation,
    required this.sourceLabel,
    this.evidence,
    this.selected = false,
    this.onTap,
    super.key,
  });

  final RiskTone tone;
  final String severityLabel;
  final String title;
  final String explanation;
  final String sourceLabel;
  final String? evidence;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final fg = t.riskForeground(tone);

    return Semantics(
      button: onTap != null,
      selected: selected,
      label:
          '$severityLabel finding: $title. $explanation Source: $sourceLabel.',
      child: Material(
        color: t.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DsRadii.md),
          side: BorderSide(
            color: selected ? fg : t.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: fg),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(DsSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            const SizedBox(width: DsSpacing.sm),
                            RiskBadge(
                              tone: tone,
                              label: severityLabel,
                              dense: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: DsSpacing.sm),
                        Text(
                          explanation,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: t.textSecondary),
                        ),
                        if (evidence != null && evidence!.isNotEmpty) ...[
                          const SizedBox(height: DsSpacing.md),
                          _EvidenceQuote(text: evidence!),
                        ],
                        const SizedBox(height: DsSpacing.md),
                        Row(
                          children: [
                            Icon(
                              Icons.policy_outlined,
                              size: 14,
                              color: t.textMuted,
                            ),
                            const SizedBox(width: DsSpacing.xs),
                            Text(
                              sourceLabel,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: t.textMuted),
                            ),
                            if (onTap != null) ...[
                              const Spacer(),
                              Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: t.textMuted,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EvidenceQuote extends StatelessWidget {
  const _EvidenceQuote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        color: t.surfaceVariant,
        borderRadius: BorderRadius.circular(DsRadii.sm),
        border: Border.all(color: t.border),
      ),
      child: SelectableText(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
          color: t.textPrimary,
          height: 1.5,
        ),
      ),
    );
  }
}
