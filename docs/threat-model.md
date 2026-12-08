# Threat model

A working threat model for TrustLens. Some mitigations are implemented, some are
opt-in backend features marked **(opt-in)**, and some are still **(planned)**.

> Scope note: this documents security engineering intent. It is **not** a claim
> of certification or verified regulatory compliance.

| # | Threat | Mitigation |
|---|---|---|
| 1 | **Prompt injection** via scanned content/OCR/retrieved text | All such content treated as untrusted data, never instructions; deterministic rules do load-bearing work; LLM layer validates structured output and cannot change behaviour/schemas or invoke actions. |
| 2 | **SSRF** from user-supplied URLs | Static URL analysis is **offline by construction** — the app never opens, follows, resolves or fetches a URL. Reputation lookups **(planned)** go through a backend allow-listed adapter, not arbitrary fetches. |
| 3 | **Malicious document uploads** | File type/size restrictions, isolated parsing with resource limits **(planned)**; default transient processing, persist only with consent. |
| 4 | **Broken object-level authorisation (BOLA)** | Server-side authorisation + workspace ownership checks on every resource **(planned)**. |
| 5 | **Cross-tenant data exposure** | Tenant/workspace isolation enforced in queries **(planned)**. |
| 6 | **XSS** | Suspicious URLs rendered as inert, defanged text (`InputSanitizer.defangUrl`); no auto-linking of untrusted content; Flutter renders text, not HTML. |
| 7 | **CSRF** | API-key header auth is not cookie-based, so it is not CSRF-prone; full token-based auth for per-user sessions is **(planned)**. |
| 8 | **Token theft** | Backend data routes support an `X-API-Key` header credential **(opt-in)**; constant-time comparison, no key in logs. Short-lived user tokens with rotation/revocation and secure mobile credential storage are **(planned)**. |
| 9 | **Insecure local storage** | History is kept in ordinary on-device storage (`shared_preferences`); no credentials or secrets are written to it. Secure storage for any future retained credentials is **(planned)**. |
| 10 | **Sensitive data leakage (logs/LLM)** | `InputSanitizer.redactForLogging` masks card/account numbers and email local-parts; backend never logs request/response bodies; no passwords/tokens/full card details logged; redaction before any external processing. |
| 11 | **Resource exhaustion** | Request size limits and strict request bodies are enforced; per-client rate limiting is available **(opt-in)**. Bounded retries and queued long-running analysis are **(planned)**. |

## Data handling & UK GDPR (considerations, not certification)

- Default to **transient** processing; persist evidence only when necessary and
  with clear user consent.
- Explicit consent before any external AI processing.
- Data retention and deletion controls, and account deletion **(planned)**.
- Do not submit full payment details, credentials or personal identifiers to
  external LLM providers unnecessarily.
