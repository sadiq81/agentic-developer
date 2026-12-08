---
name: retrospective
description: Short retrospective after an experiment or larger task that turns repeated problems into rules in CLAUDE.md or a skill. Use at the end of each experiment.
---

# Retrospective

1. **Measure:** time to merge, tokens or cost, human interventions, merge conflicts, bugs found afterwards.
2. **List** what went wrong, and what went better than expected.
3. **Decide what to change.** For anything that happened twice, add a rule to CLAUDE.md, a skill or an agent. If it happened once, just note it.
4. **Remove** rules that never fired or that got in the way.

Append the result to `docs/retros/<date>-<name>.md`:

```markdown
# <Experiment / task> - <date>
**Metrics:** ...
**Went wrong:** ...
**Went well:** ...
**Changes made:** file - rule added / removed
```
