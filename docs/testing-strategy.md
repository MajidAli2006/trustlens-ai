# Testing strategy

Tests prove behaviour, not coverage theatre. We report only measured results.

## Implemented (MVP)

- **Engine unit tests** (`apps/trustlens_app/test/analysis/`): determinism,
  index bounds (0–100), every finding has code/explanation/source, per-scenario
  expectations (bank urgency, payment redirection, family impersonation,
  delivery, legitimate → low, short → inconclusive), evidence-offset validity,
  and `AnalysisResult` JSON round-trip.
- **Core unit tests** (`packages/core/test/`): `Result` fold/map/equality;
  `InputSanitizer` defang/redact/normalise.
- **Detection kernel tests** (`packages/detection/test/`): enum wire fallbacks
  (no "safe" value), scorer bounds, versioned rule set.
- **Remote provider tests** (`.../test/analysis/`): backend-response parsing,
  `analysedText` backfill, timeout/connection/401 failure mapping, and the
  `X-API-Key` header being sent only when configured.
- **App smoke/widget test**: boots to the dashboard with seeded demo history.
- **Backend tests** (`backend/tests/`): engine behaviour, the REST API,
  invoice verification, SQLite persistence round-trip, auth (401 + key accepted,
  health open), rate-limit 429, request-id echo, strict request bodies
  (unknown fields rejected), and analyse idempotency.

Run:
```bash
cd apps/trustlens_app && flutter test
cd packages/core && flutter test
cd packages/detection && flutter test
flutter analyze   # must be clean
cd backend && ruff check . && ruff format --check . && pytest
```

## Planned

- **Flutter:** cubit/bloc tests, repository tests, mapping tests, golden tests,
  navigation tests, responsive-layout tests, accessibility-semantics tests,
  integration tests for the scan→result→inspect journey.
- **Backend:** authorisation/tenant isolation (await multi-tenancy), file
  validation, **prompt-injection resistance**, AI response-schema validation,
  and provider-failure handling for the planned AI layer.
- **Evaluation dataset:** a versioned synthetic set of suspicious *and*
  legitimate examples to measure false positives/negatives, evidence grounding
  and inconclusive handling. Built from synthetic data only — never real
  victims' data or live malicious destinations.

Target ≥ 80% coverage of **critical domain/application logic** (not blanket
coverage), reported from actual `--coverage` runs.
