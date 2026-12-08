---
name: refactoring
description: Change structure without changing behaviour, in small safe steps backed by tests. Use when restructuring code.
---

# Refactoring

- Tests come first. If the code isn't covered, add characterisation tests before changing it.
- Work in small steps, with each step building and passing tests. Commit after each one.
- Keep structure changes and behaviour changes in separate commits, ideally separate PRs.
- Use named refactorings: extract, inline, rename, move, replace conditional with a type, and so on.
- Stop when the code is clear enough for the task at hand. Don't gold-plate it.
