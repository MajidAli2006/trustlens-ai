import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_spacing.dart';
import 'trust_button.dart';

/// A centred illustration-light message for empty, error, offline and
/// permission-denied states. One component, varied by its inputs.
class StatusView extends StatelessWidget {
  const StatusView({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.tone,
    super.key,
  });

  /// Empty: nothing here yet.
  const StatusView.empty({
    required String title,
    required String message,
    IconData icon = Icons.inbox_outlined,
    String? actionLabel,
    VoidCallback? onAction,
    Key? key,
  }) : this(
         icon: icon,
         title: title,
         message: message,
         actionLabel: actionLabel,
         onAction: onAction,
         key: key,
       );

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final accent = tone ?? t.textMuted;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(DsSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(DsSpacing.lg),
                decoration: BoxDecoration(
                  color: t.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: accent),
              ),
              const SizedBox(height: DsSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: DsSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: t.textSecondary),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: DsSpacing.xl),
                TrustButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  variant: TrustButtonVariant.secondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
