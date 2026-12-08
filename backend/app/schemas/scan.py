from __future__ import annotations

from datetime import UTC, datetime

from pydantic import BaseModel, Field

from .analysis import AnalysisStatus, ScanInputType


class ScanRecord(BaseModel):
    id: str
    type: ScanInputType
    content: str
    source_label: str | None = None
    status: AnalysisStatus = AnalysisStatus.queued
    analysis_id: str | None = None
    created_at: datetime = Field(default_factory=lambda: datetime.now(UTC))
