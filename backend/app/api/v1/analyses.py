from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status

from app.api.deps import get_analysis_service
from app.api.validation import ensure_within_limit
from app.core.config import Settings, get_settings
from app.schemas.analysis import AnalysisResult, ScanInput
from app.services.analysis_service import AnalysisNotFoundError, AnalysisService

router = APIRouter()


@router.post(
    "",
    response_model=AnalysisResult,
    status_code=status.HTTP_201_CREATED,
    summary="Analyse content in one call (creates a scan, then runs the engine)",
)
def analyse_now(
    scan: ScanInput,
    service: AnalysisService = Depends(get_analysis_service),
    settings: Settings = Depends(get_settings),
) -> AnalysisResult:
    ensure_within_limit(scan.content, "content", settings)
    return service.analyse_now(scan)


@router.get("/{analysis_id}", response_model=AnalysisResult, summary="Fetch a result")
def get_analysis(
    analysis_id: str,
    service: AnalysisService = Depends(get_analysis_service),
) -> AnalysisResult:
    try:
        return service.get_analysis(analysis_id)
    except AnalysisNotFoundError:
        raise HTTPException(status_code=404, detail="analysis not found") from None
