# ADR 0004 — Demo-mode-first delivery

**Status:** Accepted · 2026-12-08

## Context
The app must be usable immediately by recruiters and clients with no account,
API keys or network, and must stay runnable throughout development. A
backend-first path would leave nothing demonstrable for a long time.

## Decision
Build a **standalone, fully interactive demo** in Flutter first, backed by the
on-device deterministic engine (`LocalAnalysisProvider`) and deterministic
fixtures (`DemoScenarios`). Seed the dashboard with clearly-labelled synthetic
history. Keep demo data isolated and labelled; never silently substitute demo
responses for failed production requests. The FastAPI backend is introduced
afterwards as an alternative `AnalysisProvider`.

## Consequences
- Immediate, zero-setup demo; the app is always launchable.
- The `AnalysisProvider`/`AnalysisRepository` seams make swapping in the backend
  a localised change (now wired: `RemoteAnalysisProvider`, selected by
  `TRUSTLENS_USE_BACKEND`).
- History now persists across restarts through a `KeyValueStore`
  (`shared_preferences`); first launch seeds clearly-labelled synthetic history,
  and a history the user clears stays cleared.
