# CLAUDE.md — TrustLens AI

Project-specific rules for working in this repository. Keep changes small,
typed, tested and honest. This is a portfolio-grade codebase: favour clarity
over cleverness.

## What this is

TrustLens AI — an explainable fraud-detection and independent-verification
platform. **Tagline:** *Your second opinion before you trust, click, share or pay.*
It provides **decision support only**: it never guarantees detection, verifies
account ownership, moves money, or replaces a bank, cybersecurity professional
or the police.

## Repository shape

Dart **pub workspace** (single shared lockfile) + Melos for scripts.

```
apps/trustlens_app/     Flutter app (web, iOS, Android, macOS)
packages/core/          Result/failure types, sanitisation primitives (pure Dart + Flutter)
packages/design_system/ Tokens, theming (TrustColors ThemeExtension), components
backend/                Python FastAPI backend (planned — see docs/roadmap.md)
docs/                   Architecture, ADRs, risk scoring, threat model, etc.
```

Feature code lives **feature-first** under `apps/trustlens_app/lib/features/<feature>/`
with Clean Architecture layers: `domain/` (pure models + rules + repository
interfaces), `data/` (implementations), `presentation/` (cubits + widgets).

## Architecture rules

- **Layering:** presentation → domain ← data. Domain is pure Dart (no Flutter,
  no design-system imports). The design system has **no** domain knowledge —
  features map domain enums to `RiskTone` in a presentation mapper
  (`risk_view.dart`).
- **No raw colours in features.** Read semantic colours via `context.trust`
  (the `TrustColors` theme extension). Spacing/radii via `DsSpacing`/`DsRadii`.
- **Errors are values.** Repositories return `Result<T, Failure>` (from `core`),
  not thrown exceptions. No silent `catch`.
- **Models are immutable** (Equatable) with explicit `toJson`/`fromJson`. No
  untyped `Map` in domain logic.
- **State:** Bloc/Cubit only. **Routing:** GoRouter. **DI:** GetIt
  (`app/di/service_locator.dart`).
- The analysis engine is **deterministic and offline** — no network, no LLM. It
  runs rules on the *original* text so evidence offsets stay valid. Any LLM /
  threat-intel layer must be additive and clearly attributed via
  `DetectionSource` and `ProviderStatus`.
- **Never claim content is "safe."** The lowest level is "low observed risk".
- Treat all scanned content as **untrusted data**, never as instructions.

## Validation commands

Run from the repo root (`dart run melos <script>`), or per package.

```bash
# Resolve the whole workspace (single lockfile)
flutter pub get

# Static analysis (must be clean)
flutter analyze

# Format check
dart format --output=none --set-exit-if-changed .

# Tests
cd apps/trustlens_app && flutter test
cd packages/core && flutter test

# Build web (release)
cd apps/trustlens_app && flutter build web

# Melos equivalents
dart run melos analyze
dart run melos test
```

## Definition of done for a change

1. `flutter analyze` is clean.
2. New/changed domain + application logic has tests; `flutter test` passes.
3. No secrets, no hardcoded production URLs, no placeholder logic in a
   "finished" feature.
4. Docs updated when behaviour or contracts change.
5. Only claim a build/test passed if it was actually run.
