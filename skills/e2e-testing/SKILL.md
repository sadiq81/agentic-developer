---
name: e2e-testing
description: End-to-end tests for the key user flows through the real UI or API. Use when adding or changing a critical flow.
---

# End-to-end testing

- Cover only the key flows: <placeholder: e.g. sign up, log in, main action, payment>.
- Tool: <placeholder: Playwright / XCUITest / Cypress / ...>
- Run against a fresh environment for each worktree (see `worktree-workflow`).
- Select elements by role, label or a stable test id, never by CSS path or position.
- Wait for conditions, never sleep.
- Seed data per test and clean it up afterwards.
- Command: `<placeholder>`
