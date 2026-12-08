import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_effects.dart';
import '../tokens/ds_spacing.dart';

/// How much a card lifts off the canvas.
enum CardElevation {
  /// No shadow — for cards nested inside another surface.
  flat,

  /// A soft resting lift (the default).
  resting,

  /// A stronger lift for hero / feature panels.
  raised,
}

/// The standard surface container: a rounded panel with a hairline border and a
/// soft, layered shadow that lifts it off the canvas. Optional [onTap] makes it
/// an accessible, focusable button.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(DsSpacing.lg),
    this.onTap,
    this.semanticLabel,
    this.background,
    this.borderColor,
    this.elevation = CardElevation.resting,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Color? background;
  final Color? borderColor;
  final CardElevation elevation;

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final brightness = Theme.of(context).brightness;
    final radius = BorderRadius.circular(DsRadii.lg);
    final shape = RoundedRectangleBorder(
      borderRadius: radius,
      side: BorderSide(color: borderColor ?? t.border),
    );
    final content = Padding(padding: padding, child: child);

    final card = Material(
      color: background ?? t.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );

    final shadows = switch (elevation) {
      CardElevation.flat => const <BoxShadow>[],
      CardElevation.resting => DsShadows.card(brightness),
      CardElevation.raised => DsShadows.raised(brightness),
    };

    final lifted = shadows.isEmpty
        ? card
        : DecoratedBox(
            decoration: BoxDecoration(borderRadius: radius, boxShadow: shadows),
            child: card,
          );

    if (semanticLabel != null) {
      return Semantics(
        label: semanticLabel,
        button: onTap != null,
        container: true,
        child: lifted,
      );
    }
    return lifted;
  }
}
