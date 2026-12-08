---
name: owasp-asvs
description: General application security checks based on OWASP Top 10 and ASVS. Use when reviewing code that handles input, auth, sessions, data access or external calls.
---

# OWASP / ASVS

Target level: <placeholder: ASVS L1 / L2 / L3>. Source: <placeholder: pinned ASVS version in docs/security/>.

| Area | Check |
| --- | --- |
| Access control | Authorisation on every request and object. Deny by default. |
| Injection | Parameterised queries, output encoding, no shell commands built from strings |
| Authentication | <placeholder: identity provider / MitID / OIDC>, MFA, rate limiting |
| Sessions | Secure, HttpOnly and SameSite cookies, timeout, rotation on login |
| Crypto | See `crypto-resilience` |
| Input validation | Allow-lists, size limits, server-side checks |
| Errors and logging | No secrets or personal data in logs. Security events logged. |
| Dependencies | See `sbom-supply-chain` |
| SSRF / redirects | Allow-list outgoing URLs and redirect targets |
| Configuration | Secure defaults, no debug in production, security headers |
