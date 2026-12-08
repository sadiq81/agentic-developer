---
name: observability
description: Logging, metrics, tracing and alerting conventions, including security logging. Use when adding services, endpoints or important flows.
---

# Observability

Stack: as named in the project's `CLAUDE.md` (Project section).

## Logs
- Structured (JSON), with timestamp, level, service, request/trace id and event name.
- No secrets or personal data (see `gdpr`).
- Security events are always logged: logins, failed logins, permission changes, admin actions, data exports. Retention: as set in the project's `CLAUDE.md` (Project section); for Danish state systems at least 12 months, in UTC from one time source (`minimumskrav-29`, requirement 16).

## Metrics
- Per endpoint or flow: rate, errors, duration.
- Business metrics: those listed in the project's `CLAUDE.md` (Project section).

## Traces
- Propagate trace context across service calls.

## Alerts
- Alert on user impact (error rate, latency, availability), not on CPU.
- Every alert links to a runbook (see `incident-response`).
