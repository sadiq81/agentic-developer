---
name: spec-format
description: The template for task specs ("issue as spec") that the lead or planner writes and the implementer, tester and reviewer work from. Use when writing or reading a spec.
---

# Spec format

A spec is the only thing handed between agents. Someone who never saw the conversation must be able to do the task from it alone. Keep it under one page.

## Template

```markdown
# <Task name>

## Goal
One or two sentences: what changes for the user or the system, and why.

## Acceptance criteria
- [ ] Given <situation>, when <action>, then <observable result>
- [ ] ...

## Scope
- Files likely touched: <paths>
- Hotspot files (shared with other tasks): <paths or "none">
- Out of scope: <what NOT to do>

## Notes
Constraints, decisions already made (link ADRs), edge cases, risks.

## Open questions
Questions that must be answered before starting, or "none".
```

## Rules

- **Criteria are observable.** "Returns 404 for an unknown id", not "handles errors well". The tester turns each criterion into a test.
- **Out of scope is required.** It stops agents from doing extra work.
- **List hotspot files.** The lead uses them to decide what can run in parallel.
- **Open questions block the task.** Don't start while one is open.
- Save specs as `specs/<task-name>.md`, and link the spec in the PR.
