---
name: e2e-testing
description: End-to-end tests for the key user flows through the real UI or API. Use when adding or changing a critical flow.
---

# End-to-end testing

- Cover only the key flows: the key flows listed in the project's `CLAUDE.md` (Project section).
- Tool: as named in the project's `CLAUDE.md` (Project section)
- Run against a fresh environment for each worktree (see `worktree-workflow`).
- Select elements by role, label or a stable test id, never by CSS path or position.
- Wait for conditions, never sleep.
- Seed data per test and clean it up afterwards.
- Command: the E2E command in the project's `CLAUDE.md` (Project section)
