from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status

from app.api.deps import get_invoice_service
from app.api.validation import ensure_within_limit
from app.core.config import Settings, get_settings
from app.schemas.invoice import (
    InvoiceVerificationResult,
    InvoiceVerifyRequest,
    SupplierRecord,
)
from app.services.invoice_service import (
    InvoiceNotFoundError,
    InvoiceService,
    SupplierNotFoundError,
)

router = APIRouter()

_MIN_INVOICE_CHARS = 10


@router.post(
    "",
    response_model=InvoiceVerificationResult,
    status_code=status.HTTP_201_CREATED,
    summary="Verify an invoice in one call (parse, match a supplier, assess)",
)
def verify_now(
    request: InvoiceVerifyRequest,
    service: InvoiceService = Depends(get_invoice_service),
    settings: Settings = Depends(get_settings),
) -> InvoiceVerificationResult:
    ensure_within_limit(request.raw_text, "raw_text", settings)
    if len(request.raw_text.strip()) < _MIN_INVOICE_CHARS:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="raw_text is too short to verify.",
        )
    try:
        return service.verify_now(request.raw_text, request.supplier_id)
    except SupplierNotFoundError:
        raise HTTPException(
            status_code=404, detail="pinned supplier_id not found"
        ) from None


@router.get(
    "/suppliers",
    response_model=list[SupplierRecord],
    summary="List the trusted-supplier directory",
)
def list_suppliers(
    service: InvoiceService = Depends(get_invoice_service),
) -> list[SupplierRecord]:
    return service.list_suppliers()


@router.get(
    "/{verification_id}",
    response_model=InvoiceVerificationResult,
    summary="Fetch a verification result",
)
def get_verification(
    verification_id: str,
    service: InvoiceService = Depends(get_invoice_service),
) -> InvoiceVerificationResult:
    try:
        return service.get(verification_id)
    except InvoiceNotFoundError:
        raise HTTPException(
            status_code=404, detail="invoice verification not found"
        ) from None
