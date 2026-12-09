---
name: retrospective
description: Short retrospective after an experiment or larger task that turns repeated problems into rules in CLAUDE.md or a skill, backed by per-task metrics and benchmark runs that show whether the agents and rules actually help. Use at the end of each experiment, when merging a task, and before changing the workflow.
---

# Retrospective

The kit describes how agents should work. The metrics show how well they do, so changes to agents and rules are decided on evidence, not on taste.

## 1. Log every task

When a task merges, the lead adds one row to `docs/agent-metrics.csv`:

```csv
date,task,risk,agents,iterations,blocking_review_findings,tester_failures,human_interventions,tokens,minutes,escaped_defects
2026-12-08,Task-15-Project-configuration,standard,implementer|tester|reviewer,2,1,0,1,184000,38,0
```

| Column | Meaning |
| --- | --- |
| `iterations` | Rounds the implementer needed: 1 if the first version passed every gate |
| `blocking_review_findings` | Blocking findings from the reviewer and the security agent |
| `tester_failures` | Acceptance criteria the tester found unmet |
| `human_interventions` | Times the developer had to step in beyond approving a plan or reviewing a story PR |
| `tokens` | Sum of the token counts Claude Code reports when each agent run finishes |
| `minutes` | From spec to merge |
| `escaped_defects` | Bugs found after merge that this task caused. Starts at 0; update the row when one is traced back |

## 2. Retrospective

After an experiment, a story, or every ten tasks:

1. **Read the numbers.** From the rows since the last retrospective:
   - reviewer rejection rate (tasks with at least one blocking finding)
   - escaped defects per task, by risk level, and which gate should have caught each
   - share of tasks with no human intervention
   - tokens and minutes per task, by risk level
   - for high-risk tasks, how many mutations survived the tests
2. **List** what went wrong, and what went better than expected.
3. **Decide what to change.** For anything that happened twice, add a rule to `CLAUDE.md`, a skill or an agent. If it happened once, just note it. An agent that rarely finds anything at a risk level is a candidate to drop at that level.
4. **Remove** rules that never fired or that got in the way.

Append the result to `docs/retros/<date>-<name>.md`:

```markdown
# <Experiment / task> - <date>
**Metrics:** rejection rate, escaped defects, no-intervention share, tokens and minutes per task
**Went wrong:** ...
**Went well:** ...
**Changes made:** file - rule added / removed
```

## 3. Benchmark before changing the workflow

Before adopting a new kit version or a workflow change (a new agent, a different risk table, another concurrency limit), measure it on the same tasks:

1. Keep three to five benchmark tasks in `docs/benchmarks/`: real, finished tasks from this project (at least one low, one standard and one high risk), each with its spec and a note on what a correct result looked like.
2. Run each on a scratch branch from the commit before the original work, once with the current setup and once with the change.
3. Compare the metrics above, plus whether the result met the original acceptance criteria and whether the gates caught the defects the original work had.
4. Once in a while, run one standard benchmark task with the lead alone, no subagents, to check the multi-agent setup still earns its cost.

Record the comparison in `docs/benchmarks/<date>-<change>.md`, and keep the change only if it does better on quality without a cost the developer finds unreasonable.
