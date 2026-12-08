---
name: incident-response
description: Runbooks during incidents and blameless postmortems after. Use when something is broken in production or when writing runbooks.
---

# Incident response

## During
1. **Stabilise first:** roll back, switch off the feature flag, scale up. Find the cause later.
2. Keep a timeline in the incident channel named in the project's `CLAUDE.md` (Project section).
3. Notify the people listed in the project's `CLAUDE.md` (Project section), at once for production outages. For a security incident or personal data breach: the security contact and the data protection contact. A GDPR breach must be reported within 72 hours.

## Runbooks
`docs/runbooks/<alert-or-system>.md`: symptoms → checks → fixes → escalation.

## After (postmortem, blameless)
```markdown
# <Incident> - <date>
Impact · Timeline · Root cause · What went well · What went badly · Actions (owner, date)
```
Every action becomes a ticket. Repeated causes become rules (see `retrospective`).
