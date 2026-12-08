# Accessibility

Target: **WCAG 2.2 AA** where applicable. We do not claim conformance beyond
what has been tested.

## Implemented in the MVP

- **Never colour-only:** every `RiskTone` pairs its colour with a distinct icon
  and a text label (`RiskBadge`, `RiskMeter`, evidence highlights). Highlighted
  evidence is also bold + underlined, not just tinted.
- **Semantic labels** on risk indicators, evidence cards, stat tiles, buttons
  and the scan input.
- **Chart alternative:** the risk-distribution bar exposes a full textual
  summary ("3 scans: 2 High risk, 1 Caution advised, …") and hides the decorative
  bar from the semantics tree.
- **Reduced motion:** the risk gauge and skeleton loaders honour
  `MediaQuery.disableAnimations` (reduced-motion preference) and fall back to
  static rendering.
- **Large touch targets:** 52dp minimum button height, generous tap areas.
- **Dynamic text / responsive:** layouts reflow by width and tolerate text
  scaling.

## Planned / to verify

- Formal screen-reader passes: **VoiceOver** (iOS/macOS), **TalkBack**
  (Android), **NVDA** + browser a11y tools (web).
- Logical focus order and visible focus indicators audited per screen.
- Keyboard navigation coverage on web/desktop.
- Contrast ratios verified against AA for every token pair in light and dark.
- A **simplified result view** for users with low technical confidence.

Accessibility claims in the README are limited to the items above that are
actually implemented.
