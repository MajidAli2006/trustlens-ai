import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_spacing.dart';

/// A small, neutral chip for metadata such as a suspected category or a
/// detection source. Not a risk indicator — use [RiskBadge] for severity.
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    this.icon,
    this.foreground,
    this.background,
    this.dense = false,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color? foreground;
  final Color? background;

  /// Tighter padding and a smaller label, for inline tags next to text.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final fg = foreground ?? t.textSecondary;
    final texts = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? DsSpacing.sm : DsSpacing.md,
        vertical: dense ? DsSpacing.xxs : DsSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background ?? t.surfaceVariant,
        borderRadius: BorderRadius.circular(DsRadii.pill),
        border: Border.all(color: t.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 12 : 14, color: fg),
            const SizedBox(width: DsSpacing.xs),
          ],
          Text(
            label,
            style: (dense ? texts.labelSmall : texts.labelMedium)?.copyWith(
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
