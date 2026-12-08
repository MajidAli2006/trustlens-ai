# TrustLens AI — Backend

FastAPI service that owns the **authoritative, deterministic analysis engine**.
It mirrors the Dart client engine and shares the same JSON contract (see
[../docs/api-contracts.md](../docs/api-contracts.md)), so the Flutter app can run
fully on-device (demo mode) **or** against this backend with identical results.

> **Decision support only.** This service never guarantees detection, verifies
> account ownership, moves money, or replaces a bank, cybersecurity professional
> or the police. It never labels content "safe" — the lowest level is
> *low observed risk*. All scanned content is treated as untrusted **data**,
> never as instructions, and URLs are inspected **statically** (never fetched,
> resolved or followed — SSRF-safe by construction).

## Status

| Area | State |
|------|-------|
| Deterministic engine (rules + static URL analysis + scoring) | ✅ implemented, tested |
| REST API (scans, analyses, invoices, health/ready) | ✅ implemented, tested |
| OpenAPI docs (`/docs`, non-production only) | ✅ |
| Persistence (SQLAlchemy 2; SQLite default, Postgres optional) | ✅ opt-in, in-memory by default |
| API-key auth on data routes | ✅ opt-in, off by default |
| In-process rate limiting | ✅ opt-in, off by default |
| Request-id + structured (JSON) access logging | ✅ |
| Docker / Compose | ✅ |
| Multi-tenancy, AI reasoning layer | ⏳ planned (see [../docs/roadmap.md](../docs/roadmap.md)) |

Every production feature above has a **safe default and runs with zero
configuration**; see [Configuration](#configuration).

## Stack

FastAPI · Pydantic v2 · pydantic-settings · SQLAlchemy 2 · Uvicorn ·
pytest + httpx · Ruff. Begins as a **modular monolith** — no
microservices/Kubernetes without a demonstrated need.

## Layout

```
app/
  main.py              FastAPI app, middleware, global exception handler
  core/
    config.py          single settings source (TRUSTLENS_* prefix, safe defaults)
    security.py        API-key dependency (constant-time, no-op when unset)
    middleware.py      request-id + access logging, sliding-window rate limiter
    logging.py         text or JSON logs; bodies never logged
  schemas/             Pydantic contracts (analysis, scan, invoice)
  services/
    analysis_service.py   scan lifecycle + orchestration (store behind a Protocol)
    invoice_service.py    invoice parse + supplier match (store behind a Protocol)
    engine/               deterministic engine: rules, url_analyzer, scorer,
                          verification, text_matcher, engine, invoice_verifier
  db/
    base.py            SQLAlchemy engine + session scope
    models.py          row types (document-style JSON payloads)
    stores.py          SQL implementations of the store Protocols
  api/
    deps.py            DI wiring; selects SQL vs in-memory stores by config
    validation.py      shared request-size validator
    v1/                routers: health, scans, analyses, invoices
tests/                 test_engine.py, test_api.py, test_invoice.py, test_hardening.py
```

The persistence boundary is a `Protocol` (`AnalysisStore` / `InvoiceStore`).
`api/deps.py` selects `InMemoryStore` or the SQLAlchemy-backed store purely from
configuration, so endpoints and services are unchanged either way.

## Run locally

```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
uvicorn app.main:app --reload --port 8000
```

Then open the interactive API docs at **http://localhost:8000/docs**.

## Test

```bash
cd backend && source .venv/bin/activate
pytest -q
```

## Configuration

Every setting has a safe default and an environment override (prefix
`TRUSTLENS_`), all documented in one file: [`.env.example`](.env.example). Copy
it to `.env` and uncomment only what you want to change. With no `.env` the
service runs in memory, open, unthrottled, with text logs — ideal for local
evaluation.

| Setting | Default | Effect |
|---------|---------|--------|
| `TRUSTLENS_DATABASE_URL` | *(empty)* | Blank = in-memory; set a SQLAlchemy URL to persist |
| `TRUSTLENS_API_KEY` | *(empty)* | Blank = open; set to require `X-API-Key` on data routes |
| `TRUSTLENS_RATE_LIMIT_PER_MINUTE` | `0` | `0` = off; N = N requests/min per client |
| `TRUSTLENS_CORS_ORIGINS` | localhost dev origins | Comma-separated allowed origins |
| `TRUSTLENS_LOG_JSON` | `false` | `true` = one JSON object per log line |
| `TRUSTLENS_ENV` | `development` | `production` hides `/docs` and the OpenAPI schema |

## Lint & format

```bash
ruff check .
ruff format --check .
```

## Docker

```bash
cd backend
docker compose up api                 # API; persists to a SQLite volume
docker compose --profile with-db up   # API + Postgres (needs a sync driver)
```

## Endpoints (`/api/v1`)

Health routes are always open; the data routes below require `X-API-Key` when
`TRUSTLENS_API_KEY` is set.

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/health` | Liveness |
| GET | `/ready` | Readiness + loaded ruleset version |
| POST | `/scans` | Register content to analyse → `ScanRecord` |
| GET | `/scans` | List scans (newest first) |
| GET | `/scans/{id}` | Fetch one scan |
| POST | `/scans/{id}/analyse` | Run the engine (idempotent) → `AnalysisResult` |
| DELETE | `/scans/{id}` | Delete a scan |
| POST | `/analyses` | One-shot: create a scan and analyse it |
| GET | `/analyses/{id}` | Fetch a result |
| POST | `/invoices` | Verify an invoice (parse, match supplier, assess) |
| GET | `/invoices/suppliers` | List the trusted-supplier directory |
| GET | `/invoices/{id}` | Fetch a verification result |

### Example

```bash
curl -s -X POST http://localhost:8000/api/v1/analyses \
  -H 'Content-Type: application/json' \
  -d '{"type":"sms","content":"URGENT: confirm your password and read me the one-time code we sent, or your account will be suspended. http://hmrc-refund.xyz"}'
```

Returns a `critical` assessment with evidence offsets, suspected categories,
independent verification steps, and an explicit limitations list.

See [../docs/roadmap.md](../docs/roadmap.md) for sequencing and
[../docs/threat-model.md](../docs/threat-model.md) for the security posture.
