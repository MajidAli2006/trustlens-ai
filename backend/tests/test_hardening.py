from __future__ import annotations

from pathlib import Path

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.api.deps import get_analysis_service, get_invoice_service
from app.core.config import Settings, get_settings
from app.core.middleware import RateLimitMiddleware, RequestContextMiddleware
from app.main import app
from app.schemas.analysis import ScanInput, ScanInputType


@pytest.fixture()
def client() -> TestClient:
    get_analysis_service.cache_clear()
    get_invoice_service.cache_clear()
    return TestClient(app)


# --- Persistence -----------------------------------------------------------


def test_sql_analysis_store_survives_a_new_engine(tmp_path: Path) -> None:
    from app.db.base import Database
    from app.db.stores import SqlAnalysisStore
    from app.services.analysis_service import AnalysisService
    from app.services.engine.engine import AnalysisEngine

    url = f"sqlite:///{tmp_path / 'trustlens.db'}"
    first = Database(url)
    first.create_all()
    service = AnalysisService(engine=AnalysisEngine(), store=SqlAnalysisStore(first))

    scan = service.create_scan(
        ScanInput(
            type=ScanInputType.text,
            content="confirm your password at http://secure-login.xyz",
        )
    )
    result = service.analyse_scan(scan.id)

    # A fresh connection to the same file sees the committed rows.
    reopened = SqlAnalysisStore(Database(url))
    assert reopened.get_scan(scan.id) is not None
    assert reopened.get_analysis(result.analysis_id).analysis_id == result.analysis_id
    assert [r.id for r in reopened.list_scans()] == [scan.id]
    assert reopened.delete_scan(scan.id) is True
    assert reopened.get_scan(scan.id) is None


def test_sql_invoice_store_round_trip(tmp_path: Path) -> None:
    from app.db.base import Database
    from app.db.stores import SqlInvoiceStore
    from app.services.engine.invoice_verifier import InvoiceVerifier
    from app.services.engine.suppliers import SEEDED_SUPPLIERS, SupplierDirectory
    from app.services.invoice_service import InvoiceService

    url = f"sqlite:///{tmp_path / 'invoices.db'}"
    database = Database(url)
    database.create_all()
    service = InvoiceService(
        verifier=InvoiceVerifier(),
        suppliers=SupplierDirectory(SEEDED_SUPPLIERS),
        store=SqlInvoiceStore(database),
    )

    result = service.verify_now(
        "Invoice from Acme Supplies Ltd\nAmount due: 1200.00\n"
        "Please remit to IBAN GB29NWBK60161331926819"
    )

    reopened = SqlInvoiceStore(Database(url))
    assert reopened.get(result.id).id == result.id


# --- Authentication --------------------------------------------------------


@pytest.fixture()
def keyed_client() -> TestClient:
    get_analysis_service.cache_clear()
    get_invoice_service.cache_clear()
    app.dependency_overrides[get_settings] = lambda: Settings(api_key="secret-key")
    client = TestClient(app)
    try:
        yield client
    finally:
        app.dependency_overrides.clear()


def test_data_route_requires_key_when_configured(keyed_client: TestClient) -> None:
    resp = keyed_client.post(
        "/api/v1/scans", json={"type": "text", "content": "hello there"}
    )
    assert resp.status_code == 401
    assert resp.headers.get("WWW-Authenticate") == "ApiKey"


def test_wrong_key_is_rejected(keyed_client: TestClient) -> None:
    resp = keyed_client.post(
        "/api/v1/scans",
        json={"type": "text", "content": "hello there"},
        headers={"X-API-Key": "wrong"},
    )
    assert resp.status_code == 401


def test_correct_key_is_accepted(keyed_client: TestClient) -> None:
    resp = keyed_client.post(
        "/api/v1/scans",
        json={"type": "text", "content": "hello there"},
        headers={"X-API-Key": "secret-key"},
    )
    assert resp.status_code == 201


def test_health_stays_open_with_key_configured(keyed_client: TestClient) -> None:
    assert keyed_client.get("/api/v1/health").status_code == 200


# --- Rate limiting ---------------------------------------------------------


def test_rate_limiter_returns_429_past_the_limit() -> None:
    sub = FastAPI()
    sub.add_middleware(RateLimitMiddleware, limit_per_minute=2)

    @sub.get("/ping")
    def ping() -> dict[str, bool]:
        return {"ok": True}

    client = TestClient(sub)
    assert client.get("/ping").status_code == 200
    assert client.get("/ping").status_code == 200
    blocked = client.get("/ping")
    assert blocked.status_code == 429
    assert "Retry-After" in blocked.headers


def test_rate_limiter_sweeps_stale_clients() -> None:
    import time
    from collections import deque

    limiter = RateLimitMiddleware(app=lambda *a, **k: None, limit_per_minute=5)
    limiter._sweep_interval = 1
    now = time.monotonic()
    limiter._hits["stale"] = deque([now - 120.0])
    limiter._hits["fresh"] = deque([now])

    limiter._maybe_sweep(now - limiter._window)

    assert "stale" not in limiter._hits
    assert "fresh" in limiter._hits


# --- Request context -------------------------------------------------------


def test_response_carries_request_id(client: TestClient) -> None:
    resp = client.get("/api/v1/health")
    assert resp.headers.get("X-Request-ID")


def test_inbound_request_id_is_echoed(client: TestClient) -> None:
    resp = client.get("/api/v1/health", headers={"X-Request-ID": "trace-123"})
    assert resp.headers.get("X-Request-ID") == "trace-123"


# --- Strict request bodies -------------------------------------------------


def test_scan_rejects_unknown_field(client: TestClient) -> None:
    resp = client.post(
        "/api/v1/scans",
        json={"type": "text", "content": "hello there", "injected": "x"},
    )
    assert resp.status_code == 422


def test_invoice_rejects_unknown_field(client: TestClient) -> None:
    resp = client.post(
        "/api/v1/invoices",
        json={"raw_text": "Invoice from Acme total 100", "injected": "x"},
    )
    assert resp.status_code == 422


def test_scan_rejects_overlong_source_label(client: TestClient) -> None:
    resp = client.post(
        "/api/v1/scans",
        json={"type": "text", "content": "hello there", "source_label": "z" * 300},
    )
    assert resp.status_code == 422


# --- Corrupt-row tolerance -------------------------------------------------


def test_list_scans_skips_a_corrupt_row(tmp_path: Path) -> None:
    """One poison payload must not deny the whole collection."""
    from datetime import UTC, datetime

    from app.db.base import Database
    from app.db.models import ScanRow
    from app.db.stores import SqlAnalysisStore
    from app.services.analysis_service import AnalysisService
    from app.services.engine.engine import AnalysisEngine

    url = f"sqlite:///{tmp_path / 'trustlens.db'}"
    database = Database(url)
    database.create_all()
    store = SqlAnalysisStore(database)
    service = AnalysisService(engine=AnalysisEngine(), store=store)

    good = service.create_scan(
        ScanInput(type=ScanInputType.text, content="a genuine scan")
    )

    # A row whose JSON document no longer matches the schema (e.g. written by an
    # older build) is inserted directly alongside the good one.
    with database.session() as session:
        session.merge(
            ScanRow(
                id="corrupt",
                created_at=datetime.now(UTC),
                payload='{"not":"a scan record"}',
            )
        )

    listed = [r.id for r in store.list_scans()]
    assert listed == [good.id]
    assert store.get_scan("corrupt") is None


# --- Error responses -------------------------------------------------------


def test_error_response_carries_cors_and_request_id(client: TestClient) -> None:
    """An unhandled error becomes a stable 500 that still receives CORS and a
    request id, and never leaks the internal exception."""

    async def _boom() -> None:
        raise RuntimeError("secret internal detail")

    app.add_api_route("/api/v1/_test_boom", _boom, methods=["GET"])
    try:
        tc = TestClient(app, raise_server_exceptions=False)
        resp = tc.get("/api/v1/_test_boom", headers={"Origin": "http://localhost:8137"})
        assert resp.status_code == 500
        assert (
            resp.headers.get("access-control-allow-origin") == "http://localhost:8137"
        )
        assert resp.headers.get("X-Request-ID")
        assert "secret internal detail" not in resp.text
    finally:
        app.router.routes = [
            r
            for r in app.router.routes
            if getattr(r, "path", None) != "/api/v1/_test_boom"
        ]


def test_oversized_request_is_rejected_with_413() -> None:
    sub = FastAPI()
    sub.add_middleware(RequestContextMiddleware, max_request_bytes=100)

    @sub.post("/echo")
    def echo() -> dict[str, bool]:
        return {"ok": True}

    client = TestClient(sub)
    resp = client.post(
        "/echo", headers={"Content-Length": "100000"}, content=b"x" * 200
    )
    assert resp.status_code == 413
    assert resp.headers.get("X-Request-ID")


# --- Rate-limit exemptions -------------------------------------------------


def test_probe_paths_are_exempt_from_rate_limiting() -> None:
    sub = FastAPI()
    sub.add_middleware(RateLimitMiddleware, limit_per_minute=1)

    @sub.get("/api/v1/health")
    def health() -> dict[str, bool]:
        return {"ok": True}

    @sub.get("/api/v1/ready")
    def ready() -> dict[str, bool]:
        return {"ok": True}

    @sub.get("/api/v1/scans")
    def scans() -> dict[str, bool]:
        return {"ok": True}

    client = TestClient(sub)
    # Probes stay open however often they are hit.
    for _ in range(5):
        assert client.get("/api/v1/health").status_code == 200
        assert client.get("/api/v1/ready").status_code == 200
    # A data route past the limit is still throttled.
    assert client.get("/api/v1/scans").status_code == 200
    assert client.get("/api/v1/scans").status_code == 429


# --- Non-ASCII key safety --------------------------------------------------


def test_non_ascii_api_key_is_unauthorised_not_500() -> None:
    """A non-ASCII header value must be rejected as 401, never raise."""
    import asyncio

    from fastapi import HTTPException

    from app.core.security import require_api_key

    settings = Settings(api_key="secret-key")
    with pytest.raises(HTTPException) as caught:
        asyncio.run(require_api_key(x_api_key="kéy", settings=settings))
    assert caught.value.status_code == 401


# --- Idempotency under concurrency -----------------------------------------


def test_analyse_scan_is_idempotent_under_concurrency(tmp_path: Path) -> None:
    """Concurrent analyses of one scan converge on a single result id."""
    from concurrent.futures import ThreadPoolExecutor

    from app.db.base import Database
    from app.db.stores import SqlAnalysisStore
    from app.services.analysis_service import AnalysisService
    from app.services.engine.engine import AnalysisEngine

    url = f"sqlite:///{tmp_path / 'trustlens.db'}"
    database = Database(url)
    database.create_all()
    service = AnalysisService(engine=AnalysisEngine(), store=SqlAnalysisStore(database))
    scan = service.create_scan(
        ScanInput(type=ScanInputType.text, content="confirm your password now")
    )

    with ThreadPoolExecutor(max_workers=8) as pool:
        results = list(pool.map(lambda _: service.analyse_scan(scan.id), range(8)))

    ids = {r.analysis_id for r in results}
    assert len(ids) == 1
