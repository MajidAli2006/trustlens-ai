import 'package:design_system/design_system.dart';
import 'package:detection/detection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/theme_cubit.dart';
import '../../activity/domain/activity_feed.dart';

/// Settings: appearance, how analysis works, session data management, and the
/// app's disclaimers.
class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.feed, super.key});

  final ActivityFeed feed;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final mode = context.watch<ThemeCubit>().state;

    return SingleChildScrollView(
      child: ContentColumn(
        maxWidth: 720,
        padding: const EdgeInsets.all(DsSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Settings', style: context.texts.displaySmall),
            const SizedBox(height: DsSpacing.xl),

            Text('Appearance', style: context.texts.titleMedium),
            const SizedBox(height: DsSpacing.md),
            AppCard(
              padding: const EdgeInsets.all(DsSpacing.sm),
              child: RadioGroup<ThemeMode>(
                groupValue: mode,
                onChanged: (v) {
                  if (v != null) context.read<ThemeCubit>().setMode(v);
                },
                child: Column(
                  children: [
                    for (final option in ThemeMode.values)
                      RadioListTile<ThemeMode>(
                        value: option,
                        title: Text(_label(option)),
                        subtitle: Text(
                          _subtitle(option),
                          style: context.texts.bodySmall?.copyWith(
                            color: t.textMuted,
                          ),
                        ),
                        activeColor: t.accent,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: DsSpacing.xl),

            Text('Your data', style: context.texts.titleMedium),
            const SizedBox(height: DsSpacing.md),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Activity history', style: context.texts.titleSmall),
                  const SizedBox(height: DsSpacing.xs),
                  Text(
                    'Scans and invoice checks are kept in memory for this '
                    'session only — nothing is uploaded or stored on this '
                    'device. Clearing removes everything, including the demo '
                    'examples.',
                    style: context.texts.bodyMedium?.copyWith(
                      color: t.textSecondary,
                    ),
                  ),
                  const SizedBox(height: DsSpacing.md),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmClear(context),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Clear activity history'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DsSpacing.xl),

            Text('How analysis works', style: context.texts.titleMedium),
            const SizedBox(height: DsSpacing.md),
            InfoBanner(
              icon: Icons.rule,
              title: 'Transparent, deterministic rules',
              message:
                  'Every check runs an explainable rule set on the original '
                  'text, so the same input always yields the same result and '
                  'the evidence highlights line up. Links are inspected '
                  'statically — never opened or followed.',
            ),
            const SizedBox(height: DsSpacing.md),
            InfoBanner(
              icon: Icons.lock_outline,
              title: 'Demo mode',
              message:
                  'This build runs the on-device engine with synthetic data. '
                  'No account, API keys or network calls are required. A '
                  'FastAPI backend mirrors the same engine when enabled.',
            ),
            const SizedBox(height: DsSpacing.xl),

            Text('About TrustLens', style: context.texts.titleMedium),
            const SizedBox(height: DsSpacing.md),
            InfoBanner(
              title: 'Decision support only',
              message:
                  'TrustLens AI helps you identify possible fraud indicators '
                  'and verify independently. It does not guarantee detection, '
                  'verify account ownership, move money, or replace your bank, '
                  'a cybersecurity professional or the police.',
            ),
            const SizedBox(height: DsSpacing.lg),
            Text(
              'Version 0.1.0 · demo · engine ${KeywordRuleSet.version}',
              style: context.texts.labelSmall?.copyWith(color: t.textMuted),
            ),
            const SizedBox(height: DsSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final danger = context.trust.riskCriticalFg;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear activity history?'),
        content: const Text(
          'This removes all scans and invoice checks from this session, '
          'including the demo examples. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            // A destructive, irreversible action reads as destructive.
            style: FilledButton.styleFrom(backgroundColor: danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      feed.clear();
      messenger.showSnackBar(
        const SnackBar(content: Text('Activity history cleared.')),
      );
    }
  }

  String _label(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Match system',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  String _subtitle(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Follows your device appearance',
    ThemeMode.light => 'Always use the light theme',
    ThemeMode.dark => 'Always use the dark theme',
  };
}
