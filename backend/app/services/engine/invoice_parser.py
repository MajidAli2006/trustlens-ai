from __future__ import annotations

import re

from app.schemas.invoice import BankDetails, Invoice

# Requires a digit right after the prefix so the literal word "invoice" is not
# mistaken for a number (INV-20418 matches; "INVOICE" does not).
_INVOICE_NUMBER_PREFIXED = re.compile(r"\bINV-?\d[A-Z0-9-]*\b", re.IGNORECASE)
_INVOICE_NUMBER_LABELLED = re.compile(
    r"invoice\s*(?:number|no\.?|#|ref(?:erence)?)\s*[:#-]?\s*([A-Z0-9][A-Z0-9-]{2,})",
    re.IGNORECASE,
)
_AMOUNT = re.compile(r"([£$€])\s?([0-9][0-9,]*(?:\.[0-9]{1,2})?)")
_SORT_CODE = re.compile(r"\b(\d{2}-\d{2}-\d{2})\b")
_ACCOUNT_NUMBER = re.compile(
    r"\bacc(?:ount)?\.?\s*(?:number|no\.?|#)?\s*[:#-]?\s*(\d{7,9})\b",
    re.IGNORECASE,
)
_IBAN = re.compile(r"\b([A-Za-z]{2}\d{2}[A-Za-z0-9]{10,30})\b")
_EMAIL = re.compile(r"\b([A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,})\b")
_SUPPLIER_LABELLED = re.compile(
    r"(?:^|\n)\s*(?:from|supplier|vendor|company)\s*[:\-]\s*(.+)",
    re.IGNORECASE,
)
_SUPPLIER_SUFFIX = re.compile(
    r"\b([A-Z][A-Za-z&.,' -]{1,60}?\s(?:Ltd|Limited|LLC|Inc|PLC|GmbH|Co))\b"
)
_WS = re.compile(r"\s+")


def parse(text: str) -> Invoice:
    """Deterministic, offline extraction of structured fields from pasted invoice
    text. Conservative: a field that cannot be read with confidence is left
    ``None`` rather than guessed. Mirrors the Dart ``InvoiceParser`` so client
    and server agree."""
    iban = _first_group(_IBAN, text)
    return Invoice(
        raw_text=text,
        supplier_name=_supplier_name(text),
        invoice_number=_invoice_number(text),
        amount=_amount_value(text),
        currency_symbol=_currency(text),
        amount_text=_amount_text(text),
        contact_email=_first_group(_EMAIL, text),
        bank_details=BankDetails(
            iban=iban.upper() if iban else None,
            account_number=_first_group(_ACCOUNT_NUMBER, text),
            sort_code=_first_group(_SORT_CODE, text),
        ),
    )


def _invoice_number(text: str) -> str | None:
    prefixed = _INVOICE_NUMBER_PREFIXED.search(text)
    if prefixed is not None:
        return prefixed.group(0).upper()
    labelled = _INVOICE_NUMBER_LABELLED.search(text)
    return labelled.group(1).upper() if labelled else None


def _currency(text: str) -> str | None:
    m = _AMOUNT.search(text)
    return m.group(1) if m else None


def _amount_text(text: str) -> str | None:
    m = _AMOUNT.search(text)
    return f"{m.group(1)}{m.group(2)}" if m else None


def _amount_value(text: str) -> float | None:
    m = _AMOUNT.search(text)
    if m is None:
        return None
    try:
        return float(m.group(2).replace(",", ""))
    except ValueError:
        return None


def _supplier_name(text: str) -> str | None:
    # Prefer a company-suffixed name (…Ltd / …Co), which is unambiguous.
    suffix = _SUPPLIER_SUFFIX.search(text)
    if suffix is not None:
        return _tidy(suffix.group(1))
    # Otherwise a "From:/Supplier:" line, but never an email address.
    labelled = _SUPPLIER_LABELLED.search(text)
    if labelled is not None:
        value = labelled.group(1)
        if "@" not in value and value.strip():
            return _tidy(value)
    return None


def _tidy(value: str) -> str:
    return _WS.sub(" ", value).strip()


def _first_group(pattern: re.Pattern[str], text: str) -> str | None:
    m = pattern.search(text)
    if m is None:
        return None
    value = m.group(1) if m.lastindex else m.group(0)
    return value.strip() if value else None
