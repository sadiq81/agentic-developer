---
name: ios-module
description: Build a new feature module (or add a screen, service or endpoint) in an iOS app using MVVM-CS on the shared foundation kit - Model, Service (Storage + Networking), ViewModel, View (Theme) and a NavigatorUI destination, wired with FactoryKit. Use when adding a module, screen, service, endpoint or route to a SwiftUI app, or to a Mixed/UIKit app that uses the kit's coordinators.
---

# iOS module (MVVM-CS on the foundation kit)

MVVM-CS = **M**odel · **V**iew · **V**iew**M**odel · **C**oordinator/routing · **S**ervice. Based on Tommy Sadiq Hinrichsen's MVVM-CS series.

The architecture guides behind it:

1. [Part 1: MVVM + Coordinator with service dependency injection (UIKit)](https://medium.com/@tommysadiqhinrichsen/building-scalable-ios-apps-a-modern-mvvm-coordinator-architecture-with-service-dependency-7ecf18c269ac)
2. [Part 2: Bridging UIKit and SwiftUI](https://medium.com/@tommysadiqhinrichsen/mvvm-cs-architecture-for-ios-part-2-bridging-uikit-and-swiftui-370cb996b4e5)
3. [Part 3: Pure SwiftUI](https://medium.com/@tommysadiqhinrichsen/mvvm-cs-architecture-for-ios-part-3-pure-swiftui-f2ca9888962a)

It builds on the **foundation kit**: a shared local Swift package with the libraries `FactoryKit`, `Configuration`, `Storage`, `Networking`, `OAuth`, `Theme` and `Coordinator`. The package name differs per project, so check the project's `CLAUDE.md` or `Package.resolved` for it.

| Need | Use | Don't add |
| --- | --- | --- |
| Dependency injection | The kit's `FactoryKit` (Factory 3.x) | another DI package, or Factory from GitHub |
| Persisted / cached state | `Storage`: `@Stored`, `@StoredWithDefault`, `@SecureStored` | UserDefaults or Keychain code by hand |
| HTTP | `Networking`: `networkService.send(Endpoint)` | URLSession code in services |
| OAuth tokens | `OAuth`: `oauthCredentialsService` | token handling of your own |
| Info.plist / environment | `Configuration`: `appConfig`, `AppConfiguration` | `Bundle.main.object(forInfoDictionaryKey:)` |
| Colours, fonts, buttons, cards, fields | `Theme` | your own colour assets or button styles |
| Navigation (SwiftUI app) | NavigatorUI | the kit's `SwiftUICoordinatorType` |
| Navigation (Mixed / UIKit app) | The kit's `Coordinator` (see `references/mixed-and-uikit.md`) | NavigatorUI |

## If the kit isn't in the project

Check `Package.resolved`, the project's package references and the `import` lines. If the kit is missing, stop and ask the developer which of these they want. Never pick silently:

1. **Create it from the template** (preferred): copy the `foundation-kit` skill's `template/` folder into the app as a local package, following "Creating the kit" in that skill. The app then depends on no other repository. Keep `Configuration`, `Storage` and `Networking`, and keep `OAuth`, `Theme` and `Coordinator` only when the app needs them.
2. **Import an existing copy:** the developer gives a local path or git URL. Add it with **File → Add Package Dependencies…** (local: **Add Local…**). Add the libraries the target needs, set `SWIFT_DEFAULT_ACTOR_ISOLATION = nonisolated`, and do the start-up steps in the `foundation-kit` skill.

Don't write the module against raw UserDefaults, URLSession or another DI library as a workaround.

Read the `foundation-kit` skill for the kit's API, and copy files from `references/templates.md`. Before you start, check how the app already does things. If it conflicts with this skill, follow the app and mention the conflict.

## Layers and their rules

| Layer | Is | May | Must not |
| --- | --- | --- | --- |
| **Model** | Plain `struct`: `Codable`, `Hashable`, `Sendable`, with `init(response:)` | Hold data, simple computed values | Know about services, views or navigation |
| **Response** | `Decodable` struct matching the API | Mirror the JSON | Leak beyond the service |
| **Endpoint** | `enum <Domain>Endpoint: APIEndpoint` | Declare path, method, body, auth | Hold state |
| **Service** | `<Name>ServiceType` protocol + `<Name>Service` final class. Non-isolated. No init parameters. | Keep state in `@Stored` wrappers, call `networkService`, wrap SDKs, expose publishers | Use `@MainActor`, take constructor dependencies, or know about ViewModels, views or navigation |
| **ViewModel** | `@MainActor final class … : ObservableObject` | Inject services, hop publishers to main, expose `@Published` state, run async work | Touch navigation: no `Navigator`, no `…Destination`, no `AppEvent` |
| **View** | SwiftUI `struct`, styled with Theme | Render state, call ViewModel functions, **navigate** | Hold business logic or call services directly |
| **Routing** | `<Module>Destination: NavigationDestination` | Build the screen (`body`) and pick push or sheet (`method`) | Hold state or logic |

Services are the single source of truth. Wrappers that share a key share a publisher, so every service instance and every screen sees the same value.

## Concurrency

- Set the app target's **Default Actor Isolation** to `nonisolated` (`SWIFT_DEFAULT_ACTOR_ISOLATION = nonisolated`). Xcode 26 defaults to `MainActor`, which breaks Factory closures and `Endpoint` extensions.
- Services are non-isolated and don't care which thread they run on.
- ViewModels are `@MainActor`. Every service publisher is hopped with `.receive(on: DispatchQueue.main)` before `.assign` or `.sink`.
- Views need no annotation.

## Dependency injection

- **Services:** `Factory<any <Name>ServiceType>`, **unique** (no scope). Use `.singleton` only for truly global services that own a resource, like the kit's network stack. Shared data lives in `@Stored`, not in the instance.
- **ViewModels:** `.shared`, with no input (`Factory<VM>`) or with input (`ParameterFactory<Input, VM>`). Wrap in `MainActor.assumeIsolated { … }`.
- **Consuming:** `@Injected(\.x)` in services and ViewModels, and `@InjectedObject(\.x)` in views.
- **Composing:** `Container.shared.x.register { … }` only at start-up (`App.init()`), in previews and in test `setUp`. Never inside a type that also uses `x`.
- `Container.shared.x()` only inside a `register` closure or a value type with no init to inject through, such as an `Endpoint` reading `appConfig`.
- **Required at start-up:** register `credentialsService` (usually `oauthCredentialsService`). Without it, every authenticated request throws `.unauthenticated`.

## Folder layout

```
Sources/
  Modules/
    <NNN>_<Module>/                numbered in navigation order: 010_Splash, 020_Login, 040_Dashboard …
      Routing/<Module>Destination.swift
      ViewModel/<Screen>ViewModel.swift
      Views/<Screen>View.swift
  Models/<Name>Model.swift
  Networking/APIEndpoint.swift      app-wide endpoint protocol (once per app)
  Networking/Endpoints/<Domain>Endpoint.swift
  Networking/Responses/<Name>Response.swift
  Services/<Name>ServiceType.swift            protocol + implementation in one file
  Services/Preview/Preview<Name>Service.swift  #if DEBUG stub with demo data
  Extensions/Configuration/AppConfiguration+App.swift
  Extensions/Factory/Container+Services.swift
  Extensions/Factory/Container+ViewModels.swift
```

The project uses file-system-synchronized groups: create files on disk, and never edit `project.pbxproj` to add them.

## Steps for a new module

1. **Model** (`Models/<Name>Model.swift`) and **response** (`Networking/Responses/<Name>Response.swift`). Write `init(response:)` on the model. Use made-up demo data in `#if DEBUG static let mock…`.
2. **Endpoint:** add cases to an existing `<Domain>Endpoint`, or create one conforming to `APIEndpoint`. Set `authentication` (`.oauth`, `.none` …).
3. **Service** (skip if an existing service owns this domain):
   1. Write the protocol and implementation. State goes in `@Stored`/`@StoredWithDefault` (`@SecureStored` for secrets; `store: InMemoryStore.processShared` for caches that shouldn't touch disk).
   2. Expose `$x.publisher`. Fetch with `networkService.send`.
   3. Write the preview stub.
   4. Register it **unique** in `Container+Services.swift`.
4. **ViewModel:** one per screen, or one shared by a small flow. Register it `.shared` in `Container+ViewModels.swift`.
5. **View:**
   - No-input ViewModel: `@InjectedObject(\.<name>ViewModel)`.
   - Parameterised ViewModel: `@StateObject` set through an `@autoclosure` init.
   - Navigator: `@Environment(\.navigator)`.
   - Styling: Theme only (`.textStyle`, `.buttonStyle(.primary)`, `.cardStyle`, `.fieldStyle`, `FloatingTextField`, `PageColor` backgrounds).
6. **Destination:** one enum per module. Each case builds a screen in `body` and picks `.push`, `.sheet` or `.managedSheet` in `method`.
7. **Wire the entry point:** add a tab to `TabBarView`, or a case to `AppRootView`'s `AppScreen`/`AppEvent`, or a route from another module.
8. **Configuration:** a new Info.plist key goes in `AppConfiguration+App.swift` as a `nonisolated var`, plus Info.plist (`$(KEY)`) and the xcconfig.
9. **Previews:** `#Preview` inside `#if DEBUG`. Register the preview services, and if needed `appConfig` with a `DictionaryConfigurationSource`.
10. **Tests:**
    - Reset both containers in `setUp` and `tearDown`: `Container.shared.reset()` and `Scope.singleton.reset()`.
    - Register stubs before creating the ViewModel or service.
    - For network-level tests, use `StubbingNetworkService`.
11. **Strings:** add user-facing text to the String Catalog with every translation. Do it by hand: `xcodebuild` doesn't sync the catalog, only the Xcode IDE does.

## Navigation: three cases

1. **Always goes to the same place:** the view calls `self.navigator.navigate(to: <Module>Destination.x)` inline.
2. **Follows async work** (login, save, logout): the ViewModel sets a plain flag (`@Published private(set) var didSave = false`). The view watches it with `.onChange` and navigates, dismisses, or calls `navigator.send(AppEvent.x)`.
3. **Business logic decides where to go:** the ViewModel publishes a **domain result** enum (no navigation types). The view maps each result to a route.

Other navigation:
- **App-level flow** (splash → login → onboarding → tabs) is `@State screen: AppScreen` in `AppRootView`, switched by `AppEvent` through `.onNavigationReceive`.
- **Switching tabs:** `navigator.send(TabBarIndex.x)`.
- **Separate stacks:** each tab or flow root gets its own `ManagedNavigationStack(scene:)`.

## Code style

- Always use `self.`
- Use `// MARK: -` sections: State, Services, Init, Configure, Functions.
- Indent `switch` cases inside the `switch`.
- Imports in two groups: Apple frameworks, a blank line, then packages (`Configuration`, `Networking`, `Storage`, `Theme`, `FactoryKit`, `NavigatorUI`).
- Put property wrappers on their own line above the property.
- One type per file. File name = type name.
- Subscribe in a private `configure()` called from `init`.

## Pitfalls

- **`@MainActor` on a service** spreads main-actor isolation into Factory closures and endpoints. Keep services non-isolated.
- **A missing `.receive(on: DispatchQueue.main)`:** `@Stored` publishers emit on the storage engine's queue.
- **`.shared` ParameterFactory ignores the parameter while an instance is alive.** If a detail screen pushes another detail screen for a different item, give that ViewModel no scope.
- **Singletons survive `Container.shared.reset()`.** Tests must also call `Scope.singleton.reset()`.
- **Credentials don't go in `defaultHeaders`.** `AuthorizationService` sets `Authorization`, and a token in the base headers bypasses the fail-closed check.
- **`baseURL` is optional.** A missing `API_BASE_URL` throws `.missingConfiguration`. Validate keys at launch with `appConfig().validate(requiring:)`.
- **Fat ViewModels:** move rules that aren't specific to the view into a service. A static screen needs no ViewModel.
- **Registration types:** register SwiftUI ViewModels as concrete types. Add a `…ViewModelType` protocol only when tests must swap the implementation.

## Done when

- [ ] Files are in the right folders, with the right names
- [ ] Services are unique and ViewModels `.shared`, all registered
- [ ] Services are non-isolated, with state in `@Stored`
- [ ] The ViewModel is `@MainActor`, contains no navigation types, and hops publishers to main
- [ ] Views use only Theme styles and colours
- [ ] The preview renders with demo data
- [ ] Tests reset both scopes and pass
- [ ] Strings are translated
- [ ] It builds. Say so if it hasn't been compiled.
