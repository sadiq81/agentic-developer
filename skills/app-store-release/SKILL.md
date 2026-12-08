---
name: app-store-release
description: Ship iOS apps to TestFlight and the App Store with Xcode Cloud and fastlane (metadata, screenshots, privacy). Use when releasing an iOS app.
---

# App Store release

See the `new-ios-app` skill for full setup. Short version:

1. `<version>/develop` has `MARKETING_VERSION` set to the version (first commit, see `branching`). Xcode Cloud builds it for internal TestFlight.
2. Write release notes in every language on `<version>/develop` (`release-notes`).
3. If the UI changed, rerun the screenshots: `fastlane screenshots`.
4. Upload texts and screenshots: `fastlane metadata`.
5. Merge `<version>/develop` into `main` and tag `v<version>` (see `branching`).
6. In App Store Connect: select the build from `main`, check the texts, submit.

App name, bundle id, team ids and languages are in the project's `CLAUDE.md` (Project section).

Never commit API keys, `.p8` files or `fastlane/.env`.
