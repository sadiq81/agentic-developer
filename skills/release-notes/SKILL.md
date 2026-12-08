---
name: release-notes
description: Write changelog entries and user-facing release notes from merged changes. Use before each release.
---

# Release notes

- Sources: merged PRs and commit subjects since the last tag (`git log <last-tag>..HEAD`).
- `CHANGELOG.md` follows Keep a Changelog: Added / Changed / Fixed / Removed / Security.
- User-facing notes (store, website): a few short lines about what users notice, not internals. <placeholder: languages, e.g. en + da>
- No internal names, ticket numbers or blame.
- Run `humanizer` on user-facing text.
