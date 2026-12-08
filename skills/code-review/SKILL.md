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
5. **Is it tested?** Do the tests prove the criteria, or only exercise the code?
6. **Security basics:** input validation, injection, secrets in code, authorisation checks, personal data in logs. Flag anything deeper for the security agent.
7. **Can it be maintained?** Clear names, and comments that explain why.

## Severity

- **Blocking:** wrong behaviour, data loss, a security hole, a broken build or tests, or a missed acceptance criterion.
- **Should fix:** a simpler approach exists, a convention is broken, an important test is missing.
- **Nit:** style or naming. At most three, and only if they matter.

## Output

```markdown
**Verdict:** approve | approve with fixes | changes needed

**Blocking**
- `path/file.ext:42` - what's wrong. Suggested fix.

**Should fix**
- ...

**Nits**
- ...
```

Leave out any empty section. If there are no blocking or should-fix findings, the whole review is the verdict plus one line on what's good.

## Don't

- Invent findings to look thorough
- Rewrite the change in your own style
- Comment on code the diff didn't touch, unless the change breaks it
