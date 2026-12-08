from __future__ import annotations

from datetime import UTC, datetime
from enum import Enum

from pydantic import BaseModel, ConfigDict, Field

from app.schemas.analysis import (
    AnalysisStatus,
    Finding,
    RiskLevel,
    VerificationStep,
)


class ComparisonStatus(str, Enum):
    """Outcome of comparing one invoice field against the supplier on file. Wire
    values mirror the Dart ``ComparisonStatus`` enum names exactly."""

    match = "match"
    changed = "changed"
    new_on_invoice = "newOnInvoice"
    missing_on_invoice = "missingOnInvoice"


class BankDetails(BaseModel):
    iban: str | None = None
    account_number: str | None = None
    sort_code: str | None = None

    @property
    def has_any(self) -> bool:
        return any((self.iban, self.account_number, self.sort_code))


class Invoice(BaseModel):
    raw_text: str
    supplier_name: str | None = None
    invoice_number: str | None = None
    amount: float | None = None
    currency_symbol: str | None = None
    amount_text: str | None = None
    contact_email: str | None = None
    bank_details: BankDetails = Field(default_factory=BankDetails)

    @property
    def email_domain(self) -> str | None:
        email = self.contact_email
        if not email:
            return None
        at = email.rfind("@")
        if at < 0 or at == len(email) - 1:
            return None
        return email[at + 1 :].lower()


class SupplierRecord(BaseModel):
    id: str
    name: str
    email_domains: list[str] = Field(default_factory=list)
    bank_details: BankDetails = Field(default_factory=BankDetails)
    note: str | None = None


class FieldComparison(BaseModel):
    label: str
    on_file: str | None = None
    on_invoice: str | None = None
    status: ComparisonStatus
    is_bank_field: bool = False

    @property
    def is_critical_change(self) -> bool:
        return self.is_bank_field and self.status == ComparisonStatus.changed


class InvoiceVerificationResult(BaseModel):
    id: str
    status: AnalysisStatus
    risk_level: RiskLevel
    risk_index: int | None = None
    score_version: str
    summary: str
    invoice: Invoice
    matched_supplier: SupplierRecord | None = None
    comparisons: list[FieldComparison] = Field(default_factory=list)
    findings: list[Finding] = Field(default_factory=list)
    verification_steps: list[VerificationStep] = Field(default_factory=list)
    limitations: list[str] = Field(default_factory=list)
    created_at: datetime = Field(default_factory=lambda: datetime.now(UTC))

    @property
    def has_bank_detail_change(self) -> bool:
        return any(c.is_critical_change for c in self.comparisons)


class InvoiceVerifyRequest(BaseModel):
    """One-shot verification request: paste the invoice text, optionally pinning
    the supplier to compare against (otherwise it is matched automatically)."""

    model_config = ConfigDict(extra="forbid")

    raw_text: str = Field(min_length=1)
    supplier_id: str | None = Field(default=None, max_length=64)
