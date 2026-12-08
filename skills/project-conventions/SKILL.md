---
name: project-conventions
description: Shared engineering conventions for every agent in this repo - principles, commits, branches, folder layout. Load before writing, testing or reviewing code.
---

# Project conventions

## Principles

- **Convention over configuration.** Use the platform's and framework's defaults. Replace a default only when the design really needs it, and write down why.
- **Simple before complex.** The simplest thing that meets the spec. No abstraction until there are three real uses. No library for what a few lines do.
- **Follow what's there.** Match the patterns, naming and structure already in the code, even if you'd do it differently. Propose changes to the lead; don't make them in passing.
- **No speculative work.** Nothing "for later", no unused parameters, no config for options nobody asked for.

## Code

- Names say what something is or does. No abbreviations beyond the common ones (id, url, db).
- Comments explain *why*, never *what*. If the code needs a *what* comment, make the code clearer.
- One type or component per file.
- Errors are handled where they can be handled, and reported clearly otherwise. Never swallow an error silently.
- No secrets, keys or personal data in code, tests, fixtures or commits.

## Commits and branches

- Branches follow the release convention in `branching`: `<version>/develop`, `<version>/Story-<id>-<Title>`, with tasks beneath their story. Never commit directly to `main` or a `/develop` branch.
- Commit subject: imperative, under 72 characters, says what changed for a user or developer. "Show error when login fails", not "fix bug".
- Small commits, each building and passing tests.
- One task per PR.

## Definition of done

- Meets every acceptance criterion in the spec
- Builds, and all tests pass
- Reviewed with no blocking findings
- Docs updated if behaviour or setup changed
