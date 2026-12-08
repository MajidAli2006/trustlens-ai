from __future__ import annotations

import re

from app.schemas.invoice import BankDetails, SupplierRecord

_COMPANY_SUFFIX = re.compile(r"\b(ltd|limited|llc|inc|plc|co|company|gmbh)\b\.?")
_NON_ALNUM_SPACE = re.compile(r"[^a-z0-9 ]")
_WS = re.compile(r"\s+")


def _normalise_name(value: str) -> str:
    lowered = value.lower()
    stripped = _COMPANY_SUFFIX.sub("", lowered)
    return _WS.sub(" ", _NON_ALNUM_SPACE.sub("", stripped)).strip()


def _matches_name(record: SupplierRecord, candidate: str | None) -> bool:
    if not candidate:
        return False
    a = _normalise_name(record.name)
    b = _normalise_name(candidate)
    if not a or not b:
        return False
    return a == b or a in b or b in a


def _matches_email_domain(record: SupplierRecord, domain: str | None) -> bool:
    if not domain:
        return False
    d = domain.lower()
    return any(e.lower() == d for e in record.email_domains)


# Seeded trusted-supplier directory. Mirrors the client's demo directory so a
# verification produces the same result on device and on the server.
SEEDED_SUPPLIERS: list[SupplierRecord] = [
    SupplierRecord(
        id="sup_northwind",
        name="Northwind Supplies Ltd",
        email_domains=["northwind-supplies.co.uk"],
        bank_details=BankDetails(
            iban="GB29NWBK60161331926819",
            account_number="10029384",
            sort_code="40-11-22",
        ),
        note="Office & stationery supplier. Details confirmed March 2025.",
    ),
    SupplierRecord(
        id="sup_riverside",
        name="Riverside Print Co",
        email_domains=["riversideprint.co.uk"],
        bank_details=BankDetails(account_number="55779911", sort_code="09-01-28"),
        note="Printing & signage.",
    ),
    SupplierRecord(
        id="sup_meridian",
        name="Meridian IT Services Ltd",
        email_domains=["meridian-it.com"],
        bank_details=BankDetails(
            iban="GB82WEST12345698765432",
            account_number="70010544",
            sort_code="20-00-00",
        ),
        note="Managed IT support.",
    ),
]


class SupplierDirectory:
    """Read access to the trusted-supplier directory, with the same matching
    rules as the Dart ``InMemorySupplierRepository``: an email-domain match is
    preferred over a name match."""

    def __init__(self, suppliers: list[SupplierRecord]) -> None:
        self._suppliers = list(suppliers)

    @property
    def all(self) -> list[SupplierRecord]:
        return list(self._suppliers)

    def by_id(self, supplier_id: str) -> SupplierRecord | None:
        return next((s for s in self._suppliers if s.id == supplier_id), None)

    def match(
        self, name: str | None = None, email_domain: str | None = None
    ) -> SupplierRecord | None:
        for s in self._suppliers:
            if _matches_email_domain(s, email_domain):
                return s
        for s in self._suppliers:
            if _matches_name(s, name):
                return s
        return None
