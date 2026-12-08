import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_effects.dart';
import '../tokens/ds_spacing.dart';

enum TrustButtonVariant { primary, secondary, danger }

/// A convenience button with a built-in loading state and an optional leading
/// icon, layered over the themed Material buttons. Keeps the 52dp minimum
/// height (a large touch target) from the theme.
class TrustButton extends StatelessWidget {
  const TrustButton({
    required this.label,
    required this.onPressed,
    this.variant = TrustButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final TrustButtonVariant variant;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final effectiveOnPressed = loading ? null : onPressed;

    final child = loading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              valueColor: AlwaysStoppedAnimation(
                variant == TrustButtonVariant.secondary ? t.brand : t.onBrand,
              ),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: DsSpacing.sm),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final Widget button = switch (variant) {
      TrustButtonVariant.primary => _GradientButton(
        onPressed: effectiveOnPressed,
        gradient: t.brandGradient,
        foreground: t.onBrand,
        glow: t.brand,
        child: child,
      ),
      TrustButtonVariant.secondary => OutlinedButton(
        onPressed: effectiveOnPressed,
        child: child,
      ),
      TrustButtonVariant.danger => FilledButton(
        onPressed: effectiveOnPressed,
        style: FilledButton.styleFrom(
          backgroundColor: t.riskCriticalFg,
          foregroundColor: Colors.white,
        ),
        child: child,
      ),
    };

    final semantic = Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      label: loading ? '$label, loading' : label,
      child: ExcludeSemantics(child: button),
    );

    return expand
        ? SizedBox(width: double.infinity, child: semantic)
        : semantic;
  }
}

/// A gradient-filled button matching the themed [FilledButton]'s size and shape,
/// with a soft brand-tinted glow. Falls back to a flat disabled surface when
/// [onPressed] is null.
class _GradientButton extends StatelessWidget {
  const _GradientButton({
    required this.onPressed,
    required this.gradient,
    required this.foreground,
    required this.glow,
    required this.child,
  });

  final VoidCallback? onPressed;
  final Gradient gradient;
  final Color foreground;
  final Color glow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(DsRadii.md);

    final fg = enabled ? foreground : t.textMuted;
    final content = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: DsSpacing.xl),
      alignment: Alignment.center,
      child: IconTheme.merge(
        data: IconThemeData(color: fg, size: 20),
        child: DefaultTextStyle.merge(
          style: context.texts.labelLarge!.copyWith(color: fg),
          child: child,
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: enabled ? DsShadows.glow(glow, opacity: 0.28) : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: enabled ? gradient : null,
            color: enabled ? null : t.surfaceVariant,
            borderRadius: radius,
          ),
          child: InkWell(onTap: onPressed, child: content),
        ),
      ),
    );
  }
}
