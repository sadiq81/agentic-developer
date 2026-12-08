---
name: gdpr
description: GDPR checks for features that touch personal data - data mapping, legal basis, minimisation, privacy by design, DPIA triggers, retention, data subject rights, transfers. Use whenever personal data is collected, stored, shared or logged.
---

# GDPR

Not legal advice. Escalate unclear cases to the data protection contact named in the project's `CLAUDE.md` (Project section).

## For each feature touching personal data

| Check | Article | Question |
| --- | --- | --- |
| Data map | 30 | What data, about whom, where is it stored, who gets it? |
| Legal basis | 6, 9 | Which basis? Is any special-category data involved? |
| Minimisation | 5(1)(c) | Is every field needed? |
| Privacy by design and default | 25 | Is the most private option the default? |
| Retention | 5(1)(e) | How long is it kept? Is deletion automatic? |
| Rights | 15-22 | Can we export, correct and delete one person's data? |
| Security | 32 | Encryption, access control, logging |
| Processors and transfers | 28, 44+ | Data processing agreement in place? Data outside the EU/EEA? |
| DPIA | 35 | High risk (profiling, large scale, sensitive data, monitoring)? Then a DPIA is required. |

## Code rules
- No personal data in logs, analytics, error reports or test data.
- Use pseudonymous ids between systems wherever possible.
- Update `docs/security/data-map.md` in the same PR.
