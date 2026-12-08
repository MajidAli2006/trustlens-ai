<div align="center">

# 🛡️ TrustLens AI

### Your second opinion before you trust, click, share or pay.

**Explainable fraud detection and independent verification for individuals, families and small businesses.**

[![Flutter](https://img.shields.io/badge/Flutter-3.38-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.10-0175C2?logo=dart)](https://dart.dev)
[![Backend](https://img.shields.io/badge/backend-FastAPI-009688?logo=fastapi)](backend/)
[![Architecture](https://img.shields.io/badge/architecture-clean%20%2B%20feature--first-5B6B7E)](docs/architecture.md)
[![Tests](https://img.shields.io/badge/tests-147%20passing-3FB950)](#quality-bar)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

<br/>

<img src="docs/screenshots/demo.gif" alt="TrustLens AI — guided walkthrough" width="300"/>

<sub>A guided walkthrough: dashboard → scan a suspicious message → explainable result and evidence → invoice payment-redirection check. Real screens from the running app.</sub>

</div>

---

## What this is

Fraud increasingly arrives as a *message*: a bank "security alert", a missed
delivery, an invoice whose bank details quietly changed, a relative texting from
a "new number". The failure is almost always the same — acting before verifying.

I built **TrustLens AI** to give people a calm, explainable second opinion
**before** they click, share or pay, and to walk them through verifying it for
themselves. It reads a message or an invoice, explains *what* looks risky, *why*,
and *how* detection reached that conclusion, then shows the exact steps to confirm
it independently.

It is **decision support, not a verdict.** It never guarantees detection, verifies
account ownership, moves money, or replaces a bank, a security professional or the
police. The final decision always rests with the person using it — and the app
says so, on every result.

> **Project status.** The Flutter app is fully functional today: it runs a real,
> deterministic analysis pipeline entirely on-device, with no account, API keys or
> network required. The FastAPI backend runs the same engine server-side over the
> same JSON contract, with optional SQLite persistence, API-key auth and rate
> limiting — all off by default, so it runs with zero configuration. A contextual
> reasoning layer, the Trusted Circle and some capture paths are still planned and
> tracked in [docs/roadmap.md](docs/roadmap.md). Nothing in this README describes a
> feature that isn't implemented; planned work is labelled as such.

## What it does

### 1 · Scan anything suspicious and get an explainable result

Paste a message, email, letter or link — or scan a QR code — and TrustLens returns
a transparent 0–100 risk index, a plain-language summary, and a breakdown of every
indicator it found. Each finding states **what** was observed, **why** it matters,
and **how** it was detected (a deterministic rule, static URL analysis, …), with
the matched text called out. The evidence inspector highlights the exact characters
that triggered each finding, because the engine runs on the *original* text.

Crucially, there is **no "safe" verdict** — the lowest level is "low observed risk".
A tool that tells you something is safe is a tool that will eventually be wrong at
the worst moment.

| Explainable result | Evidence & provenance |
|---|---|
| <img src="docs/screenshots/03-scan-result.jpg" width="380"/> | <img src="docs/screenshots/04-evidence.jpg" width="380"/> |

### 2 · Catch invoice-redirection fraud

Paste an invoice or payment email. TrustLens parses it, matches it to a supplier in
your trusted directory, and compares the payment details field by field. A quietly
changed sort code or account number — the hallmark of invoice-redirection fraud — is
flagged as critical, with the on-file value shown next to the one on the invoice.

| Critical result | Field-by-field comparison |
|---|---|
| <img src="docs/screenshots/05-invoice-result.jpg" width="380"/> | <img src="docs/screenshots/06-invoice-comparison.jpg" width="380"/> |

### 3 · A calm, accessible home base

A dashboard that summarises recent checks and risk distribution, full light/dark
theming, and a responsive shell that adapts from phone to desktop. The risk
distribution reads as colour, icon, label **and** count — never colour alone — and
the activity feed carries the same risk language through to every item.

| Dashboard · light | Dashboard · dark |
|---|---|
| <img src="docs/screenshots/01-dashboard-light.jpg" width="380"/> | <img src="docs/screenshots/07-dashboard-dark.jpg" width="380"/> |

<div align="center">
<img src="docs/screenshots/08-risk-distribution.jpg" alt="Risk distribution and recent activity" width="440"/>
</div>

## Why I built it this way

- **Deterministic and explainable over clever.** The analysis engine is a hybrid of
  keyword rules and static URL analysis. It runs the same input to the same result
  every time, and every finding is attributable. Fraud advice people act on has to
  be auditable — not the output of an opaque prompt.
- **Honest by construction.** No "safe" level. Every result carries its limitations
  ("sender identity has not been verified", "links were inspected statically only")
  and a "decision support, not a verdict" banner. Suspicious URLs are rendered inert
  and are **never** opened, followed or resolved — SSRF-safe by design.
- **Private by default.** In its default mode everything is processed on-device;
  nothing is uploaded. The optional backend exists for clients who prefer
  server-side analysis, and it keeps the exact same contract.
- **Accessible as a requirement, not a polish pass.** Risk is never conveyed by
  colour alone — every tone pairs a colour with an icon and a text label. Contrast
  is checked against WCAG AA, tap targets meet the 48px minimum, text scaling is
  honoured, and motion respects the reduced-motion preference.

## Architecture

A Dart **pub workspace** (single shared lockfile) with Melos for repo tasks, built
feature-first with Clean Architecture layering.

```
apps/trustlens_app/      Flutter app — feature-first, Clean Architecture
packages/core/           Result/Failure types, input sanitisation
packages/design_system/  Design tokens, TrustColors theme extension, components
packages/detection/      Shared deterministic detection kernel (pure Dart)
backend/                 FastAPI backend — the same engine, server-side
docs/                    Architecture, ADRs, risk model, threat model
```

```mermaid
flowchart TD
  subgraph App["apps/trustlens_app"]
    P[Presentation · Cubits + Widgets] --> D[Domain · models + repo interfaces]
    DATA[Data · local/remote providers + persistence] -. implements .-> D
    P --> DATA
  end
  App --> DET[detection · deterministic kernel]
  App --> DS[design_system]
  App --> CORE[core]
  DATA -. optional .-> BE[backend · FastAPI · same engine]
```

**Boundaries I hold to:** the domain layer is pure Dart (no Flutter, no design-system
imports); the design system has no domain knowledge; features map domain enums to
visual `RiskTone`s in a presentation mapper. Errors are modelled as
`Result<T, Failure>` values, never thrown. Full detail in
[docs/architecture.md](docs/architecture.md) and the [ADRs](docs/decisions/).

The risk index is a **transparent, versioned (`rules-v1`) sum of per-finding severity
weights, capped 0–100** — an artefact for ranking and display, not a calibrated
probability of fraud. Full table in [docs/risk-scoring.md](docs/risk-scoring.md).

## Run the demo (≈2 minutes)

Requires Flutter 3.38+ (Dart 3.10+).

```bash
flutter pub get
cd apps/trustlens_app && flutter run -d chrome
```

Then open **Scan → Try an example → Suspicious bank message → Analyse content**, and
tap **Inspect evidence**. Synthetic, safe scenarios are included for both scanning
(bank urgency, fake delivery, family impersonation, a legitimate message, an
inconclusive case) and invoices (a changed-bank-details invoice, a matching one, and
an unknown supplier).

## Run the backend (optional)

The app needs no backend — the same engine runs on-device. The FastAPI service exposes
that engine over HTTP for clients that prefer server-side analysis. It runs with **zero
configuration** (in-memory storage; auth and rate limiting off):

```bash
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements-dev.txt
uvicorn app.main:app --reload
```

Interactive API docs at `http://localhost:8000/docs`. Or with Docker:

```bash
cd backend && docker compose up api
```

Point the Flutter app at it with compile-time defines:

```bash
cd apps/trustlens_app
flutter run --dart-define=TRUSTLENS_USE_BACKEND=true \
            --dart-define=TRUSTLENS_API_BASE_URL=http://localhost:8000 \
            --dart-define=TRUSTLENS_API_KEY=your-key   # only if the backend requires one
```

**One place for configuration.** Every backend setting lives in
[backend/.env.example](backend/.env.example), each with a safe default. Copy it to
`backend/.env` and uncomment only what you want to change — persistence
(`TRUSTLENS_DATABASE_URL`), API-key auth (`TRUSTLENS_API_KEY`), rate limiting
(`TRUSTLENS_RATE_LIMIT_PER_MINUTE`), CORS, logging. Nothing has to be set to run and
test the system. See [docs/PRODUCTION_READINESS.md](docs/PRODUCTION_READINESS.md) for
the full deployment checklist.

## Quality bar

This is built to production standards, not demo standards.

- **147 passing tests** — 98 Flutter (98 = app + `core` + `detection`) and 49 backend
  (`pytest`): the deterministic engine and its scoring thresholds, URL-analysis
  branches, input sanitisation, persistence wiring, API hardening (auth, rate limiting,
  request-size caps, request-id handling, corrupt-row tolerance) and app boot.
- **Strict static analysis.** `flutter analyze` is clean with `strict-casts`,
  `strict-inference` and `strict-raw-types` enabled workspace-wide; the backend passes
  `ruff` with no warnings.
- **Consistent formatting** enforced by `dart format` and `ruff format` in CI.
- **CI on every push** — GitHub Actions runs analysis, format checks, the full test
  suites and a release web build for the app and the backend.

```bash
# Flutter
flutter analyze                               # clean, strict
dart format --output=none --set-exit-if-changed .
cd apps/trustlens_app && flutter test         # 79 tests
cd packages/core && flutter test              # 8 tests
cd packages/detection && flutter test         # 11 tests

# Backend
cd backend && pip install -r requirements-dev.txt
ruff check . && ruff format --check . && pytest   # 49 tests
```

## Tech stack

- **Frontend** — Flutter 3.38, Dart 3.10 · Bloc/Cubit · GoRouter · GetIt · Dio · shared_preferences
- **Design system** — design tokens + `ThemeExtension`, light/dark, accessible components, tokenised motion
- **Backend** — FastAPI · Pydantic v2 · SQLAlchemy 2 (SQLite default, Postgres optional) · Docker
- **Tooling** — pub workspaces · Melos · flutter_lints + strict analyzer · Ruff · GitHub Actions

## Security & privacy

Default mode processes content **on-device**; nothing is sent anywhere. URLs are
inspected statically only — TrustLens never opens, follows or resolves a link, and
renders suspicious URLs as inert, defanged text. All scanned content is treated as
untrusted data, never as instructions. The threat model (prompt injection,
cross-tenant access, malicious uploads, SSRF, token theft) is in
[docs/threat-model.md](docs/threat-model.md).

## Documentation

- [Product vision](docs/product-vision.md) · [Architecture](docs/architecture.md)
- [API contracts](docs/api-contracts.md) · [Risk scoring](docs/risk-scoring.md)
- [Analysis pipeline](docs/ai-analysis-pipeline.md) · [Threat model](docs/threat-model.md)
- [Accessibility](docs/accessibility.md) · [Roadmap](docs/roadmap.md)
- [Production readiness](docs/PRODUCTION_READINESS.md) · [Backend README](backend/README.md)
- [Architecture Decision Records](docs/decisions/)

## License

MIT — see [LICENSE](LICENSE). An open-source portfolio project. Not affiliated with,
and does not imitate, any real bank or product; all sample data is synthetic.
