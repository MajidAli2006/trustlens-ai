from __future__ import annotations

from datetime import UTC, datetime
from enum import Enum

from pydantic import BaseModel, ConfigDict, Field


# ---------------------------------------------------------------------------
# Enumerations (wire names mirror the Dart client exactly).
# ---------------------------------------------------------------------------
class AnalysisStatus(str, Enum):
    queued = "queued"
    processing = "processing"
    completed = "completed"
    failed = "failed"
    inconclusive = "inconclusive"


class RiskLevel(str, Enum):
    low = "low"
    caution = "caution"
    high = "high"
    critical = "critical"
    inconclusive = "inconclusive"


class FindingSeverity(str, Enum):
    info = "info"
    low = "low"
    medium = "medium"
    high = "high"
    critical = "critical"


#: Points each severity contributes to the rules-based risk index.
SEVERITY_WEIGHT: dict[FindingSeverity, int] = {
    FindingSeverity.info: 0,
    FindingSeverity.low: 6,
    FindingSeverity.medium: 14,
    FindingSeverity.high: 24,
    FindingSeverity.critical: 36,
}


class DetectionSource(str, Enum):
    deterministic_rule = "deterministic_rule"
    static_url_analysis = "static_url_analysis"
    threat_intelligence = "threat_intelligence"
    llm_reasoning = "llm_reasoning"
    ocr = "ocr"
    heuristic = "heuristic"


class ScamCategory(str, Enum):
    phishing = "phishing"
    smishing = "smishing"
    bank_impersonation = "bank_impersonation"
    government_impersonation = "government_impersonation"
    delivery_scam = "delivery_scam"
    fake_job_offer = "fake_job_offer"
    recruitment_scam = "recruitment_scam"
    investment_scam = "investment_scam"
    romance_scam = "romance_scam"
    marketplace_scam = "marketplace_scam"
    rental_scam = "rental_scam"
    invoice_fraud = "invoice_fraud"
    payment_redirection = "payment_redirection"
    family_impersonation = "family_impersonation"
    credential_request = "credential_request"
    otp_request = "otp_request"
    remote_access_request = "remote_access_request"
    unusual_payment_method = "unusual_payment_method"
    urgency_pressure = "urgency_pressure"


class ScanInputType(str, Enum):
    text = "text"
    sms = "sms"
    messaging = "messaging"
    email = "email"
    url = "url"
    screenshot = "screenshot"
    letter = "letter"
    pdf = "pdf"
    qr_code = "qr_code"
    call_description = "call_description"


# ---------------------------------------------------------------------------
# Models
# ---------------------------------------------------------------------------
class EvidenceMatch(BaseModel):
    start: int
    end: int


class Finding(BaseModel):
    code: str
    severity: FindingSeverity
    evidence: str
    explanation: str
    source: DetectionSource
    category: ScamCategory | None = None
    matches: list[EvidenceMatch] = Field(default_factory=list)


class VerificationStep(BaseModel):
    id: str
    description: str
    detail: str | None = None


class ProviderStatus(BaseModel):
    name: str
    status: str
    detail: str | None = None


class ScanInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    type: ScanInputType = ScanInputType.text
    content: str = Field(min_length=1)
    source_label: str | None = Field(default=None, max_length=200)


class AnalysisResult(BaseModel):
    analysis_id: str
    status: AnalysisStatus
    risk_level: RiskLevel
    risk_index: int | None = None
    score_version: str
    summary: str
    suspected_categories: list[ScamCategory] = Field(default_factory=list)
    findings: list[Finding] = Field(default_factory=list)
    verification_steps: list[VerificationStep] = Field(default_factory=list)
    limitations: list[str] = Field(default_factory=list)
    provider_status: list[ProviderStatus] = Field(default_factory=list)
    created_at: datetime = Field(default_factory=lambda: datetime.now(UTC))
    analysed_text: str | None = None
