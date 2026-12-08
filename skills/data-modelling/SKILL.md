---
name: data-modelling
description: Conventions for designing data models and schemas - naming, keys, constraints, indexes, personal data. Use when adding entities or changing a schema.
---

# Data modelling

- Database: PostgreSQL. Naming: `snake_case`, plural table names, `<table>_id` for foreign keys, `created_at` / `updated_at` on every table.
- Every table has a primary key: UUID (v7 where the database and ORM generate it, else v4).
- Integrity lives in the database: NOT NULL, foreign keys, unique constraints, check constraints.
- Timestamps in UTC: `created_at`, `updated_at`.
- Index what you filter and join on, and check with the query plan.
- Mark columns that hold personal data, and keep `docs/security/data-map.md` in sync (see `gdpr`).
- Normalise first. Denormalise only for a measured need.
- Write any schema decision that's hard to reverse as an ADR.
