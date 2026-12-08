from __future__ import annotations

import re
import uuid
from datetime import UTC, datetime

from app.schemas.analysis import (
    SEVERITY_WEIGHT,
    AnalysisResult,
    AnalysisStatus,
    DetectionSource,
    Finding,
    ProviderStatus,
    RiskLevel,
    ScamCategory,
    ScanInput,
)

from . import scorer, verification
from .rules import RULES, RULES_VERSION
from .url_analyzer import UrlAnalyzer

_MIN_ANALYSABLE_LENGTH = 12
_WS = re.compile(r"\s+")


class AnalysisEngine:
    """Deterministic, offline analysis engine. Mirrors the Dart client engine
    and shares the same JSON contract.

    No network calls and no model inference. Matching runs on the original text
    so evidence offsets stay valid for the client's evidence inspector.
    """

    def __init__(self, url_analyzer: UrlAnalyzer | None = None) -> None:
        self._url = url_analyzer or UrlAnalyzer()

    @property
    def ruleset_version(self) -> str:
        return RULES_VERSION

    @property
    def ruleset_size(self) -> int:
        return len(RULES)

    def analyze(self, scan: ScanInput) -> AnalysisResult:
        text = scan.content
        now = datetime.now(UTC)
        analysis_id = str(uuid.uuid4())

        if len(text.strip()) < 3:
            return self._inconclusive(
                analysis_id, now, text, "There was not enough text to analyse."
            )

        findings: list[Finding] = [
            f for rule in RULES if (f := rule.evaluate(text)) is not None
        ]
        findings.extend(self._url.analyze(text))
        findings.sort(key=lambda f: SEVERITY_WEIGHT[f.severity], reverse=True)

        if not findings and len(_WS.sub(" ", text).strip()) < _MIN_ANALYSABLE_LENGTH:
            return self._inconclusive(
                analysis_id,
                now,
                text,
                "The content was too short or generic to assess with confidence.",
            )

        assessment = scorer.score(findings)
        categories = self._categories(findings)
        steps = verification.build(findings)

        return AnalysisResult(
            analysis_id=analysis_id,
            status=AnalysisStatus.completed,
            risk_level=assessment.level,
            risk_index=assessment.index,
            score_version=RULES_VERSION,
            summary=self._summary(assessment.level, len(findings), categories),
            suspected_categories=categories,
            findings=findings,
            verification_steps=steps,
            limitations=self._limitations(findings),
            provider_status=[
                ProviderStatus(
                    name="backend-rules",
                    status="ok",
                    detail=(
                        "Deterministic server-side analysis " "(no external providers)."
                    ),
                )
            ],
            created_at=now,
            analysed_text=text,
        )

    @staticmethod
    def _inconclusive(
        analysis_id: str, now: datetime, text: str, reason: str
    ) -> AnalysisResult:
        return AnalysisResult(
            analysis_id=analysis_id,
            status=AnalysisStatus.inconclusive,
            risk_level=RiskLevel.inconclusive,
            risk_index=None,
            score_version=RULES_VERSION,
            summary=reason,
            limitations=[
                "Not enough evidence was available to reach an assessment.",
                "This is not a statement that the content is safe.",
            ],
            verification_steps=[verification.INDEPENDENT],
            created_at=now,
            analysed_text=text,
        )

    @staticmethod
    def _categories(findings: list[Finding]) -> list[ScamCategory]:
        seen: list[ScamCategory] = []
        for f in findings:
            if f.category is not None and f.category not in seen:
                seen.append(f.category)
        return seen[:4]

    @staticmethod
    def _summary(level: RiskLevel, count: int, categories: list[ScamCategory]) -> str:
        if level == RiskLevel.low and count == 0:
            return (
                "No significant risk indicators were observed in the information "
                "provided. This is not a guarantee that the content is safe."
            )
        plural = "indicator was" if count == 1 else "indicators were"
        base = f"{count} suspicious {plural} identified."
        if not categories:
            return base
        labels = ", ".join(c.value.replace("_", " ") for c in categories[:2])
        return f"{base} The pattern is consistent with {labels}."

    @staticmethod
    def _limitations(findings: list[Finding]) -> list[str]:
        out = ["Sender identity has not been independently verified."]
        if any(f.source == DetectionSource.static_url_analysis for f in findings):
            out.append(
                "Links were inspected statically only; no live reputation lookup "
                "was performed."
            )
        out.append(
            "This assessment is based on deterministic rules, not AI reasoning or "
            "external threat intelligence."
        )
        return out
