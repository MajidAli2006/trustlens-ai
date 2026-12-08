import 'package:flutter/material.dart';

import '../theme/trust_colors.dart';
import '../tokens/ds_spacing.dart';

/// A shimmering placeholder block for loading states. Falls back to a static
/// block when the user prefers reduced motion.
class Skeleton extends StatefulWidget {
  const Skeleton({
    this.width,
    this.height = 16,
    this.radius = DsRadii.xs,
    super.key,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.trust;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final base = t.surfaceVariant;
    final highlight = Color.alphaBlend(t.border.withValues(alpha: 0.6), base);

    final block = ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: widget.width ?? double.infinity,
        height: widget.height,
        child: reduceMotion
            ? ColoredBox(color: base)
            : AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(-1 - 2 * _controller.value, 0),
                        end: Alignment(1 - 2 * _controller.value, 0),
                        colors: [base, highlight, base],
                        stops: const [0.35, 0.5, 0.65],
                      ),
                    ),
                  );
                },
              ),
      ),
    );

    return ExcludeSemantics(child: block);
  }
}
