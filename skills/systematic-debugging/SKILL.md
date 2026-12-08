---
name: systematic-debugging
description: Reproduce, hypothesise, test, narrow, fix with a regression test. Use for any bug that isn't obvious.
---

# Systematic debugging

1. **Reproduce.** Find exact steps or a failing test. If you can't reproduce it, gather logs instead of guessing.
2. **Rule out cheap causes:** wrong branch, stale build or cache, old simulator or environment, config.
3. **Form two or three hypotheses** that would explain all the symptoms.
4. **Test each one cheaply:** a log line, a breakpoint, `git bisect`, a minimal test case.
5. **Narrow down** until one cause explains everything.
6. **Fix the root cause**, not the symptom, and add a regression test.

Ask for the real error: the first `error:` line, the stack trace, or the crash line.
