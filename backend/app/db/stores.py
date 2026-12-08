from __future__ import annotations

import logging
from typing import TypeVar

from pydantic import BaseModel, ValidationError
from sqlalchemy import select

from app.db.base import Database
from app.db.models import AnalysisRow, InvoiceRow, ScanRow
from app.schemas.analysis import AnalysisResult
from app.schemas.invoice import InvoiceVerificationResult
from app.schemas.scan import ScanRecord

_logger = logging.getLogger("trustlens.store")

_T = TypeVar("_T", bound=BaseModel)


def _decode(model: type[_T], payload: str, row_id: str) -> _T | None:
    """Decode a stored JSON payload into ``model``.

    Returns None (and logs) when the row cannot be read, so one corrupt or
    schema-outdated row does not fail the whole read. The content itself is
    never logged.
    """
    try:
        return model.model_validate_json(payload)
    except ValidationError:
        _logger.warning(
            "skipping unreadable row id=%s model=%s", row_id, model.__name__
        )
        return None


class SqlAnalysisStore:
    """``AnalysisStore`` backed by SQLAlchemy.

    Records are persisted as JSON documents keyed by id, which keeps the table
    in step with the Pydantic models and matches the in-memory store's
    behaviour exactly. ``merge`` makes writes idempotent (insert or update).
    """

    def __init__(self, database: Database) -> None:
        self._db = database

    def put_scan(self, record: ScanRecord) -> None:
        with self._db.session() as session:
            session.merge(
                ScanRow(
                    id=record.id,
                    created_at=record.created_at,
                    payload=record.model_dump_json(),
                )
            )

    def get_scan(self, scan_id: str) -> ScanRecord | None:
        with self._db.session() as session:
            row = session.get(ScanRow, scan_id)
            if row is None:
                return None
            return _decode(ScanRecord, row.payload, row.id)

    def list_scans(self) -> list[ScanRecord]:
        with self._db.session() as session:
            # id is a deterministic tie-break when created_at is equal.
            rows = (
                session.execute(
                    select(ScanRow).order_by(ScanRow.created_at.desc(), ScanRow.id)
                )
                .scalars()
                .all()
            )
            # Skip any single unreadable row rather than failing the whole
            # listing (one poison record must not deny the collection).
            decoded = [_decode(ScanRecord, r.payload, r.id) for r in rows]
            return [r for r in decoded if r is not None]

    def delete_scan(self, scan_id: str) -> bool:
        with self._db.session() as session:
            row = session.get(ScanRow, scan_id)
            if row is None:
                return False
            session.delete(row)
            return True

    def put_analysis(self, result: AnalysisResult) -> None:
        with self._db.session() as session:
            session.merge(
                AnalysisRow(id=result.analysis_id, payload=result.model_dump_json())
            )

    def get_analysis(self, analysis_id: str) -> AnalysisResult | None:
        with self._db.session() as session:
            row = session.get(AnalysisRow, analysis_id)
            if row is None:
                return None
            return _decode(AnalysisResult, row.payload, row.id)


class SqlInvoiceStore:
    """``InvoiceStore`` backed by SQLAlchemy, keyed by verification id."""

    def __init__(self, database: Database) -> None:
        self._db = database

    def put(self, result: InvoiceVerificationResult) -> None:
        with self._db.session() as session:
            session.merge(InvoiceRow(id=result.id, payload=result.model_dump_json()))

    def get(self, verification_id: str) -> InvoiceVerificationResult | None:
        with self._db.session() as session:
            row = session.get(InvoiceRow, verification_id)
            if row is None:
                return None
            return _decode(InvoiceVerificationResult, row.payload, row.id)
