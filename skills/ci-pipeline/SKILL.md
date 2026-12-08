---
name: ci-pipeline
description: Conventions for CI/CD pipelines - stages, gates, caching, secrets, artifacts. Use when creating or changing pipelines.
---

# CI pipeline

Platform: <placeholder: GitHub Actions / Xcode Cloud / GitLab CI>.

## Stages, on every PR
1. Build
2. Lint and format check
3. Unit and integration tests
4. Security: secret scan, dependency audit, SAST <placeholder: tools>
5. <placeholder: e2e on main only>

## Gates
- PRs can't merge while a stage is red.
- <placeholder: required reviews>

## Before the first push of a new app or pipeline
- Check that the pipeline is enabled and has the permissions it needs (secrets, variable groups, access to private packages). A disabled pipeline shows up only as a broken build check on the PR.
- Check that the pinned toolchain can build the project's dependencies: an old Xcode, JDK or SDK version fails where the developer's machine doesn't. Prefer selecting the newest version of the major the project needs over pinning an exact version the image may drop.
- Run the pipeline on the task branch by hand before merging, rather than finding out on the story or release PR.

## Rules
- Pipelines are code, in the repo.
- Pin actions and images by commit or digest.
- Secrets come from the CI secret store. Never echo them.
- Cache dependencies, but never cache build outputs between branches.
- Builds by branch (see `branching`): every PR runs build and tests; `<version>/develop` builds for internal testers (e.g. TestFlight internal); `main` builds the release candidate; store releases come from tagged commits on `main` only.
- Agents read CI results with `<placeholder: gh run view / API script>`.
