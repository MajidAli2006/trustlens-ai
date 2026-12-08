# Deployment

## Frontend (implemented)

The Flutter app builds to a static web bundle:

```bash
cd apps/trustlens_app
flutter build web            # output: build/web/
```

`build/web/` is static and can be served by any static host (Netlify, Vercel,
GitHub Pages, S3+CloudFront, Nginx). Mobile builds (`flutter build apk` /
`flutter build ipa`) and desktop (`flutter build macos`) use the standard
Flutter pipelines; iOS/Android release signing is environment-specific and not
committed.

Local preview of a built bundle:

```bash
python3 -m http.server 8137 --directory apps/trustlens_app/build/web
# then open http://localhost:8137
```

## Backend (implemented)

FastAPI, containerised (non-root image + healthcheck) and runnable via Docker
Compose, with health (`/api/v1/health`) and readiness (`/api/v1/ready`) checks
and a single environment template ([../backend/.env.example](../backend/.env.example)).

```bash
cd backend && docker compose up api
```

It runs with zero configuration (in-memory storage) and persists when
`TRUSTLENS_DATABASE_URL` is set (SQLite by default; PostgreSQL with a sync
driver). Full checklist in [PRODUCTION_READINESS.md](PRODUCTION_READINESS.md). A
database migration tool is planned before the schema is normalised (see
[data-model.md](data-model.md)). **No paid infrastructure is provisioned and
nothing is deployed externally without explicit authorisation.**

## Environments

`development`, `testing`, `staging`, `production` via environment configuration;
secrets are never committed (`.env*` is git-ignored except `.env.example`).
