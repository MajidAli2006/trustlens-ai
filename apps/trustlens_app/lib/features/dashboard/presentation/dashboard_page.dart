import 'package:design_system/design_system.dart';
import 'package:detection/detection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../activity/domain/activity_feed.dart';
import '../../activity/presentation/cubit/activity_cubit.dart';
import '../../activity/presentation/widgets/activity_tile.dart';
import 'widgets/risk_distribution_bar.dart';
import 'widgets/stat_tile.dart';

/// Personal dashboard: recent activity, risk distribution, outstanding checks
/// and a quick scan action, driven by the unified activity feed (seeded with
/// clearly labelled synthetic demo checks).
class DashboardPage extends StatelessWidget {
  const DashboardPage({required this.feed, super.key});

  final ActivityFeed feed;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ActivityCubit(feed),
      child: const _DashboardView(),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final items = context.watch<ActivityCubit>().state;

    final needsAttention = items
        .where(
          (i) =>
              i.riskLevel == RiskLevel.high ||
              i.riskLevel == RiskLevel.critical,
        )
        .length;
    final inconclusive = items
        .where((i) => i.riskLevel == RiskLevel.inconclusive)
        .length;

    return SingleChildScrollView(
      child: ContentColumn(
        maxWidth: 980,
        padding: const EdgeInsets.all(DsSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your safety overview', style: context.texts.displaySmall),
            const SizedBox(height: DsSpacing.xs),
            Text(
              'A calm second opinion before you trust, click, share or pay.',
              style: context.texts.bodyLarge?.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: DsSpacing.xl),
            _QuickScanCard(),
            const SizedBox(height: DsSpacing.xl),
            _StatRow(
              total: items.length,
              needsAttention: needsAttention,
              inconclusive: inconclusive,
            ),
            const SizedBox(height: DsSpacing.xl),
            _SectionHeader('Risk distribution'),
            const SizedBox(height: DsSpacing.md),
            AppCard(
              child: RiskDistributionBar(
                riskLevels: [for (final i in items) i.riskLevel],
              ),
            ),
            const SizedBox(height: DsSpacing.xl),
            Row(
              children: [
                Expanded(child: _SectionHeader('Recent activity')),
                if (items.isNotEmpty)
                  TextButton(
                    onPressed: () => context.go('/history'),
                    child: const Text('View all'),
                  ),
              ],
            ),
            const SizedBox(height: DsSpacing.sm),
            if (items.isEmpty)
              const StatusView.empty(
                title: 'No activity yet',
                message: 'Run your first check to see it here.',
              )
            else
              for (final item in items.take(4))
                Padding(
                  padding: const EdgeInsets.only(bottom: DsSpacing.md),
                  child: ActivityTile(
                    item: item,
                    onTap: () => context.push(item.routePath),
                  ),
                ),
            const SizedBox(height: DsSpacing.lg),
            const _SafetyTip(),
            const SizedBox(height: DsSpacing.xxl),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.total,
    required this.needsAttention,
    required this.inconclusive,
  });

  final int total;
  final int needsAttention;
  final int inconclusive;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tiles = [
          StatTile(
            label: 'Checks',
            value: '$total',
            icon: Icons.search,
            tone: RiskTone.neutral,
          ),
          StatTile(
            label: 'Need attention',
            value: '$needsAttention',
            icon: Icons.warning_amber_rounded,
            tone: RiskTone.high,
          ),
          StatTile(
            label: 'Inconclusive',
            value: '$inconclusive',
            icon: Icons.help_outline,
            tone: RiskTone.inconclusive,
          ),
        ];
        final narrow = constraints.maxWidth < 560;
        final width = narrow
            ? constraints.maxWidth
            : (constraints.maxWidth - 2 * DsSpacing.md) / 3;
        return Wrap(
          spacing: DsSpacing.md,
          runSpacing: DsSpacing.md,
          children: [
            for (final tile in tiles) SizedBox(width: width, child: tile),
          ],
        );
      },
    );
  }
}

class _QuickScanCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final heroText = t.heroForeground;
    final radius = BorderRadius.circular(DsRadii.lg);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: t.heroGradient,
        borderRadius: radius,
        boxShadow: DsShadows.raised(Theme.of(context).brightness),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // Decorative accent glow in the top-right corner.
            Positioned(
              right: -40,
              top: -50,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      t.accent.withValues(alpha: 0.38),
                      t.accent.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(DsSpacing.xl),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Got something suspicious?',
                          style: context.texts.titleLarge?.copyWith(
                            color: heroText,
                          ),
                        ),
                        const SizedBox(height: DsSpacing.xs),
                        Text(
                          'Paste a message or link and get an explainable check '
                          'in seconds.',
                          style: context.texts.bodyMedium?.copyWith(
                            color: heroText.withValues(alpha: 0.82),
                          ),
                        ),
                        const SizedBox(height: DsSpacing.lg),
                        FilledButton.icon(
                          onPressed: () => context.go('/scan'),
                          style: FilledButton.styleFrom(
                            backgroundColor: t.heroSurface,
                            foregroundColor: t.onHeroSurface,
                          ),
                          icon: const Icon(Icons.shield_outlined),
                          label: const Text('Start a scan'),
                        ),
                      ],
                    ),
                  ),
                  if (MediaQuery.sizeOf(context).width > 520)
                    Icon(
                      Icons.verified_user_outlined,
                      size: 76,
                      color: heroText.withValues(alpha: 0.22),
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

class _SafetyTip extends StatelessWidget {
  const _SafetyTip();

  @override
  Widget build(BuildContext context) {
    return InfoBanner(
      icon: Icons.lightbulb_outline,
      title: 'Safety tip',
      message:
          'Banks, HMRC and delivery firms will never ask for a one-time passcode '
          'or full card details by message. When in doubt, contact them using a '
          'number you find yourself.',
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.texts.titleMedium);
}
