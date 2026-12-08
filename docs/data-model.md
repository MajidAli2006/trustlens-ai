# Data model

## Client domain (implemented)

```mermaid
classDiagram
  class ScanInput { type; content; sourceLabel }
  class AnalysisResult { analysisId; status; riskLevel; riskIndex; scoreVersion; summary; createdAt }
  class Finding { code; severity; evidence; explanation; source; category; matches }
  class EvidenceMatch { start; end }
  class VerificationStep { id; description; detail }
  class ProviderStatus { name; status; detail }
  class AnalysisRecord { title; isDemo }

  AnalysisRecord --> ScanInput
  AnalysisRecord --> AnalysisResult
  AnalysisResult "1" --> "*" Finding
  AnalysisResult "1" --> "*" VerificationStep
  AnalysisResult "1" --> "*" ProviderStatus
  Finding "1" --> "*" EvidenceMatch
```

See `apps/trustlens_app/lib/features/analysis/domain/models/` and
[api-contracts.md](api-contracts.md).

## Backend persistence (implemented)

The backend persists behind a store `Protocol`, selected by configuration
(`TRUSTLENS_DATABASE_URL`): in-memory by default, or SQLAlchemy 2 over SQLite
(default) or PostgreSQL. Records are stored as **document-style JSON payloads**
keyed by id (`scans`, `analyses`, `invoice_verifications`), which keeps rows in
step with the Pydantic models and matches the in-memory store exactly. See
`backend/app/db/`.

### Planned normalisation and tenancy

A normalised schema — `users`, `workspaces` (personal/family/business),
`findings`, `suppliers`, `supplier_verifications`, `investigations`,
`circles`/`review_requests`, and an append-only `audit_log`, with a
`workspace_id` on every tenant-owned row and a migration tool (e.g. Alembic) —
is planned alongside multi-tenancy (see [roadmap.md](roadmap.md)).
