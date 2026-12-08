import 'package:equatable/equatable.dart';

import 'detection_enums.dart';
import 'finding.dart';

/// The outcome of scoring: a 0–100 index and the derived level.
class RiskAssessment extends Equatable {
  const RiskAssessment({required this.index, required this.level});
  final int index;
  final RiskLevel level;

  @override
  List<Object?> get props => [index, level];
}

/// Converts findings into a documented risk index and level.
///
/// The index is the capped sum of per-finding severity weights (see
/// [FindingSeverity.weight]); it ranks and displays relative risk and is not a
/// calibrated probability of fraud. Thresholds and weights are versioned as
/// `rules-v1` and documented in docs/risk-scoring.md.
abstract final class RiskScorer {
  static const int _highThreshold = 45;
  static const int _cautionThreshold = 18;
  static const int _criticalIndexThreshold = 75;

  static RiskAssessment score(List<Finding> findings) {
    final raw = findings.fold<int>(0, (sum, f) => sum + f.severity.weight);
    final index = raw.clamp(0, 100);

    final hasCritical = findings.any(
      (f) => f.severity == FindingSeverity.critical,
    );

    final RiskLevel level;
    if (hasCritical || index >= _criticalIndexThreshold) {
      level = RiskLevel.critical;
    } else if (index >= _highThreshold) {
      level = RiskLevel.high;
    } else if (index >= _cautionThreshold) {
      level = RiskLevel.caution;
    } else {
      level = RiskLevel.low;
    }

    return RiskAssessment(index: index, level: level);
  }
}
