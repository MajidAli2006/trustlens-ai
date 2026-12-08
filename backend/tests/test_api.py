from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.api.deps import get_analysis_service
from app.main import app


@pytest.fixture()
def client() -> TestClient:
    # The service is a cached singleton; clear it so each test starts clean.
    get_analysis_service.cache_clear()
    return TestClient(app)


def test_health(client: TestClient) -> None:
    resp = client.get("/api/v1/health")
    assert resp.status_code == 200
    assert resp.json()["status"] == "ok"


def test_ready_reports_ruleset(client: TestClient) -> None:
    resp = client.get("/api/v1/ready")
    body = resp.json()
    assert resp.status_code == 200
    assert body["rule_count"] > 0
    assert body["score_version"]


def test_scan_then_analyse_flow(client: TestClient) -> None:
    create = client.post(
        "/api/v1/scans",
        json={
            "type": "sms",
            "content": (
                "URGENT: confirm your password and share the one-time code we "
                "sent at http://secure-login.xyz"
            ),
        },
    )
    assert create.status_code == 201
    scan = create.json()
    assert scan["status"] == "queued"
    assert scan["analysis_id"] is None

    analyse = client.post(f"/api/v1/scans/{scan['id']}/analyse")
    assert analyse.status_code == 200
    result = analyse.json()
    assert result["status"] == "completed"
    assert result["findings"]

    # Idempotent: a second analyse returns the same analysis id.
    again = client.post(f"/api/v1/scans/{scan['id']}/analyse")
    assert again.json()["analysis_id"] == result["analysis_id"]

    # The scan now points at its analysis.
    fetched = client.get(f"/api/v1/scans/{scan['id']}").json()
    assert fetched["analysis_id"] == result["analysis_id"]

    # And the analysis is retrievable on its own.
    got = client.get(f"/api/v1/analyses/{result['analysis_id']}")
    assert got.status_code == 200
    assert got.json()["analysis_id"] == result["analysis_id"]


def test_one_shot_analyse(client: TestClient) -> None:
    resp = client.post(
        "/api/v1/analyses",
        json={"type": "email", "content": "Hello, confirming our meeting tomorrow."},
    )
    assert resp.status_code == 201
    assert resp.json()["risk_level"] in {"low", "caution", "inconclusive"}


def test_missing_scan_is_404(client: TestClient) -> None:
    assert client.get("/api/v1/scans/does-not-exist").status_code == 404
    assert client.post("/api/v1/scans/nope/analyse").status_code == 404


def test_missing_analysis_is_404(client: TestClient) -> None:
    assert client.get("/api/v1/analyses/nope").status_code == 404


def test_empty_content_rejected_by_schema(client: TestClient) -> None:
    resp = client.post("/api/v1/scans", json={"type": "text", "content": ""})
    assert resp.status_code == 422


def test_oversized_content_rejected(client: TestClient) -> None:
    resp = client.post(
        "/api/v1/scans",
        json={"type": "text", "content": "x" * 20_001},
    )
    assert resp.status_code == 422


def test_delete_scan(client: TestClient) -> None:
    scan = client.post(
        "/api/v1/scans", json={"type": "text", "content": "some content here"}
    ).json()
    assert client.delete(f"/api/v1/scans/{scan['id']}").status_code == 204
    assert client.get(f"/api/v1/scans/{scan['id']}").status_code == 404
