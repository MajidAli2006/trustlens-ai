import 'package:flutter/animation.dart';

/// Motion tokens. Durations are intentionally short and purposeful; respect the
/// platform reduced-motion preference before animating (see [DsMotion.resolve]).
abstract final class DsMotion {
  static const Duration instant = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration medium = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 420);

  static const Curve standard = Curves.easeInOutCubic;
  static const Curve decelerate = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;

  /// Returns [Duration.zero] when the user has asked for reduced motion,
  /// otherwise [duration]. Callers should prefer this over raw durations.
  static Duration resolve(Duration duration, {required bool reduceMotion}) =>
      reduceMotion ? Duration.zero : duration;
}
