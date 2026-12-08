---
name: spec-format
description: The template for task specs ("issue as spec") that the lead or planner writes and the implementer, tester and reviewer work from. Use when writing or reading a spec.
---

# Spec format

A spec is the only thing handed between agents. Someone who never saw the conversation must be able to do the task from it alone.

## Five things a spec keeps apart

| Layer | Answers | Written by |
| --- | --- | --- |
| User intent | What the developer actually asked for, in their words | Lead, quoting the request |
| Requirements | What problem we're solving, for whom | Lead or `product` |
| Technical specification | How it fits the system: constraints, APIs, data | Lead or `planner` |
| Acceptance criteria | Observable behaviour that proves it's done | Lead or `product` |
| Test evidence | Proof that each criterion holds | `tester`, in its report |

Keeping the user's own words next to the requirements lets the `product` agent catch a misunderstanding before it's copied into the code and the tests.

## Template for a task

Use this for low and standard risk. Keep it under one page.

```markdown
# <Task name>

Risk level: low | standard | high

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

## Template for a significant feature

Use this for high risk, and for any user-facing feature that spans several tasks. Each task then gets its own short spec that links back to it. Leave out a section only when it truly doesn't apply, and say so ("Migration: none, no stored data changes").

```markdown
# <Feature name>

Risk level: standard | high

## User intent
The developer's request, quoted.

## Requirements
What problem are we solving, and for whom?

## Out of scope
What must not be implemented?

## User scenarios
What should users be able to do? One short scenario per user goal.

## Acceptance criteria
- [ ] Observable, testable behaviours, each tied to a scenario.

## Technical constraints
Architecture, APIs, data models and dependencies. Link ADRs.

## Failure scenarios
What happens when things go wrong: network down, bad input, partial failure, timeouts, a dependency missing.

## Security considerations
Authentication, authorisation, data exposure, personal data (`gdpr`), threats (`threat-modelling`).

## Migration and compatibility
Existing data, older app versions and API clients, rollback.

## Verification
How each criterion will be demonstrated: which test level, which tool, or which manual check with what evidence.

## Tasks
- [ ] specs/<task-1>.md
- [ ] ...

## Open questions
Questions that must be answered before starting, or "none".
```

## Rules

- **Criteria are observable.** "Returns 404 for an unknown id", not "handles errors well". The tester turns each criterion into a test.
- **Out of scope is required.** It stops agents from doing extra work.
- **List hotspot files.** The lead uses them to decide what can run in parallel.
- **Open questions block the task.** Don't start while one is open.
- **The spec can be wrong.** Implementer, tester and reviewer all report a criterion that looks wrong or missing, instead of silently following it.
- Save specs as `specs/<task-name>.md` (features as `specs/<feature-name>/README.md`), and link the spec in the PR.
