---
name: code-review
description: Checklist and output format for reviewing a diff against its spec - correctness, simplicity, conventions, tests, security basics. Use when reviewing any change.
---

# Code review

## Order of questions

1. **Does it meet the spec?** Go through every acceptance criterion. Note anything out of scope that was done anyway.
2. **Is it correct?** Look at edge cases, error paths, concurrency, off-by-one errors, null or empty values, resource leaks.
3. **Is there a simpler way?** Unneeded abstraction, configuration or dependencies, duplicated logic, code that could be deleted.
4. **Does it follow the conventions?** See `project-conventions`, and the stack skill if there is one. Does it match the surrounding code?
5. **Is it tested?** Every acceptance criterion has a test, and each test would fail if the code were wrong. The implementer usually writes its own tests, so look for tests that only exercise the code or mirror its mistakes. Use the implementer's evidence report for what ran; don't rebuild.
6. **Security basics:** input validation, injection, secrets in code, authorisation checks, personal data in logs. Flag anything deeper for the security agent.
7. **Can it be maintained?** Clear names, and comments that explain why.
8. **How could it fail?** Read the change again as someone trying to break it:
   - Which assumption, if wrong, breaks it? (input shape, ordering, time zone, a value never being empty)
   - What does malformed, oversized or hostile input do?
   - What happens when two of these run at once, or a request is retried?
   - What happens when a dependency (database, network, another service, disk) is slow or down?
   - Could the tests pass while the developer's actual request isn't met?

   A plausible failure you can't rule out from the code is a finding, even if no test shows it.

## Severity

- **Blocking:** wrong behaviour, data loss, a security hole, a broken build or tests, or a missed acceptance criterion.
- **Should fix:** a simpler approach exists, a convention is broken, an important test is missing.
- **Nit:** style or naming. At most three, and only if they matter.

## Output

```markdown
**Verdict:** approve | approve with fixes | changes needed

**Read:** every changed file you read in full
**Not read:** changed files you skipped or only skimmed, and why

**Blocking**
- `path/file.ext:42` - what's wrong. Suggested fix.

**Should fix**
- ...

**Nits**
- ...
```

Leave out any empty finding section; **Read** and **Not read** are always there. If there's nothing blocking or to fix, the review is the verdict, the two coverage lines and one line on what's good.

## Don't

- Invent findings to look thorough
- Rewrite the change in your own style
- Comment on code the diff didn't touch, unless the change breaks it
