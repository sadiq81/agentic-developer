---
name: versioning
description: Semantic versioning, tags and release branches. Use when bumping versions or cutting a release.
---

# Versioning

- SemVer: MAJOR (breaking) . MINOR (feature) . PATCH (fix).
- The version lives in one place: `MARKETING_VERSION` in `Config/Base.xcconfig` (iOS), `package.json` (Node), the git tag (Swift packages).
- The version is set once, in the first commit on `<version>/develop` (see `branching`). Story and task branches never change it.
- Tag `v<version>` on `main`, on the merge commit of the release PR.
- Build numbers come from CI (Xcode Cloud's `CI_BUILD_NUMBER`, or the pipeline's run number). Never set them by hand.
- The next version starts when its `<next-version>/develop` branch is created from `main`.
