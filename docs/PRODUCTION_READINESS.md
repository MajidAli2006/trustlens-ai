# Production readiness

How to take TrustLens AI from a clone to a running deployment, what is already
in place, what you configure, and what is deliberately out of scope for this
MVP. The guiding principle: **the system runs and is testable with zero
configuration; production concerns are opt-in through one settings file.**

## Runs out of the box

With no configuration at all:

- The Flutter app runs entirely on-device against the deterministic engine — no
  account, API key or network. History persists locally across restarts.
- The FastAPI backend serves the same engine over HTTP with in-memory storage,
  authentication off, rate limiting off, and text logs.

```bash
# App
flutter pub get && cd apps/trustlens_app && flutter run -d chrome

# Backend
cd backend && pip install -r requirements-dev.txt && uvicorn app.main:app --reload
```

## What is already in place

| Concern | Status | Where |
|---------|--------|-------|
| Deterministic analysis engine (offline, explainable) | ✅ | `packages/detection`, `backend/app/services/engine` |
| Shared JSON contract, app ↔ backend | ✅ | [api-contracts.md](api-contracts.md) |
| Local persistence (app history, suppliers) | ✅ | `shared_preferences` store behind `KeyValueStore` |
| Backend persistence behind a Protocol | ✅ opt-in | `backend/app/db` |
| API-key authentication on data routes | ✅ opt-in | `backend/app/core/security.py` |
| In-process rate limiting | ✅ opt-in | `backend/app/core/middleware.py` |
| Request-id correlation + structured logging | ✅ | `backend/app/core/{middleware,logging}.py` |
| Strict request validation, no unknown fields | ✅ | Pydantic `extra="forbid"` |
| Global exception handler (no stack-trace leakage) | ✅ | `backend/app/main.py` |
| CORS, configurable origins | ✅ | `backend/app/main.py` |
| Docs gated out of production | ✅ | `backend/app/main.py` |
| Non-root Docker image + healthcheck | ✅ | `backend/Dockerfile` |
| CI: analyze, format, lint, tests, web build | ✅ | `.github/workflows` |
| SSRF-safe URL handling (static only, never fetched) | ✅ | [threat-model.md](threat-model.md) |
| Never labels content "safe" | ✅ | engine + tests |

## What you configure for production

All backend settings live in [backend/.env.example](../backend/.env.example),
each with a safe default. For a real deployment:

1. **Persistence** — set `TRUSTLENS_DATABASE_URL`. SQLite
   (`sqlite:///./trustlens.db`) needs no extra driver; PostgreSQL needs a sync
   driver (e.g. `psycopg`) added to `requirements.txt`.
2. **Authentication** — set `TRUSTLENS_API_KEY` to a long random string. The app
   sends it via `--dart-define=TRUSTLENS_API_KEY=...`.
3. **Rate limiting** — set `TRUSTLENS_RATE_LIMIT_PER_MINUTE` for a single
   instance; for multiple instances enforce limits at a shared gateway instead.
4. **CORS** — set `TRUSTLENS_CORS_ORIGINS` to the app's real origin(s).
5. **Environment** — set `TRUSTLENS_ENV=production` to hide `/docs` and the
   OpenAPI schema.
6. **Logging** — set `TRUSTLENS_LOG_JSON=true` to emit structured logs for a
   collector. Request and response bodies are never logged.

## Deployment notes

- The service is stateless apart from its configured database, so it scales
  horizontally behind a load balancer. Run it under a process manager
  (`uvicorn`/`gunicorn` with workers) behind TLS termination.
- The in-process rate limiter is per process. With more than one worker or host,
  move rate limiting to the gateway; the setting then stays at `0`.
- Health (`/api/v1/health`) and readiness (`/api/v1/ready`) are unauthenticated
  for orchestrator probes; readiness reports the loaded ruleset version.
- The Docker image runs as a non-root user and writes its SQLite file to a
  mounted volume (`/data`).

## Deliberately out of scope for this MVP

Called out honestly rather than implied:

- **Database migrations.** Rows store document-style JSON, so the schema is
  stable; a migration tool (e.g. Alembic) would be added before evolving it.
- **Multi-tenancy / per-user accounts.** The API key is a single shared
  credential, suitable for a trusted client, not per-user authorization.
- **Secret management.** Secrets come from the environment; wire a real secret
  manager (Vault, cloud KMS) in your deployment.
- **The AI reasoning layer and Trusted Circle** — tracked in
  [roadmap.md](roadmap.md). Any such layer is additive and must be attributed
  via `DetectionSource`/`ProviderStatus`; it never replaces the deterministic
  engine.

## Verifying a clone

```bash
# Flutter
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed .
(cd apps/trustlens_app && flutter test)
(cd packages/core && flutter test)
(cd packages/detection && flutter test)
(cd apps/trustlens_app && flutter build web --release)

# Backend
cd backend && pip install -r requirements-dev.txt
ruff check . && ruff format --check . && pytest
```
