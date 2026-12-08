# API contracts

The analysis result is the central contract, shared between the Flutter models
(`AnalysisResult.toJson`/`fromJson`) and the FastAPI/Pydantic backend. Enums use
**snake_case wire names**.

## `AnalysisResult`

```json
{
  "analysis_id": "uuid",
  "status": "completed",
  "risk_level": "high",
  "risk_index": 58,
  "score_version": "rules-v1",
  "summary": "4 suspicious indicators were identified. The pattern is consistent with bank impersonation, urgency and pressure.",
  "suspected_categories": ["bank_impersonation", "urgency_pressure"],
  "findings": [
    {
      "code": "URL_BRAND_LOOKALIKE",
      "severity": "high",
      "evidence": "http://hsbc-secure-verify.top/login",
      "explanation": "The address mentions \"hsbc\" but its registrable domain is \"verify.top\"…",
      "source": "static_url_analysis",
      "category": "bank_impersonation",
      "matches": [{"start": 142, "end": 178}]
    }
  ],
  "verification_steps": [
    {"id": "verify_independently", "description": "Contact the organisation using a number you find yourself…"}
  ],
  "limitations": ["Sender identity has not been independently verified."],
  "provider_status": [{"name": "local-rules", "status": "ok", "detail": "Deterministic on-device analysis"}],
  "created_at": "2026-12-08T11:06:00Z"
}
```

### Enum wire values

| Type | Values |
|---|---|
| `status` | `queued`, `processing`, `completed`, `failed`, `inconclusive` |
| `risk_level` | `low`, `caution`, `high`, `critical`, `inconclusive` |
| `severity` | `info`, `low`, `medium`, `high`, `critical` |
| `source` | `deterministic_rule`, `static_url_analysis`, `threat_intelligence`, `llm_reasoning`, `ocr`, `heuristic` |

Notes:
- `risk_index` is `null` when `status` is `inconclusive`.
- `matches` are character offsets into the analysed text, used by the evidence
  inspector; they may be empty for sources without positional mapping.
- `analysed_text` is retained client-side for the inspector and is **not** part
  of the default wire payload.

## REST endpoints (backend)

Implemented and versioned under `/api/v1` (see
[../backend/README.md](../backend/README.md)):

```
GET  /api/v1/health                 GET  /api/v1/ready
POST /api/v1/scans                  GET  /api/v1/scans
GET  /api/v1/scans/{id}             DELETE /api/v1/scans/{id}
POST /api/v1/scans/{id}/analyse
POST /api/v1/analyses               GET  /api/v1/analyses/{id}
POST /api/v1/invoices               GET  /api/v1/invoices/{id}
GET  /api/v1/invoices/suppliers
```

`POST /scans/{id}/analyse` is idempotent (re-analysing returns the existing
result). The data routes require an `X-API-Key` header when the backend is
configured with `TRUSTLENS_API_KEY`; health and readiness are always open.
Per-user workspace ownership and multi-tenancy are tracked in
[roadmap.md](roadmap.md).
