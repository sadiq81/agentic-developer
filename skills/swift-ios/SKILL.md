---
name: swift-ios
description: Conventions for native SwiftUI iOS apps - MVVM-CS architecture, project layout, building and testing with xcodebuild and per-worktree simulators. Use for any Swift/iOS code.
---

# Swift / iOS

## Versions and tools
- Swift 6 (language mode 6), iOS 17 minimum (the foundation kit's floor), the current Xcode release
- Packages: the shared foundation kit (FactoryKit, Configuration, Storage, Networking, OAuth, Theme, and Coordinator for Mixed apps), NavigatorUI (navigation), swift-snapshot-testing (tests). Pin external packages to exact versions.
- App target: `SWIFT_DEFAULT_ACTOR_ISOLATION = nonisolated`. Services are non-isolated, ViewModels `@MainActor`.

## Architecture (MVVM-CS)
To build a module or screen, follow the `ios-module` skill. The summary below is for orientation.
Background: the MVVM-CS guides, [Part 1 (UIKit)](https://medium.com/@tommysadiqhinrichsen/building-scalable-ios-apps-a-modern-mvvm-coordinator-architecture-with-service-dependency-7ecf18c269ac), [Part 2 (Mixed)](https://medium.com/@tommysadiqhinrichsen/mvvm-cs-architecture-for-ios-part-2-bridging-uikit-and-swiftui-370cb996b4e5) and [Part 3 (SwiftUI)](https://medium.com/@tommysadiqhinrichsen/mvvm-cs-architecture-for-ios-part-3-pure-swiftui-f2ca9888962a).

- **Service:** protocol and implementation in one file, non-isolated, state in the kit's `@Stored`, registered unique.
- **ViewModel:** `ObservableObject`, injected services, never navigates.
- **View:** SwiftUI, gets its ViewModel injected, navigates via the navigator.
- **Routing:** one `NavigationDestination` enum per module.
- Folders: `Sources/Modules/<NNN>_<Feature>/{Routing,ViewModel,Views}`, plus `Services/`, `Models/`, `DesignSystem/`.

## Conventions
- Use the platform defaults: system navigation bar, String Catalogs, generated Info.plist, build settings in `Config/*.xcconfig`.
- Synchronized folder groups: add files on disk, and never edit `project.pbxproj` to add them.
- Code style: always `self.`; `// MARK: -` sections; `switch` cases indented inside the `switch`; imports in two groups (Apple, then third-party); property wrappers on their own line; one type or screen per file; comments only where the reason isn't obvious.

## Build, run, test
- Build: `xcodebuild -scheme <App> -destination "id=$SIM" -derivedDataPath ./.build build`
- Test: `xcodebuild test -scheme <App> -destination "id=$SIM" -derivedDataPath ./.build`

## Per-worktree simulator
`SIM=$(xcrun simctl clone "iPhone 17" "wt-$NAME")`, and delete it after merging with `xcrun simctl delete "wt-$NAME"`.

## Simulators in CI
- Hosted images have different simulators per Xcode version and per image update. Don't pin a device name: pick the newest available iPhone whose runtime is no newer than the SDK, and pass it by id (`-destination "platform=iOS Simulator,id=$SIM"`).
- Boot it before running UI tests (`xcrun simctl bootstatus "$SIM" -b > /dev/null`). A first boot on a hosted agent can take several minutes, longer than XCUITest waits to launch the app. Silence its output: it logs a line a second.
- Run tests with `-parallel-testing-enabled NO` in CI, so xcodebuild doesn't clone and cold-boot more simulators.

## Testing
- XCTest for models, services and ViewModels. Snapshot tests for screens.
- Reading results: `xcodebuild` prints Swift Testing results (`Test case '…' passed`) and XCTest results (`Test Case '-[Suite test]' passed`) in different formats. Check both, or rely on the exit code and the summary line, before reporting that tests didn't run.
- `.serialized` only orders the tests inside one suite; separate suites still run in parallel. Put every suite that touches shared state (UserDefaults, files, a shared container) under one `.serialized` parent suite.
- Preview services with made-up demo data power previews, tests and screenshots.

## Gotchas
- `@MainActor` default arguments don't compile. Create the value inside the init instead.
- `xcodebuild` doesn't fill String Catalogs (only the Xcode IDE does). Add every key, with all translations, to `Localizable.xcstrings` by hand.
- Never write "Apple" in an App Intent's title, description or phrase: the upload is rejected (ITMS-90626) after a green build.
- Frameworks newer than the deployment target are weak-linked and guarded with `if #available`, or the app crashes at launch on older iOS.
