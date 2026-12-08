---
name: foundation-kit
description: The shared iOS foundation kit (a local Swift package with FactoryKit, Configuration, Storage, Networking, OAuth, Theme and Coordinator) - its API, start-up, storage wrappers, endpoints, conditional requests, theme, tests, and how to import or create the kit. Use whenever iOS code uses, adds, tests or changes the kit.
---

# Foundation kit

A local Swift package (its name varies per project), iOS 17+, Swift 5.9. Add the libraries a target needs under **Frameworks, Libraries, and Embedded Content**. The package's own README and DocC catalogs (**Product → Build Documentation**) are the source of truth. Check them if anything here disagrees.

| Library | Depends on | Gives you |
| --- | --- | --- |
| `FactoryKit` | - | Factory 3.x: `Container`, `Factory`, `ParameterFactory`, `@Injected`, `@InjectedObject`, scopes |
| `Configuration` | FactoryKit | `AppConfiguration`, `appConfig`, `DictionaryConfigurationSource`, `AppConfiguration.deployment` |
| `Storage` | - | `@Stored`, `@StoredWithDefault`, `@SecureStored`, `UserDefaultsStore`, `KeychainStore`, `InMemoryStore`, `ExpirationRule` |
| `Networking` | FactoryKit | `Endpoint`, `HTTPMethod`, `AuthenticationScheme`, `networkService`, `NetworkError`, `EmptyReply`, `StubbingNetworkService`, `AnyEndpoint` |
| `OAuth` | Networking, Storage, Configuration, FactoryKit | `oauthCredentialsService`, `OAuthTokens`, `TokenStore`, `oauthConfiguration` |
| `Theme` | - | Colours, `AppFont`, text, button, card and field styles, `FloatingTextField`, `AppSegmentedPicker` |
| `Coordinator` | - | `CoordinatorType`, `UIKitCoordinatorType`, `HostingCoordinator`, `CoordinatorDelegate` (Mixed and UIKit apps only) |

## Identifiers

Never hardcode an organisation or product prefix in the kit. Anything that needs a reverse-DNS name is derived from the host app's bundle id, with the process name as a fallback for tests:

| Use | Value |
| --- | --- |
| Logger subsystem | `"\(bundleId).storage"`, `"\(bundleId).networking"`, `"\(bundleId).oauth"` |
| Dispatch queue label | `"\(bundleId).storage.<store>.<key>"` |
| Keychain service (default) | `bundleId` itself, unchanged, so existing Keychain items stay readable |

`bundleId` = `Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName`. In a public default argument, write the expression inline, because default arguments can't use internal globals.

## Creating the kit

Only when the developer chose to create it. The kit's full source is in this skill's `template/` folder: `Package.swift`, the sources of all six libraries (Factory comes from GitHub, so there's no local `FactoryKit` target), the Theme colour assets, the tests and a README.

1. Copy `template/` to `Packages/<Name>Kit/` next to the app, and rename the package in `Package.swift` and the README (the template is called `FoundationKit`).
2. Drop the libraries the app doesn't need yet from `products` and `targets` (Configuration, Storage and Networking are the usual minimum), and their test targets with them.
3. Add the package as a local package. The app adds the same Factory package at the same exact version and links its `FactoryKit` product, so `import FactoryKit` is identical everywhere. Never vendor Factory's sources as well, because two modules named `FactoryKit` clash.
4. Swap the Theme colours and `AppFont` for the app's own design, keeping the asset names.
5. Run the kit's tests (see Testing) before the app uses it.

From then on the copy belongs to the app. Improvements that every app should get go back into `template/` in the agent kit.

Minimum API the skill relies on. Keep these names, so modules work across apps:

| Library | Must provide |
| --- | --- |
| Configuration | `struct AppConfiguration` (`string`, `url`, `bool`, `integer`, `validate(requiring:)`), `ConfigurationSource`, `BundleConfigurationSource`, `DictionaryConfigurationSource`, `Container.appConfig` (singleton) |
| Storage | `@Stored`, `@StoredWithDefault`, `@SecureStored` with `$x.publisher` / `$x.errors`; `UserDefaultsStore`, `KeychainStore`, `InMemoryStore.processShared`; `ExpirationRule` (`.never`, `.interval`). Wrappers with the same key share one publisher. |
| Networking | `protocol Endpoint` (`baseURL?`, `path`, `method`, `queryItems`, `headers`, `body`, `authentication`, `timeout`, `makeRequest()` rejecting non-HTTPS), `HTTPMethod`, `AuthenticationScheme`, `NetworkServiceType.send<T>(_:)`, `EmptyReply`, `NetworkError`, `StubbingNetworkService`, `CredentialsServiceType`, plus singleton registrations `networkService`, `credentialsService`, `authorizationService`, `transportService` |
| OAuth | `actor OAuthCredentialsService: CredentialsServiceType` (`store(_:)`, `signOut()`, single-flight refresh), `OAuthTokens`, `TokenStore` (Keychain default), `oauthConfiguration` from Info.plist |
| Theme | `PageColor`, `TextType` + `.textStyle`, `ButtonType` + `.buttonStyle(.primary …)` + `.link`, `CardType` + `.cardStyle`, `FieldStyle` + `.fieldStyle`, `FloatingTextField`, `AppSegmentedPicker`, `AppFont`, colour assets under `Background/`, `Border/`, `Text/`, `Button/`, `Card/`, `Field/` |
| Coordinator | `CoordinatorType`, `UIKitCoordinatorType`, `CoordinatorDelegate`, `HostingCoordinator` (+ `.preview`), marker protocols `CoordinatorTransition`, `CoordinatorCompletion`, `CoordinatorRoute` |

Package rules: targets are non-isolated, services take no init parameters, and nothing is hardcoded to one organisation (see Identifiers). Write tests for the safety rules: missing credentials mean no request is sent, cleartext is rejected, expired values are removed, and defaults are never written.

## Start-up (`App.init()`)

```swift
import SwiftUI

import Configuration
import FactoryKit
import Networking
import OAuth

@main
struct <App>App: App {

    init() {
        // Composition: the one place that decides implementations.
        Container.shared.credentialsService.register { Container.shared.oauthCredentialsService() }

        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-demoData") {
            PreviewServices.register()
        }
        #endif

        do {
            try Container.shared.appConfig().validate(requiring: ["ENVIRONMENT_CONFIGURATION", "API_BASE_URL"])
        } catch {
            assertionFailure("Missing configuration: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
        }
    }
}
```

## Info.plist and xcconfig

Info.plist:

```
ENVIRONMENT_CONFIGURATION = $(ENVIRONMENT_CONFIGURATION)
API_BASE_URL              = $(API_BASE_URL)
OAUTH_BASE_URL            = $(OAUTH_BASE_URL)
OAUTH_CLIENT_ID           = $(OAUTH_CLIENT_ID)
```

xcconfig (`$()` stops `//` from being read as a comment):

```
ENVIRONMENT_CONFIGURATION = staging
API_BASE_URL              = https:/$()/api.staging.example.com
OAUTH_BASE_URL            = https:/$()/auth.staging.example.com
OAUTH_CLIENT_ID           = <client-id>
SWIFT_DEFAULT_ACTOR_ISOLATION = nonisolated
```

`OAUTH_TOKEN_PATH` is optional and defaults to `oauth/token`. Info.plist ships as plaintext, so it's for endpoints, client ids and flags, never secrets.

## App configuration accessors (once per app)

`Extensions/Configuration/AppConfiguration+App.swift`:

```swift
import Foundation

import Configuration

extension AppConfiguration {

    nonisolated var apiBaseURL: URL? { self.url("API_BASE_URL") }

    nonisolated var defaultHeaders: [String: String] {
        [
            "Accept": "application/json",
            "X-Client-Version": self.string("CFBundleShortVersionString") ?? "unknown",
        ]
    }
}
```

Use `string`, `url`, `bool` and `integer`. They return optionals, so a missing key is a value, not a crash. Never put credentials in `defaultHeaders`.

## APIEndpoint (once per app)

`Networking/APIEndpoint.swift`:

```swift
import Foundation

import Configuration
import FactoryKit
import Networking

protocol APIEndpoint: Endpoint {

    /// Headers for this call, merged over the defaults.
    var additionalHeaders: [String: String] { get }
}

extension APIEndpoint {

    nonisolated var additionalHeaders: [String: String] { [:] }

    nonisolated var baseURL: URL? {
        Container.shared.appConfig().apiBaseURL
    }

    nonisolated var headers: [String: String] {
        Container.shared.appConfig().defaultHeaders
            .merging(self.additionalHeaders) { _, endpoint in endpoint }
    }
}
```

## Storage

```swift
@Stored("<Service>.<key>")                                    // optional, UserDefaults
@StoredWithDefault("<Service>.<key>", defaultValue: [])        // non-optional; default applied on read, never written
@SecureStored("<Service>.<key>")                               // Keychain only, for tokens and secrets
@Stored("<Service>.<key>", store: InMemoryStore.processShared, expiration: .interval(600))   // cache, no disk
```

- Name keys `<ServiceName>.<property>`.
- `self.$x.publisher` emits on the storage queue, `nil` on removal or expiry. Hop to main in ViewModels.
- `self.$x.errors` reports encoding and keychain failures.

## Networking

```swift
let response: ItemsResponse = try await self.networkService.send(ItemEndpoint.list)
let _: EmptyReply = try await self.networkService.send(ItemEndpoint.delete(id))   // ignoring the body
```

- `NetworkError` carries a status code and URL, never the body.
- **Conditional requests** (ETag / `304 Not Modified`): `let reply: NetworkResponse<T> = try await self.networkService.sendWithResponse(endpoint)`. The endpoint sets `If-None-Match` in `additionalHeaders`. `reply.isNotModified` means keep what's stored; otherwise save `reply.value` and `reply.etag`. Plain `send` still throws on a 304.
- Non-HTTPS URLs and a missing `baseURL` throw before anything is sent.

## Theme

| Need | Use |
| --- | --- |
| Screen background | `PageColor.primary.background` (`.secondary`, `.tertiary`); separators: `.border` |
| Text | `.textStyle(.primary)`, `.textStyle(.secondary, textStyle: .title2)`, `.textStyle(.destructive)`, `font: .constantia` for the serif face |
| Buttons | `.buttonStyle(.primary)` (one per screen), `.secondary`, `.tertiary`, `.destructive`, `.link`, `.link(.secondary)` |
| Card | `.cardStyle(.secondary)` (`.primary`, `.tertiary`, `.warning`, `.destructive`) |
| Text field | `FloatingTextField("Email", text: $email, leftIcon: "envelope").fieldStyle(isValid ? .primary : .warning)` |
| Plain field | `TextField(…).fieldStyle()` |
| Segmented control | `AppSegmentedPicker(values, selection: $value) { Text($0.title) }` |
| Fonts | `AppFont.verdana` (default) / `.constantia`; `.font(size:relativeTo:)` scales with Dynamic Type |
| Brand base colours | `Colors.Base.<name>` (`.color` / `.swiftUIColor`); the names depend on the kit's colour assets |

Text inside a card, field or button takes that component's own foreground, so don't add `.textStyle` there.

## OAuth

```swift
@Injected(\.oauthCredentialsService)
private var credentials

await self.credentials.store(tokens)   // after interactive sign-in
await self.credentials.signOut()       // clears the Keychain and cancels refresh
```

A 400, 401 or 403 from the token endpoint clears the tokens. A 5xx leaves them.

## Testing

```swift
override func setUp() {
    super.setUp()
    Container.shared.reset()
    Scope.singleton.reset()
    Container.shared.appConfig.register {
        AppConfiguration(source: DictionaryConfigurationSource(["API_BASE_URL": "https://api.test"]))
    }
}
```

Stub the network:

```swift
Container.shared.networkService.register {
    StubbingNetworkService(wrapping: NetworkService(), mocks: ["items": itemsJSON])
}
```

The parameter label is `mocks:`.
