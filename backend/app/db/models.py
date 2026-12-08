from __future__ import annotations

from datetime import datetime

from sqlalchemy import DateTime, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class ScanRow(Base):
    """A registered scan. The full record is stored as a JSON document so the
    row stays in step with the Pydantic model; ``created_at`` is a column so
    listings can be ordered without decoding every payload."""

    __tablename__ = "scans"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), index=True)
    payload: Mapped[str] = mapped_column(Text)


class AnalysisRow(Base):
    """A completed analysis result, keyed by its analysis id."""

    __tablename__ = "analyses"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    payload: Mapped[str] = mapped_column(Text)


class InvoiceRow(Base):
    """An invoice-verification result, keyed by its verification id."""

    __tablename__ = "invoice_verifications"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    payload: Mapped[str] = mapped_column(Text)
