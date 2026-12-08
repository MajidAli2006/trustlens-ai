import 'package:flutter/widgets.dart';

/// Named viewport sizes. Layout decisions adapt to the available width, not to a
/// device-type guess — a split-screen tablet or a resized desktop window is
/// treated by its real width.
enum ScreenSize { compact, medium, expanded, large }

abstract final class Breakpoints {
  static const double medium = 600;
  static const double expanded = 905;
  static const double large = 1240;

  static ScreenSize of(double width) {
    if (width >= large) return ScreenSize.large;
    if (width >= expanded) return ScreenSize.expanded;
    if (width >= medium) return ScreenSize.medium;
    return ScreenSize.compact;
  }
}

extension ScreenSizeX on ScreenSize {
  /// True on phones (and narrow windows) where bottom navigation and
  /// full-screen journeys are appropriate.
  bool get isCompact => this == ScreenSize.compact;

  /// True where a persistent navigation rail/sidebar and multi-column detail
  /// layouts are appropriate.
  bool get hasSidebar => index >= ScreenSize.expanded.index;
}

/// Rebuilds its [builder] with the current [ScreenSize] derived from the
/// nearest layout constraints.
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({required this.builder, super.key});

  final Widget Function(BuildContext context, ScreenSize size) builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          builder(context, Breakpoints.of(constraints.maxWidth)),
    );
  }
}

/// Centres content and caps its width on large viewports so line length and
/// form width stay comfortable.
class ContentColumn extends StatelessWidget {
  const ContentColumn({
    required this.child,
    this.maxWidth = 760,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
