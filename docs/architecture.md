# Architecture

## Overview

TrustLens is a Dart **pub workspace** (one shared lockfile) with Melos for
repo-wide scripts. The Flutter app is organised **feature-first** with Clean
Architecture layering inside each feature.

```
apps/trustlens_app/
  lib/
    app/                 app shell, router, DI, theme
      di/service_locator.dart
      router/app_router.dart
      shell/app_shell.dart        # responsive nav (bottom bar / sidebar)
      theme/theme_cubit.dart
    features/
      analysis/          # the analysis domain, engine, data, result UI
        domain/          #   models (pure), engine (rules), repository interface
        data/            #   local + remote providers, repository, history store
        presentation/    #   cubits, result page, evidence inspector, mappers
      scanner/           # scan input + ScannerCubit
      dashboard/         # dashboard + widgets (stat tile, distribution, recent)
      history/           # scan history (persisted via KeyValueStore)
      settings/          # theme + disclaimers
      demo/              # deterministic demo scenarios + seed
packages/
  core/                  # Result<T,F>, Failure hierarchy, InputSanitizer
  design_system/         # tokens, TrustColors ThemeExtension, components
```

## Layering & dependency rules

```mermaid
flowchart LR
  PRES[presentation] --> DOM[domain]
  DATA[data] --> DOM
  PRES --> DATA
  PRES --> DS[design_system]
  PRES --> CORE[core]
  DOM --> CORE
  DATA --> CORE
```

- **Domain** is pure Dart: immutable models (Equatable), the deterministic rules
  engine, and repository *interfaces*. It imports `core` and `equatable` only —
  no Flutter, no `design_system`.
- **Data** implements domain interfaces (e.g. `InMemoryAnalysisRepository`,
  `LocalAnalysisProvider`).
- **Presentation** holds Cubits and widgets. It maps domain enums to the design
  system's visual `RiskTone` via `risk_view.dart` — so neither the domain nor
  the design system knows about the other.
- **design_system** has no domain knowledge; it exposes tokens, a `TrustColors`
  theme extension, and reusable components.
- **core** is shared by all: `Result<T, Failure>`, the `Failure` hierarchy, and
  `InputSanitizer` (URL defanging, redaction, normalisation).

## Cross-cutting decisions

- **State management:** `flutter_bloc` (Cubits). **Routing:** `go_router`
  (`StatefulShellRoute.indexedStack` for the four primary sections; the analysis
  result is a full-screen route above the shell). **DI:** `get_it`.
- **Errors as values:** repositories return `Result<T, Failure>`; the UI must
  handle both branches. No silent `catch`.
- **Responsiveness:** layout adapts to *width* (`Breakpoints`), not device type —
  bottom navigation on compact viewports, a persistent sidebar on wide ones.
- **Immutability + typed contracts:** every model has explicit `toJson`/`fromJson`
  mirroring the JSON contract in [api-contracts.md](api-contracts.md).

## Why these choices

See the [ADRs](decisions/). In brief: hand-written immutable models (no codegen
coupling), a pragmatic package split (real `core`/`design_system` packages,
features inside the app until they stabilise), and a deterministic engine that is
mirrored on the backend rather than a single LLM prompt.
