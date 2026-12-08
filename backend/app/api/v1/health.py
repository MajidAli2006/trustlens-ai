from __future__ import annotations

from fastapi import APIRouter, Depends

from app import __version__
from app.api.deps import get_analysis_service
from app.services.analysis_service import AnalysisService

router = APIRouter()


@router.get("/health", summary="Liveness probe")
def health() -> dict[str, object]:
    return {"status": "ok", "version": __version__}


@router.get("/ready", summary="Readiness probe")
def ready(
    service: AnalysisService = Depends(get_analysis_service),
) -> dict[str, object]:
    # The engine runs in-process, so readiness confirms the ruleset loaded.
    return {"status": "ready", **service.ruleset_info()}
