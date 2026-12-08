import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../activity/domain/activity_feed.dart';
import '../../activity/presentation/cubit/activity_cubit.dart';
import '../../activity/presentation/widgets/activity_tile.dart';

/// The full activity history — scans and invoice checks together, most recent
/// first.
class HistoryPage extends StatelessWidget {
  const HistoryPage({required this.feed, super.key});

  final ActivityFeed feed;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ActivityCubit(feed),
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ActivityCubit>().state;

    if (items.isEmpty) {
      return StatusView.empty(
        icon: Icons.history,
        title: 'No activity yet',
        message: 'Scans and invoice checks you run appear here.',
        actionLabel: 'Run a scan',
        onAction: () => context.go('/scan'),
      );
    }

    return SingleChildScrollView(
      child: ContentColumn(
        maxWidth: 820,
        padding: const EdgeInsets.all(DsSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Activity', style: context.texts.displaySmall),
            const SizedBox(height: DsSpacing.xs),
            Text(
              '${items.length} check${items.length == 1 ? '' : 's'} this session.',
              style: context.texts.bodyMedium?.copyWith(
                color: context.trust.textSecondary,
              ),
            ),
            const SizedBox(height: DsSpacing.xl),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: DsSpacing.md),
                child: ActivityTile(
                  item: item,
                  onTap: () => context.push(item.routePath),
                ),
              ),
            const SizedBox(height: DsSpacing.xxl),
          ],
        ),
      ),
    );
  }
}
