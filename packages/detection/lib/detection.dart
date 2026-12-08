/// TrustLens AI detection kernel.
///
/// The deterministic, offline fraud-signal primitives shared by the analysis
/// and invoice features: the [Finding] model and its severity/category/source
/// enums, the keyword rule engine, the transparent [RiskScorer], and the
/// independent-[VerificationStep] catalogue. Pure domain logic with no Flutter
/// or framework dependencies, so either feature can depend on it without
/// depending on the other.
library;

export 'src/detection_enums.dart';
export 'src/finding.dart';
export 'src/keyword_rules.dart';
export 'src/risk_scorer.dart';
export 'src/text_matcher.dart';
export 'src/verification_catalog.dart';
export 'src/verification_step.dart';
