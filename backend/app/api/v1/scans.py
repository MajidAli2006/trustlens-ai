from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, Response, status

from app.api.deps import get_analysis_service
from app.api.validation import ensure_within_limit
from app.core.config import Settings, get_settings
from app.schemas.analysis import AnalysisResult, ScanInput
from app.schemas.scan import ScanRecord
from app.services.analysis_service import AnalysisService, ScanNotFoundError

router = APIRouter()


@router.post(
    "",
    response_model=ScanRecord,
    status_code=status.HTTP_201_CREATED,
    summary="Register content to be analysed",
)
def create_scan(
    scan: ScanInput,
    service: AnalysisService = Depends(get_analysis_service),
    settings: Settings = Depends(get_settings),
) -> ScanRecord:
    ensure_within_limit(scan.content, "content", settings)
    return service.create_scan(scan)


@router.get("", response_model=list[ScanRecord], summary="List scans (newest first)")
def list_scans(
    service: AnalysisService = Depends(get_analysis_service),
) -> list[ScanRecord]:
    return service.list_scans()


@router.get("/{scan_id}", response_model=ScanRecord, summary="Fetch one scan")
def get_scan(
    scan_id: str,
    service: AnalysisService = Depends(get_analysis_service),
) -> ScanRecord:
    try:
        return service.get_scan(scan_id)
    except ScanNotFoundError:
        raise HTTPException(status_code=404, detail="scan not found") from None


@router.post(
    "/{scan_id}/analyse",
    response_model=AnalysisResult,
    summary="Run the deterministic engine for a scan (idempotent)",
)
def analyse_scan(
    scan_id: str,
    service: AnalysisService = Depends(get_analysis_service),
) -> AnalysisResult:
    try:
        return service.analyse_scan(scan_id)
    except ScanNotFoundError:
        raise HTTPException(status_code=404, detail="scan not found") from None


@router.delete(
    "/{scan_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    response_class=Response,
    summary="Delete a scan",
)
def delete_scan(
    scan_id: str,
    service: AnalysisService = Depends(get_analysis_service),
) -> Response:
    try:
        service.delete_scan(scan_id)
    except ScanNotFoundError:
        raise HTTPException(status_code=404, detail="scan not found") from None
    return Response(status_code=status.HTTP_204_NO_CONTENT)
