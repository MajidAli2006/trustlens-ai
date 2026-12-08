from __future__ import annotations

from typing import Protocol

from app.schemas.invoice import InvoiceVerificationResult, SupplierRecord
from app.services.engine import invoice_parser
from app.services.engine.invoice_verifier import InvoiceVerifier
from app.services.engine.suppliers import SupplierDirectory


class InvoiceNotFoundError(LookupError):
    """Raised when an invoice-verification id is not present in the store."""


class SupplierNotFoundError(LookupError):
    """Raised when a caller pins a ``supplier_id`` that the directory does not
    contain. Pinning an unknown id is treated as a client error rather than
    silently downgraded to an unmatched verification."""


class InvoiceStore(Protocol):
    """Persistence boundary for verification results."""

    def put(self, result: InvoiceVerificationResult) -> None: ...
    def get(self, verification_id: str) -> InvoiceVerificationResult | None: ...


class InMemoryInvoiceStore:
    """Process-local store keyed by verification id."""

    def __init__(self) -> None:
        self._results: dict[str, InvoiceVerificationResult] = {}

    def put(self, result: InvoiceVerificationResult) -> None:
        self._results[result.id] = result

    def get(self, verification_id: str) -> InvoiceVerificationResult | None:
        return self._results.get(verification_id)


class InvoiceService:
    """Parses pasted invoice text, resolves a supplier (the one pinned by the
    caller, otherwise an auto-match), delegates the assessment to the
    deterministic :class:`InvoiceVerifier`, and retains the result."""

    def __init__(
        self,
        verifier: InvoiceVerifier,
        suppliers: SupplierDirectory,
        store: InvoiceStore,
    ) -> None:
        self._verifier = verifier
        self._suppliers = suppliers
        self._store = store

    def list_suppliers(self) -> list[SupplierRecord]:
        return self._suppliers.all

    def verify_now(
        self, raw_text: str, supplier_id: str | None = None
    ) -> InvoiceVerificationResult:
        invoice = invoice_parser.parse(raw_text)
        if supplier_id is not None:
            supplier = self._suppliers.by_id(supplier_id)
            if supplier is None:
                raise SupplierNotFoundError(supplier_id)
        else:
            supplier = self._suppliers.match(
                name=invoice.supplier_name, email_domain=invoice.email_domain
            )
        result = self._verifier.verify(invoice, supplier)
        self._store.put(result)
        return result

    def get(self, verification_id: str) -> InvoiceVerificationResult:
        result = self._store.get(verification_id)
        if result is None:
            raise InvoiceNotFoundError(verification_id)
        return result
