from __future__ import annotations

from fastapi import APIRouter, Depends

from app.core.security import require_api_key

from . import analyses, health, invoices, scans

# Health probes stay open so an orchestrator can reach them without a key.
# The data routes require the API key when one is configured; when none is,
# ``require_api_key`` is a no-op and the routes are open (local development).
_protected = [Depends(require_api_key)]

api_router = APIRouter()
api_router.include_router(health.router, tags=["health"])
api_router.include_router(
    scans.router, prefix="/scans", tags=["scans"], dependencies=_protected
)
api_router.include_router(
    analyses.router, prefix="/analyses", tags=["analyses"], dependencies=_protected
)
api_router.include_router(
    invoices.router, prefix="/invoices", tags=["invoices"], dependencies=_protected
)
