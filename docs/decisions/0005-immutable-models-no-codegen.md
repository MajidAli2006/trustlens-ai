# ADR 0005 — Hand-written immutable models (no codegen)

**Status:** Accepted · 2026-12-08

## Context
Immutable, typed models with value equality and JSON (de)serialisation are
required. `freezed` + `json_serializable` are the usual choice but add a
build_runner codegen step and version coupling that can break builds.

## Decision
Use **hand-written immutable models** with `Equatable` for value equality and
explicit `toJson`/`fromJson`. No codegen in the model layer.

## Consequences
- Reliable, fast builds; models are transparent and easy to read in review.
- Slightly more boilerplate per model. Migration to `freezed` remains possible
  later if the boilerplate cost outweighs the simplicity — the public shape of
  the models would not change.
