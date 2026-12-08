from __future__ import annotations

from functools import lru_cache

from app.core.config import Settings, get_settings
from app.services.analysis_service import AnalysisService, AnalysisStore, InMemoryStore
from app.services.engine.engine import AnalysisEngine
from app.services.engine.invoice_verifier import InvoiceVerifier
from app.services.engine.suppliers import SEEDED_SUPPLIERS, SupplierDirectory
from app.services.invoice_service import (
    InMemoryInvoiceStore,
    InvoiceService,
    InvoiceStore,
)

# The services are cached per process. With in-memory stores their data lives
# for the process lifetime and is not shared across ``uvicorn`` workers; a
# multi-worker deployment needs a configured database so the stores share it.


@lru_cache
def _database() -> object:
    """The SQLAlchemy database, built once and migrated on first use.

    Imported lazily so the dependency is only required when persistence is
    configured; an in-memory deployment does not need SQLAlchemy installed.
    """
    from app.db.base import Database

    settings = get_settings()
    database = Database(settings.database_url)
    database.create_all()
    return database


def _analysis_store(settings: Settings) -> AnalysisStore:
    if settings.persistence_enabled:
        from app.db.stores import SqlAnalysisStore

        return SqlAnalysisStore(_database())
    return InMemoryStore()


def _invoice_store(settings: Settings) -> InvoiceStore:
    if settings.persistence_enabled:
        from app.db.stores import SqlInvoiceStore

        return SqlInvoiceStore(_database())
    return InMemoryInvoiceStore()


@lru_cache
def get_analysis_service() -> AnalysisService:
    """Process-wide analysis service. Backed by the configured database when
    one is set, otherwise by an in-memory store."""
    return AnalysisService(
        engine=AnalysisEngine(), store=_analysis_store(get_settings())
    )


@lru_cache
def get_invoice_service() -> InvoiceService:
    """Process-wide invoice-verification service with the seeded supplier
    directory. Results persist to the configured database when one is set,
    otherwise to an in-memory store."""
    return InvoiceService(
        verifier=InvoiceVerifier(),
        suppliers=SupplierDirectory(SEEDED_SUPPLIERS),
        store=_invoice_store(get_settings()),
    )
