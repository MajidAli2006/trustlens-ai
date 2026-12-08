# 2-minute demo script

For a LinkedIn video or a technical interview. Timings are a guide.

**0:00 — Hook (15s).**
"This is TrustLens AI — a second opinion before you trust, click, share or pay.
It explains *why* a message is risky and how to verify it yourself. It's
decision support: it never claims something is safe or moves your money."

**0:15 — Dashboard (15s).**
Open the app (web). "No login, no API keys — it runs a real analysis engine
on-device. Here's a calm overview: recent scans, a risk distribution, what needs
attention." Note the DEMO-tagged seeded scans.

**0:30 — Scan a real-world scam (30s).**
Go to **Scan → Try an example → Suspicious bank message → Analyse**.
"A classic bank-impersonation text: urgency, an account threat, a look-alike
link."

**1:00 — Explainable result (25s).**
"High risk, index 58 out of 100 — and crucially this index is a *transparent
rules score*, not a black-box probability. Each finding cites the evidence, a
plain explanation, and its detection source. It also lists how to verify
independently, and it's honest about its limitations."

**1:25 — Evidence inspector (20s).**
Tap **Inspect evidence**. "The flagship: it highlights the exact suspicious
regions in the original message — the urgency phrasing, the account threat, the
look-alike domain. Select any finding to focus on its evidence."

**1:45 — Engineering close (15s).**
"Under the hood: Flutter across web and mobile, a feature-first Clean
Architecture monorepo, a deterministic rules engine mirrored to a FastAPI
backend, and a strong prompt-injection and SSRF posture — all documented with
ADRs. Thanks for watching."
