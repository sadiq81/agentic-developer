---
name: testing-strategy
description: What to test, at which level, and how to name and structure tests, written against the spec rather than the implementation. Use when writing or judging tests.
---

# Testing strategy

## Test the spec, not the code

Every acceptance criterion gets at least one test that would fail if the criterion weren't met. Write it from the criterion's wording. A test that only repeats what the code does proves nothing.

## Levels (most tests at the bottom)

| Level | Tests | Speed | Share |
| --- | --- | --- | --- |
| Unit | One function or type, no I/O | Milliseconds | Most |
| Integration | Several parts together, with a real database or file system where cheap | Seconds | Some |
| End-to-end | The running system through its UI or API | Slow | A few, for the key flows only |

Choose the lowest level that can prove the criterion.

## What to cover beyond the happy path

- Empty, missing and maximum input
- Invalid input and the error the user sees
- Boundaries (0, 1, limit, limit + 1)
- Permissions: allowed, and denied
- Data written by an older version still loads (when persistence changes)

## Style

- Name tests as a behaviour: `returns_404_for_unknown_id`, `test_empty_cart_shows_message`.
- Arrange, act, assert, with one behaviour per test.
- Tests are independent: no shared mutable state and no dependence on order.
- No sleeps. Wait for a condition or use a fake clock.
- No real network calls to third parties. Use a fake or a recorded response.
- Test data is made up. Never use real names, emails or customer data.

## Flaky tests

A test that fails sometimes is a bug. Report it, and never retry until it's green.

## Are the tests any good? (mutation testing)

Tests that cover every criterion can still miss the failure that matters. For high-risk logic (authorisation, money, validation, calculations, state machines), check the tests by breaking the code on purpose:

- flip a comparison (`<` to `<=`), negate a condition
- remove an authorisation or validation check
- change a constant or a calculation
- return early, or return an empty result

Each change, made one at a time in the worktree, must make at least one test fail. A change that survives is a missing test: add it, then undo the change. Use a mutation tool where the stack has one (Stryker for JavaScript and TypeScript, `muter` for Swift); otherwise make five to ten changes by hand. Don't run it on every commit, only on the critical logic of high-risk tasks.

## Coverage

Coverage on the changed code is a diagnostic: it shows code no test touched. It isn't a target, and a test written only to raise the number is noise. Report it, and explain uncovered changed lines.

## Evidence report

The implementer (or the tester, at high risk) reports this, with real output, never a summary of it:

| Item | Evidence |
| --- | --- |
| Acceptance criteria | Pass or fail per criterion, with the test that shows it |
| Unit tests | Command, exit code, counts |
| Integration tests | Command, exit code, counts (or "none at this level") |
| End-to-end tests | Run or not, and why |
| Coverage | Changed lines covered, and why the rest aren't |
| Regression | The whole existing suite: command, exit code, counts |
| Mutation testing | High risk only: changes made, and which survived |
| Not verified | Every behaviour that wasn't tested, and why |
| Environment | OS, toolchain and runtime versions (`swift --version`, `node --version`, Xcode and simulator), a hash of the lockfile (`shasum Package.resolved`), the database version, and any feature flags or settings that changed the run |

The environment row is what lets someone rerun the tests and get the same result. Copy the commands' output; don't type versions from memory.
