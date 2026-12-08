from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.api.deps import get_invoice_service
from app.main import app
from app.services.engine import invoice_parser
from app.services.engine.invoice_verifier import InvoiceVerifier
from app.services.engine.suppliers import SEEDED_SUPPLIERS, SupplierDirectory

CHANGED_BANK = (
    "From: accounts@northwind-supplies.co.uk\n"
    "Northwind Supplies Ltd\n\n"
    "Hi, please find attached invoice INV-20418 for £4,250 for the March order.\n\n"
    "Please note our bank details have changed — kindly use the new account for "
    "this payment:\n"
    "Sort code: 20-00-00\n"
    "Account number: 55512345\n\n"
    "Payment is due immediately to avoid disruption to your account. Thanks."
)

MATCHING = (
    "From: billing@riversideprint.co.uk\n"
    "Riverside Print Co\n\n"
    "Invoice INV-7781 for £980.00 — banners and flyers for the May event.\n"
    "Payable within 30 days to our usual account:\n"
    "Sort code 09-01-28, account number 55779911.\n"
    "Thank you for your business."
)

UNKNOWN = (
    "From: finance@apex-trading-invoices.com\n"
    "Apex Trading Ltd\n\n"
    "Invoice INV-5540 for £7,900 is now overdue. Please act now and remit to the "
    "new account below as soon as possible:\n"
    "Sort code: 11-22-33\n"
    "Account: 44455566\n"
    "Failure to pay today may result in suspension of service."
)


# ---------------------------------------------------------------------------
# Engine
# ---------------------------------------------------------------------------
def _directory() -> SupplierDirectory:
    return SupplierDirectory(SEEDED_SUPPLIERS)


def test_parser_extracts_structured_fields() -> None:
    invoice = invoice_parser.parse(CHANGED_BANK)
    assert invoice.invoice_number == "INV-20418"
    assert invoice.amount == 4250.0
    assert invoice.amount_text == "£4,250"
    assert invoice.bank_details.sort_code == "20-00-00"
    assert invoice.bank_details.account_number == "55512345"
    assert invoice.email_domain == "northwind-supplies.co.uk"
    assert invoice.supplier_name == "Northwind Supplies Ltd"


def test_parser_does_not_treat_the_word_invoice_as_a_number() -> None:
    invoice = invoice_parser.parse("Please pay this invoice for £10.00 today.")
    assert invoice.invoice_number is None


def test_changed_bank_details_is_critical() -> None:
    directory = _directory()
    invoice = invoice_parser.parse(CHANGED_BANK)
    supplier = directory.match(
        name=invoice.supplier_name, email_domain=invoice.email_domain
    )
    result = InvoiceVerifier().verify(invoice, supplier)

    assert supplier is not None and supplier.id == "sup_northwind"
    assert result.risk_level.value == "critical"
    assert result.has_bank_detail_change
    assert any(f.code == "BANK_DETAILS_CHANGED" for f in result.findings)


def test_matching_invoice_is_low_with_no_false_alarm() -> None:
    directory = _directory()
    invoice = invoice_parser.parse(MATCHING)
    supplier = directory.match(
        name=invoice.supplier_name, email_domain=invoice.email_domain
    )
    result = InvoiceVerifier().verify(invoice, supplier)

    assert result.risk_level.value == "low"
    assert not result.has_bank_detail_change
    assert result.findings == []
    assert result.comparisons  # it was compared against the supplier on file


def test_unknown_supplier_is_flagged_without_a_comparison() -> None:
    directory = _directory()
    invoice = invoice_parser.parse(UNKNOWN)
    supplier = directory.match(
        name=invoice.supplier_name, email_domain=invoice.email_domain
    )
    result = InvoiceVerifier().verify(invoice, supplier)

    assert supplier is None
    assert result.comparisons == []
    assert any(f.code == "UNKNOWN_SUPPLIER" for f in result.findings)


# ---------------------------------------------------------------------------
# API
# ---------------------------------------------------------------------------
@pytest.fixture()
def client() -> TestClient:
    get_invoice_service.cache_clear()
    return TestClient(app)


def test_verify_endpoint_flags_changed_bank_and_round_trips(client: TestClient) -> None:
    resp = client.post("/api/v1/invoices", json={"raw_text": CHANGED_BANK})
    assert resp.status_code == 201
    body = resp.json()
    assert body["risk_level"] == "critical"
    assert body["matched_supplier"]["id"] == "sup_northwind"
    assert body["comparisons"]

    fetched = client.get(f"/api/v1/invoices/{body['id']}")
    assert fetched.status_code == 200
    assert fetched.json()["id"] == body["id"]


def test_suppliers_endpoint_lists_the_directory(client: TestClient) -> None:
    resp = client.get("/api/v1/invoices/suppliers")
    assert resp.status_code == 200
    assert len(resp.json()) == len(SEEDED_SUPPLIERS)


def test_verify_rejects_too_short_text(client: TestClient) -> None:
    resp = client.post("/api/v1/invoices", json={"raw_text": "hi"})
    assert resp.status_code == 422


def test_pinned_supplier_id_is_honoured(client: TestClient) -> None:
    resp = client.post(
        "/api/v1/invoices",
        json={"raw_text": MATCHING, "supplier_id": "sup_riverside"},
    )
    assert resp.status_code == 201
    assert resp.json()["matched_supplier"]["id"] == "sup_riverside"


def test_unknown_pinned_supplier_id_is_404_not_a_silent_downgrade(
    client: TestClient,
) -> None:
    resp = client.post(
        "/api/v1/invoices",
        json={"raw_text": MATCHING, "supplier_id": "sup_does_not_exist"},
    )
    assert resp.status_code == 404


def test_unknown_verification_id_is_404(client: TestClient) -> None:
    resp = client.get("/api/v1/invoices/does-not-exist")
    assert resp.status_code == 404
