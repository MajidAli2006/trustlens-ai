# Roadmap & progress

Honest status tracker. ✅ done · 🟡 in progress · ⬜ planned.

## Phase 0 — Foundation ✅
- ✅ Inspect repo/toolchain; define MVP; pub-workspace + Melos scaffold
- ✅ Core package (`Result`, `Failure`, `InputSanitizer`)
- ✅ Design system (tokens, `TrustColors` theme extension, components)
- ✅ ADRs, architecture & product docs

## Phase 1 — Core scanner ✅ (demo)
- ✅ Responsive app shell, routing, light/dark, DI
- ✅ Demo mode with deterministic scenarios + seeded dashboard history
- ✅ History persisted across restarts (on-device `KeyValueStore`); demos seed
  only on first launch, and a user-cleared history is restored empty
- ✅ Scam scanner (pasted text across input types)
- ✅ Deterministic analysis engine (keyword rules + static URL analysis)
- ✅ Explainable risk result + evidence inspector (text highlighting)
- ✅ On-device OCR of a screenshot / letter photo (mobile) prefills the scanner
  for review — see Phase 3
- ⬜ Native share-sheet; drag-and-drop on web
- ✅ FastAPI backend (engine mirrored server-side, tested) wired as an alternative provider via `TRUSTLENS_USE_BACKEND`

## Phase 2 — Invoice verification 🟡
- ✅ Supplier directory (seeded) + supplier matching by name / email domain
- ✅ Deterministic field extraction from pasted invoice text
- ✅ Side-by-side "on file vs on this invoice" comparison
- ✅ Changed-bank-detail guard (payment-redirection → critical, manual phone verification advised)
- ✅ Unified activity feed: invoice checks and scans share one dashboard &
  history, seeded with labelled demos (`features/activity/`)
- ✅ User-managed supplier directory (add / edit / delete, persisted) with a
  privacy-first form and masked bank details (`features/invoice/presentation/`)
- ✅ Invoice endpoints mirrored on the backend (`/api/v1/invoices`: verify, fetch,
  list suppliers — same wire contract, tested)
- ✅ Photograph or pick an invoice image → on-device OCR prefills the field for
  the user to review and edit before verifying (mobile; `features/capture/`)
- ⬜ PDF extraction; structured editable extracted fields

## Phase 3 — Extended protection 🟡
- ✅ QR-code decoding from an image — on-device, pure Dart (`image` + `zxing2`),
  so it runs on every platform including web. The decoded payload prefills the
  scanner as a `qr_code` input for the user to review; it is treated as data and
  never opened or followed (`features/capture/`)
- ✅ On-device OCR of an image (screenshots / letters) via Google ML Kit on
  **mobile** — the engine is isolated behind a compile-time conditional import
  (`text_recognizer_factory.dart`) so the web build never pulls in its `dart:io`
  dependency, and the Scanner hides the affordance where no engine exists. The
  recognised text prefills the field as a `screenshot` input, treated as
  untrusted data (`features/capture/`)
- ✅ Live camera QR scanning (`mobile_scanner`; Android, iOS, macOS, web) — a
  full-screen viewfinder returns the first decoded payload to the scanner for
  review. Camera/photo permission strings are declared on iOS and Android
- ✅ Camera capture for OCR — take a photo (or pick one) of a letter / invoice
  via a source chooser, then OCR it
- ⬜ OCR on web / desktop (no on-device engine today; mobile only)
- ⬜ Optional URL reputation provider (backend adapter, SSRF-safe)
- ⬜ Scam recovery assistant (curated, source-attributed UK guidance + RAG)
- ⬜ Trusted Circle (consented family review)

## Phase 4 — Engineering quality 🟡
- ✅ Clean static analysis + lint (Flutter `analyze`/`format`, backend Ruff)
- ✅ Unit + widget tests for engine/core/detection/boot/providers
- ✅ Backend test suite (engine, API, invoice, persistence round-trip, auth 401,
  rate-limit 429, strict request bodies, request-id); idempotency covered
- ✅ CI (GitHub Actions): Flutter analyze/format/test/web-build + backend
  lint/format/test (`.github/workflows/`)
- ⬜ Golden tests, bloc tests, a11y semantics tests, integration tests
- ⬜ Backend tenant isolation + prompt-injection tests (await multi-tenancy)
- ⬜ Coverage reporting, dependency/secret scanning
- ⬜ Widgetbook for the design system

## Phase 5 — Portfolio release 🟡
- ✅ Real screenshots; professional README; architecture docs
- ✅ Builds green on all four targets — web, macOS, Android (APK), iOS (device,
  no-codesign) — with the capture stack (QR, OCR, live camera) in place
- ⬜ 2-minute demo script/video; deployment instructions

## Known limitations (today)
- History persists across restarts on-device (via `shared_preferences`); it can
  be cleared from Settings → Your data, and a cleared history stays cleared. A
  FastAPI backend mirrors the scan and invoice engines when
  `TRUSTLENS_USE_BACKEND=true`.
- Capture: QR from an image works on every platform; **live camera QR** works
  where a camera is available (mobile, macOS, and web over https/localhost);
  **OCR** of letters/invoices works on mobile only (no on-device engine for
  web/desktop). The camera and OCR paths are wired and build on every target but
  have not been exercised on real hardware in this environment. Adding ML Kit
  raises the **iOS floor to 15.5** (its own minimum); Android and web unaffected.
- English/UK-centric rule set; localisation architecture not yet populated.
- Rule set is intentionally conservative and not exhaustive — it is decision
  support, not a detector.
