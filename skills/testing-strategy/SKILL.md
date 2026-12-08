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
