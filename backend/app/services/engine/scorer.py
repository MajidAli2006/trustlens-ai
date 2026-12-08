from __future__ import annotations

from dataclasses import dataclass

from app.schemas.analysis import (
    SEVERITY_WEIGHT,
    Finding,
    FindingSeverity,
    RiskLevel,
)

_HIGH_THRESHOLD = 45
_CAUTION_THRESHOLD = 18
_CRITICAL_INDEX_THRESHOLD = 75


@dataclass
class RiskAssessment:
    index: int
    level: RiskLevel


def score(findings: list[Finding]) -> RiskAssessment:
    """Versioned (rules-v1) scoring. The index is the capped sum of per-finding
    severity weights; it ranks and displays relative risk and is not a
    calibrated probability of fraud."""
    raw = sum(SEVERITY_WEIGHT[f.severity] for f in findings)
    index = max(0, min(100, raw))
    has_critical = any(f.severity == FindingSeverity.critical for f in findings)

    if has_critical or index >= _CRITICAL_INDEX_THRESHOLD:
        level = RiskLevel.critical
    elif index >= _HIGH_THRESHOLD:
        level = RiskLevel.high
    elif index >= _CAUTION_THRESHOLD:
        level = RiskLevel.caution
    else:
        level = RiskLevel.low
    return RiskAssessment(index=index, level=level)
