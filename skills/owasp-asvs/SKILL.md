---
name: owasp-asvs
description: General application security checks based on OWASP Top 10 and ASVS. Use when reviewing code that handles input, auth, sessions, data access or external calls.
---

# OWASP / ASVS

Target level: Level 2, unless the project's `CLAUDE.md` sets another. Source: ASVS 5.0.0 (May 2025), saved in `docs/security/`; cite requirements as `v5.0.0-<chapter>.<section>.<requirement>`.

| Area | Check |
| --- | --- |
| Access control | Authorisation on every request and object. Deny by default. |
| Injection | Parameterised queries, output encoding, no shell commands built from strings |
| Authentication | OpenID Connect via the project's identity provider (MitID through a broker for citizens), MFA, rate limiting |
| Sessions | Secure, HttpOnly and SameSite cookies, timeout, rotation on login |
| Crypto | See `crypto-resilience` |
| Input validation | Allow-lists, size limits, server-side checks |
| Errors and logging | No secrets or personal data in logs. Security events logged. |
| Dependencies | See `sbom-supply-chain` |
| SSRF / redirects | Allow-list outgoing URLs and redirect targets |
| Configuration | Secure defaults, no debug in production, security headers |
