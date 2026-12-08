/// TrustLens AI design system.
///
/// Design tokens, light/dark theming via a [TrustColors] theme extension, and
/// an accessible component library shared across every feature. Features read
/// semantic colours with `context.trust` and compose these components rather
/// than styling widgets ad hoc.
library;

// Components
export 'src/components/app_card.dart';
export 'src/components/evidence_card.dart';
export 'src/components/info_banner.dart';
export 'src/components/risk_badge.dart';
export 'src/components/risk_meter.dart';
export 'src/components/skeleton.dart';
export 'src/components/states.dart';
export 'src/components/status_chip.dart';
export 'src/components/trust_button.dart';
// Layout
export 'src/layout/breakpoints.dart';
// Theme
export 'src/theme/app_theme.dart';
export 'src/theme/trust_colors.dart';
// Tokens
export 'src/tokens/ds_colors.dart';
export 'src/tokens/ds_effects.dart';
export 'src/tokens/ds_motion.dart';
export 'src/tokens/ds_risk.dart';
export 'src/tokens/ds_spacing.dart';
export 'src/tokens/ds_typography.dart';
