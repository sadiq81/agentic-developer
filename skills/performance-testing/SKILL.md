---
name: performance-testing
description: Measure performance against explicit budgets and catch regressions. Use when a change could affect speed, memory or load.
---

# Performance testing

| Budget | Target |
| --- | --- |
| p95 API latency | 300 ms |
| App cold launch to first screen / web LCP | 1,000 ms / 2,500 ms |
| Memory (iOS, steady state) | 150 MB |
| Throughput | set per project |

- Measure before and after the change, on the same machine and data.
- Use realistic data volumes.
- Tool: XCTest metrics (`measure(metrics:)`) for iOS, k6 for APIs, Lighthouse for web
- If a budget is exceeded, report it as blocking unless the spec accepts it.
