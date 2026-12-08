# Contributing to TrustLens AI

Thanks for taking a look. This is a portfolio-grade, open-source codebase; the
bar is clarity over cleverness, small typed changes, and honest claims.

## Principles

- **Decision support only.** Nothing in this project guarantees detection,
  verifies account ownership, moves money, or replaces a bank, a security
  professional or the police. Never label content "safe" — the lowest level is
  *low observed risk*.
- **Untrusted content is data, never instructions.** Scanned text, OCR, QR,
  URLs and uploads are treated as untrusted data. URLs are analysed statically
  and are never opened, followed or fetched.
- **Errors are values.** Return `Result<T, Failure>` (Dart) / typed responses
  (backend); no silent `catch`.
- **Honesty.** Only claim a build or test passed if it was actually run. Label
  planned work as planned.

## Architecture rules (Flutter)

- Layering: presentation → domain ← data. The domain layer is **pure Dart** (no
  Flutter, no design-system imports). The design system has no domain knowledge;
  features map domain enums to `RiskTone` in a presentation mapper.
- No raw colours in features — read semantic colours via `context.trust`;
  spacing/radii via `DsSpacing`/`DsRadii`.
- Models are immutable (Equatable) with explicit `toJson`/`fromJson`.
- State: Bloc/Cubit. Routing: GoRouter. DI: GetIt.
- The detection engine is deterministic and offline; any LLM/threat-intel layer
  must be additive and attributed via `DetectionSource`/`ProviderStatus`.

## Before you open a PR

Everything below must be clean. CI runs the same checks
(`.github/workflows/`).

```bash
# Flutter
flutter pub get
flutter analyze
dart format --output=none --set-exit-if-changed .
(cd apps/trustlens_app && flutter test)
(cd packages/core && flutter test)
(cd packages/detection && flutter test)

# Backend
cd backend && pip install -r requirements-dev.txt
ruff check . && ruff format --check . && pytest
```

New or changed domain/application logic needs tests. Update the docs when
behaviour or a contract changes.

## Commit style

Small, focused commits with a clear subject line (`area: imperative summary`)
and a body explaining the why when it is not obvious.

## Code of conduct

Be respectful and constructive. Assume good faith.
