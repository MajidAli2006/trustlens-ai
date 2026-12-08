# Privacy model

> Considerations and intent, not a claim of certification or verified regulatory
> compliance.

## Principles

- **Data minimisation.** Analysis happens entirely on-device by default —
  nothing leaves the device. History is persisted **locally** (via
  `shared_preferences`; `localStorage` on web) so it survives a restart; it is
  not sent anywhere. This is ordinary local app data, not secure storage, so
  credentials or secrets are never written to it.
- **Consent before external processing.** Any external AI/threat-intel lookup
  will require explicit user consent, with sensitive values redacted first
  (`InputSanitizer.redactForLogging`).
- **No unnecessary PII to third parties.** Full payment details, credentials and
  government identifiers are never sent to external LLM providers.
- **User control.** Data retention/deletion controls and account deletion are
  planned backend features.
- **Labelled synthetic data.** Demonstration data is clearly marked (DEMO) and
  never mixed with real processing results.

## UK GDPR considerations (planned backend)

- Lawful basis and purpose limitation documented per processing activity.
- Right to access/erasure supported via account + data deletion.
- Audit logging of important business actions, with redaction (no passwords,
  tokens, full bank details or raw sensitive message content in logs).
- Private object storage for any persisted evidence, with controlled access and
  retention windows.
