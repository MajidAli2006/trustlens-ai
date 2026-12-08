# ADR 0003 — Deterministic analysis engine, LLM additive

**Status:** Accepted · 2026-12-08

## Context
Fraud analysis must be explainable, testable and safe against prompt injection.
A single LLM prompt is none of those: non-deterministic, hard to ground, and
manipulable by the very content being analysed.

## Decision
Implement the load-bearing analysis as a **deterministic rules engine**
(keyword rules + static URL analysis + a transparent scorer). Matching runs on
the *original* text so each finding carries exact evidence offsets. Any LLM or
threat-intelligence layer is **additive** and always attributed via
`DetectionSource`/`ProviderStatus`; the LLM never sets the numeric score,
invokes actions, or decides definitively that something is fraud.

The engine is authored in Dart for the demo/offline provider and is intended to
be **mirrored on the Python backend** sharing the same JSON contract.

## Consequences
- Deterministic, unit-testable, explainable results; strong prompt-injection
  posture.
- The rule set is conservative and not exhaustive — decision support, not a
  detector. Rules are versioned (`rules-v1`) so results stay interpretable as
  they evolve.
