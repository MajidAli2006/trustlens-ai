from __future__ import annotations

import threading
import uuid
from typing import Protocol

from app.schemas.analysis import AnalysisResult, AnalysisStatus, ScanInput
from app.schemas.scan import ScanRecord
from app.services.engine.engine import AnalysisEngine

# A fixed pool of locks, selected by scan id, so concurrent analysis of the
# same scan is serialized (keeping analysis idempotent) while different scans
# proceed in parallel. Bounded in size regardless of how many scans exist.
_LOCK_POOL_SIZE = 64


class ScanNotFoundError(LookupError):
    """Raised when a scan id is not present in the store."""


class AnalysisNotFoundError(LookupError):
    """Raised when an analysis id is not present in the store."""


class AnalysisStore(Protocol):
    """Persistence boundary for scans and analysis results."""

    def put_scan(self, record: ScanRecord) -> None: ...
    def get_scan(self, scan_id: str) -> ScanRecord | None: ...
    def list_scans(self) -> list[ScanRecord]: ...
    def delete_scan(self, scan_id: str) -> bool: ...
    def put_analysis(self, result: AnalysisResult) -> None: ...
    def get_analysis(self, analysis_id: str) -> AnalysisResult | None: ...


class InMemoryStore:
    """Process-local store. Insertion order is preserved for stable listings."""

    def __init__(self) -> None:
        self._scans: dict[str, ScanRecord] = {}
        self._analyses: dict[str, AnalysisResult] = {}

    def put_scan(self, record: ScanRecord) -> None:
        self._scans[record.id] = record

    def get_scan(self, scan_id: str) -> ScanRecord | None:
        return self._scans.get(scan_id)

    def list_scans(self) -> list[ScanRecord]:
        # Newest first.
        return sorted(self._scans.values(), key=lambda r: r.created_at, reverse=True)

    def delete_scan(self, scan_id: str) -> bool:
        return self._scans.pop(scan_id, None) is not None

    def put_analysis(self, result: AnalysisResult) -> None:
        self._analyses[result.analysis_id] = result

    def get_analysis(self, analysis_id: str) -> AnalysisResult | None:
        return self._analyses.get(analysis_id)


class AnalysisService:
    """Owns the scan lifecycle and delegates the assessment to the deterministic
    :class:`AnalysisEngine`."""

    def __init__(self, engine: AnalysisEngine, store: AnalysisStore) -> None:
        self._engine = engine
        self._store = store
        self._locks = [threading.Lock() for _ in range(_LOCK_POOL_SIZE)]

    def _lock_for(self, scan_id: str) -> threading.Lock:
        return self._locks[hash(scan_id) % _LOCK_POOL_SIZE]

    def ruleset_info(self) -> dict[str, object]:
        """Ruleset metadata for readiness probes, without exposing the engine
        package to the API layer."""
        return {
            "score_version": self._engine.ruleset_version,
            "rule_count": self._engine.ruleset_size,
        }

    def create_scan(self, scan: ScanInput) -> ScanRecord:
        record = ScanRecord(
            id=str(uuid.uuid4()),
            type=scan.type,
            content=scan.content,
            source_label=scan.source_label,
            status=AnalysisStatus.queued,
        )
        self._store.put_scan(record)
        return record

    def list_scans(self) -> list[ScanRecord]:
        return self._store.list_scans()

    def get_scan(self, scan_id: str) -> ScanRecord:
        record = self._store.get_scan(scan_id)
        if record is None:
            raise ScanNotFoundError(scan_id)
        return record

    def delete_scan(self, scan_id: str) -> None:
        if not self._store.delete_scan(scan_id):
            raise ScanNotFoundError(scan_id)

    def analyse_scan(self, scan_id: str) -> AnalysisResult:
        """Run the engine for a stored scan. Idempotent: a scan that has already
        been analysed returns its existing result rather than re-running.

        A per-scan lock serializes concurrent calls for the same scan within
        this process, so two simultaneous requests cannot both run the engine
        and leave an orphaned analysis. (A multi-process deployment that needs
        the same guarantee should key it on a shared store.)
        """
        with self._lock_for(scan_id):
            record = self.get_scan(scan_id)
            if record.analysis_id is not None:
                existing = self._store.get_analysis(record.analysis_id)
                if existing is not None:
                    return existing

            result = self._engine.analyze(
                ScanInput(
                    type=record.type,
                    content=record.content,
                    source_label=record.source_label,
                )
            )
            self._store.put_analysis(result)
            record.status = result.status
            record.analysis_id = result.analysis_id
            self._store.put_scan(record)
            return result

    def analyse_now(self, scan: ScanInput) -> AnalysisResult:
        """One-shot convenience: create a scan and analyse it in a single call."""
        record = self.create_scan(scan)
        return self.analyse_scan(record.id)

    def get_analysis(self, analysis_id: str) -> AnalysisResult:
        result = self._store.get_analysis(analysis_id)
        if result is None:
            raise AnalysisNotFoundError(analysis_id)
        return result
