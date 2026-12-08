# ADR 0002 — Monorepo layout and package split

**Status:** Accepted · 2026-12-08

## Context
The brief calls for a modular monorepo (Melos) with many packages
(`core_*`, `design_system`, per-feature packages). Creating ~15 Flutter packages
up front means lots of near-empty packages, slow resolution and high ceremony
before any feature exists.

## Decision
- Use a **Dart pub workspace** (single shared lockfile) with **Melos** for
  scripts. This is the current, idiomatic approach for Dart 3.6+.
- Start with **two real shared packages**: `core` and `design_system`.
- Keep **features inside the app** (`lib/features/<feature>/`) using
  feature-first Clean Architecture layering, with the intent to extract a feature
  into its own package once its boundary stabilises.
- Collapse the `core_*` family into one `core` package for now.

## Consequences
- Fast to build on; boundaries are still explicit (domain/data/presentation, and
  the `core`/`design_system` package seams).
- The "extract to package" step is deferred — a documented trade-off, not an
  omission. The dependency rules in `CLAUDE.md` keep features extractable.
