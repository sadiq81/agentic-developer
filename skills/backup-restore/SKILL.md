---
name: backup-restore
description: Backup schedule, retention and regular restore tests. Use when setting up data stores and before risky data changes.
---

# Backup and restore

| Data store | Method | Frequency | Retention | RPO | RTO | Last restore test |
| --- | --- | --- | --- | --- | --- | --- |
| (one row per data store, kept in the project's `docs/runbooks/restore.md`) | | | | | | |

- A backup that has never been restored doesn't count. Test a restore every quarter.
- Keep backups encrypted, in a separate account or region, and immutable where possible (ransomware).
- Take a fresh backup before every risky migration.
- Restore steps live in `docs/runbooks/restore.md`.
