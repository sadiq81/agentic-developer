---
name: adr
description: Write and check Architecture Decision Records in docs/adr/. Use after an architecture decision is made, and when checking a new decision against earlier ones.
---

# Architecture Decision Records

One file per decision: `docs/adr/NNNN-<short-title>.md`, numbered in order. ADRs are never edited after they're accepted. A new ADR supersedes an old one instead.

```markdown
# NNNN. <Decision title>

- Status: proposed | accepted | superseded by NNNN
- Date: <YYYY-MM-DD>
- Decided by: <developer>

## Context
What forces the decision: requirements, constraints, principles.

## Decision
What we chose, in one or two sentences.

## Alternatives considered
- <Option> - why not

## Consequences
What gets easier, what gets harder, what would trigger a revisit.
```

Before advising on a new decision, read the existing ADRs and flag any conflict.
