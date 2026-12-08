# AI & analysis pipeline

Fraud detection is **not** a single LLM prompt. TrustLens uses a hybrid pipeline
in which deterministic, auditable steps do the load-bearing work and any model
reasoning is additive and attributed.

## Pipeline (implemented today, deterministic)

1. **Input validation** — reject empty/too-short content (→ inconclusive).
2. **Deterministic keyword rules** — versioned rule set (`rules-v1`) matched on
   the *original* text, each producing a finding with evidence offsets.
3. **Static URL analysis** — offline inspection only: IP-literal hosts,
   Punycode/non-ASCII homographs, URL shorteners, suspicious TLDs, brand
   look-alikes. **No network, ever.**
4. **Scoring** — transparent 0–100 index + level ([risk-scoring.md](risk-scoring.md)).
5. **Categories, verification steps, limitations** — derived deterministically
   from the findings.

## Planned additive layers

- **Redaction before external processing** — sensitive values masked
  (`InputSanitizer`) before anything leaves the device/backend.
- **Structured entity extraction** — amounts, accounts, senders.
- **Optional threat-intelligence / URL reputation** — via a backend adapter,
  results clearly distinguished from static heuristics (`ProviderStatus`).
- **LLM contextual reasoning** — provider-independent, with structured-output
  validation, prompt versioning, timeouts, bounded retries and cost limits. The
  LLM **never** sets the numeric score, initiates actions, or decides
  definitively that something is fraud.
- **RAG** — only for retrieving *reviewed* official guidance (e.g. GOV.UK,
  NCSC), with source attribution and review dates; trusted guidance is kept
  separate from user-submitted content.

## Prompt-injection posture

All scanned content, OCR output and retrieved text are treated as **untrusted
data, never instructions.** Injected text cannot change system behaviour, access
secrets, invoke actions or override output schemas. This boundary is a first-class
test target (see [testing](testing-strategy.md), planned) and
[threat-model.md](threat-model.md).

## Provenance

Every finding carries a `DetectionSource`; every result lists `provider_status`.
A reader can always tell a deterministic observation from a model inference or an
external look-up.
