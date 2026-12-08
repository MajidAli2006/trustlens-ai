import 'package:design_system/design_system.dart';
import 'package:detection/detection.dart';

/// Presentation-layer mapping from domain risk concepts to design-system
/// [RiskTone]s. Keeps the domain free of UI concerns and the design system free
/// of domain knowledge.
extension RiskLevelView on RiskLevel {
  RiskTone get tone => switch (this) {
    RiskLevel.low => RiskTone.low,
    RiskLevel.caution => RiskTone.caution,
    RiskLevel.high => RiskTone.high,
    RiskLevel.critical => RiskTone.critical,
    RiskLevel.inconclusive => RiskTone.inconclusive,
  };
}

extension FindingSeverityView on FindingSeverity {
  RiskTone get tone => switch (this) {
    FindingSeverity.info => RiskTone.neutral,
    FindingSeverity.low => RiskTone.caution,
    FindingSeverity.medium => RiskTone.caution,
    FindingSeverity.high => RiskTone.high,
    FindingSeverity.critical => RiskTone.critical,
  };
}
