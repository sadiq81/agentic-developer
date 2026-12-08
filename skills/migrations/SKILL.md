---
name: migrations
description: Safe, backward-compatible database and persisted-data migrations using expand/contract, with rollback. Use for any schema or stored-format change.
---

# Migrations

Tool: the stack's own migrations (Fluent for Vapor, Prisma for Node); for data stored on a device, versioned `Codable` with `decodeIfPresent` and defaults.

## Expand / contract
1. **Expand:** add new columns or tables. Old code still works.
2. **Migrate:** backfill data in batches, and make the code read and write both versions.
3. **Contract:** remove the old structure in a later release, once nothing uses it.

## Rules
- One migration per change, never edited after it's merged.
- Each migration has a rollback, or a written reason it can't.
- No long locks on large tables. Use batches and online DDL.
- For app-local data (JSON, UserDefaults and so on): add a test that decodes the old format.
- Test on a copy of production-sized data before running in production.
