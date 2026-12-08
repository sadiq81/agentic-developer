---
name: performance-testing
description: Measure performance against explicit budgets and catch regressions. Use when a change could affect speed, memory or load.
---

# Performance testing

| Budget | Target |
| --- | --- |
| <placeholder: p95 API latency> | <ms> |
| <placeholder: app launch / page load> | <ms> |
| <placeholder: memory> | <MB> |
| <placeholder: throughput> | <req/s> |

- Measure before and after the change, on the same machine and data.
- Use realistic data volumes.
- Tool: <placeholder: k6 / XCTest metrics / Lighthouse / ...>
- If a budget is exceeded, report it as blocking unless the spec accepts it.
