import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../analysis/presentation/risk_view.dart';
import '../../domain/activity_item.dart';

/// A single row in the recent-activity and history lists. Works for scans and
/// invoice checks alike: the leading chip is tinted by risk level and carries
/// the kind's icon, so a glance shows both what kind of check it was and how
/// risky it looked.
class ActivityTile extends StatelessWidget {
  const ActivityTile({required this.item, this.onTap, super.key});

  final ActivityItem item;
  final VoidCallback? onTap;

  IconData get _kindIcon => switch (item.kind) {
    ActivityKind.scan => Icons.shield_outlined,
    ActivityKind.invoice => Icons.fact_check_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final tone = item.riskLevel.tone;
    final when = DateFormat('d MMM, HH:mm').format(item.createdAt.toLocal());

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(DsSpacing.md),
      semanticLabel:
          '${item.kind.label}: ${item.title}, ${item.riskLevel.label}, $when',
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.riskBackground(tone),
              borderRadius: BorderRadius.circular(DsRadii.sm),
            ),
            child: Icon(_kindIcon, color: t.riskForeground(tone), size: 20),
          ),
          const SizedBox(width: DsSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleSmall,
                      ),
                    ),
                    if (item.isDemo) ...[
                      const SizedBox(width: DsSpacing.sm),
                      const StatusChip(label: 'DEMO', dense: true),
                    ],
                  ],
                ),
                const SizedBox(height: DsSpacing.xxs),
                Text(
                  '$when · ${item.subtitle}',
                  style: context.texts.labelSmall?.copyWith(color: t.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: DsSpacing.sm),
          RiskBadge(tone: tone, dense: true),
          if (onTap != null) ...[
            const SizedBox(width: DsSpacing.xs),
            Icon(Icons.chevron_right, size: 18, color: t.textMuted),
          ],
        ],
      ),
    );
  }
}
