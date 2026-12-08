from __future__ import annotations

import re
import uuid
from datetime import UTC, datetime

from app.schemas.analysis import (
    SEVERITY_WEIGHT,
    AnalysisStatus,
    DetectionSource,
    Finding,
    FindingSeverity,
    RiskLevel,
    ScamCategory,
    VerificationStep,
)
from app.schemas.invoice import (
    ComparisonStatus,
    FieldComparison,
    Invoice,
    InvoiceVerificationResult,
    SupplierRecord,
)

from . import scorer, verification
from .rules import RULES, RULES_VERSION

_NON_ALNUM = re.compile(r"[^a-z0-9]")

_CONFIRM_BANK_CHANGE = VerificationStep(
    id="confirm_bank_change",
    description=(
        "Call the supplier on a number you already hold (not one from this "
        "invoice or email) to confirm any change of bank details before paying."
    ),
)
_MATCH_PREVIOUS = VerificationStep(
    id="match_previous_invoice",
    description=(
        "Compare the account details against a previous, trusted invoice or "
        "your records for this supplier."
    ),
)
_VERIFY_EXTRACTION = VerificationStep(
    id="verify_figures",
    description=(
        "Check the amount, invoice number and account details against the "
        "original document — extracted fields are best-effort."
    ),
)


class InvoiceVerifier:
    """Deterministic, offline invoice verification. Mirrors the Dart client
    verifier and shares the same JSON contract.

    It compares the invoice's payment details against the matched supplier on
    file, raises structured findings (a changed bank detail is the critical
    payment-redirection signal), runs the shared free-text fraud rules on the
    invoice wording, and scores with the shared scorer. No network access; the
    invoice is treated purely as untrusted data.
    """

    def verify(
        self, invoice: Invoice, supplier: SupplierRecord | None = None
    ) -> InvoiceVerificationResult:
        now = datetime.now(UTC)
        findings: list[Finding] = []
        comparisons = [] if supplier is None else self._compare(invoice, supplier)

        changed_bank_fields = [
            c.label.lower() for c in comparisons if c.is_critical_change
        ]

        if changed_bank_fields:
            assert supplier is not None
            findings.append(
                Finding(
                    code="BANK_DETAILS_CHANGED",
                    severity=FindingSeverity.critical,
                    evidence=_list_phrase(changed_bank_fields),
                    explanation=(
                        "The payment details on this invoice differ from the "
                        f"ones on file for {supplier.name}. Changing bank "
                        "details at the point of payment is the defining move "
                        "of invoice-redirection fraud."
                    ),
                    source=DetectionSource.heuristic,
                    category=ScamCategory.payment_redirection,
                )
            )

        if (
            supplier is not None
            and supplier.email_domains
            and invoice.email_domain is not None
            and not _matches_email_domain(supplier, invoice.email_domain)
        ):
            findings.append(
                Finding(
                    code="SENDER_DOMAIN_MISMATCH",
                    severity=FindingSeverity.high,
                    evidence=invoice.email_domain,
                    explanation=(
                        "The sender's email domain does not match the address "
                        f"on file for {supplier.name}. Look-alike domains are "
                        "used to impersonate a genuine supplier."
                    ),
                    source=DetectionSource.heuristic,
                    category=ScamCategory.invoice_fraud,
                )
            )

        if supplier is None:
            findings.append(
                Finding(
                    code="UNKNOWN_SUPPLIER",
                    severity=FindingSeverity.medium,
                    evidence=invoice.supplier_name or "unidentified supplier",
                    explanation=(
                        "This invoice could not be matched to a supplier in "
                        "your trusted directory, so its payment details cannot "
                        "be checked against a known-good reference. Verify the "
                        "supplier independently."
                    ),
                    source=DetectionSource.heuristic,
                    category=ScamCategory.invoice_fraud,
                )
            )

        # Shared free-text fraud rules on the original invoice wording.
        for rule in RULES:
            f = rule.evaluate(invoice.raw_text)
            if f is not None:
                findings.append(f)

        deduped = _dedupe_by_code(findings)
        deduped.sort(key=lambda f: SEVERITY_WEIGHT[f.severity], reverse=True)

        assessment = scorer.score(deduped)
        has_bank_change = bool(changed_bank_fields)

        return InvoiceVerificationResult(
            id=str(uuid.uuid4()),
            status=AnalysisStatus.completed,
            risk_level=assessment.level,
            risk_index=assessment.index,
            score_version=RULES_VERSION,
            summary=self._summary(
                assessment.level, len(deduped), supplier, has_bank_change
            ),
            invoice=invoice,
            matched_supplier=supplier,
            comparisons=comparisons,
            findings=deduped,
            verification_steps=self._steps(deduped, comparisons),
            limitations=self._limitations(supplier),
            created_at=now,
        )

    def _compare(
        self, invoice: Invoice, supplier: SupplierRecord
    ) -> list[FieldComparison]:
        rows: list[FieldComparison] = []

        def bank_row(label: str, on_file: str | None, on_invoice: str | None) -> None:
            status = _status_for(on_file, on_invoice)
            if status is None:
                return
            rows.append(
                FieldComparison(
                    label=label,
                    on_file=on_file,
                    on_invoice=on_invoice,
                    status=status,
                    is_bank_field=True,
                )
            )

        bank_row("IBAN", supplier.bank_details.iban, invoice.bank_details.iban)
        bank_row(
            "Account number",
            supplier.bank_details.account_number,
            invoice.bank_details.account_number,
        )
        bank_row(
            "Sort code",
            supplier.bank_details.sort_code,
            invoice.bank_details.sort_code,
        )

        file_domain = supplier.email_domains[0] if supplier.email_domains else None
        invoice_domain = invoice.email_domain
        email_status = _status_for(file_domain, invoice_domain)
        if email_status is not None:
            rows.append(
                FieldComparison(
                    label="Sender domain",
                    on_file=file_domain,
                    on_invoice=invoice_domain,
                    status=email_status,
                    is_bank_field=False,
                )
            )
        return rows

    @staticmethod
    def _summary(
        level: RiskLevel,
        count: int,
        supplier: SupplierRecord | None,
        has_bank_change: bool,
    ) -> str:
        if has_bank_change:
            assert supplier is not None
            return (
                "The payment details on this invoice do not match "
                f"{supplier.name} on file. This is the classic payment-"
                "redirection pattern — confirm any change by phone before paying."
            )
        if supplier is not None and count == 0:
            return (
                f"The payment details match {supplier.name} on file and no "
                "fraud indicators were found. This is not a guarantee that the "
                "invoice is genuine."
            )
        plural = "indicator was" if count == 1 else "indicators were"
        base = f"{count} {plural} identified on this invoice."
        if supplier is None:
            return (
                f"{base} The supplier could not be matched to your trusted "
                "directory."
            )
        return base

    @staticmethod
    def _steps(
        findings: list[Finding], comparisons: list[FieldComparison]
    ) -> list[VerificationStep]:
        steps: dict[str, VerificationStep] = {}
        has_bank_change = any(c.is_critical_change for c in comparisons)
        if has_bank_change or findings:
            steps[_CONFIRM_BANK_CHANGE.id] = _CONFIRM_BANK_CHANGE
        steps[_MATCH_PREVIOUS.id] = _MATCH_PREVIOUS
        for step in verification.build(findings):
            steps[step.id] = step
        steps[_VERIFY_EXTRACTION.id] = _VERIFY_EXTRACTION
        return list(steps.values())

    @staticmethod
    def _limitations(supplier: SupplierRecord | None) -> list[str]:
        return [
            (
                "The supplier was not matched to your directory, so no reference "
                "bank details were available to compare against."
                if supplier is None
                else "Supplier details come from a seeded demo directory, not a "
                "verified registry."
            ),
            "Field extraction is best-effort from text; always confirm figures "
            "against the original invoice.",
            "TrustLens cannot confirm an invoice is genuine — it highlights risk "
            "so you can verify independently.",
        ]


def _status_for(on_file: str | None, on_invoice: str | None) -> ComparisonStatus | None:
    nf = _normalise(on_file)
    ni = _normalise(on_invoice)
    if nf is None and ni is None:
        return None
    if nf is not None and ni is not None:
        return ComparisonStatus.match if nf == ni else ComparisonStatus.changed
    return (
        ComparisonStatus.new_on_invoice
        if nf is None
        else ComparisonStatus.missing_on_invoice
    )


def _normalise(value: str | None) -> str | None:
    if value is None:
        return None
    n = _NON_ALNUM.sub("", value.lower())
    return n or None


def _matches_email_domain(supplier: SupplierRecord, domain: str) -> bool:
    d = domain.lower()
    return any(e.lower() == d for e in supplier.email_domains)


def _dedupe_by_code(findings: list[Finding]) -> list[Finding]:
    seen: set[str] = set()
    out: list[Finding] = []
    for f in findings:
        if f.code not in seen:
            seen.add(f.code)
            out.append(f)
    return out


def _list_phrase(items: list[str]) -> str:
    if len(items) == 1:
        return items[0]
    if len(items) == 2:
        return f"{items[0]} and {items[1]}"
    return f"{', '.join(items[:-1])} and {items[-1]}"
