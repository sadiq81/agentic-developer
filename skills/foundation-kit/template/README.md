# FoundationKit

| Library | Contents |
|---|---|
| `Configuration` | `AppConfiguration`: typed Info.plist values, extendable for new modules |
| `Storage` | `@Stored`, `@StoredWithDefault`, `@SecureStored`: persisted values with publishers and expiration |
| `Networking` | `NetworkService`: endpoints, credentials, a configured URLSession, typed errors |
| `OAuth` | `OAuthCredentialsService`: token refresh and Keychain persistence |

`Storage`, `Networking` and `Configuration` are independent. `OAuth` depends on all three.

`Storage` has no dependencies. `Networking`, `OAuth` and `Configuration` use
[Factory](https://github.com/hmlongco/Factory) 3.x — import `FactoryKit`, not
`Factory`.

Swift 5.9, iOS 17+. iOS only: `Theme` and `Coordinator` use UIKit.

## Adding it

Drag the `FoundationKit` folder into the project navigator, or **File → Add Package
Dependencies… → Add Local…**. Add the libraries you need under **General →
Frameworks, Libraries, and Embedded Content**.

Local packages resolve from disk, so edits apply on the next build.

The app adds the same Factory package (`https://github.com/hmlongco/Factory`, exact version as in `Package.swift`) and links its `FactoryKit` product.

## Concurrency

Set **Default Actor Isolation** to `nonisolated` on the app target
(`SWIFT_DEFAULT_ACTOR_ISOLATION`). Xcode 26 defaults it to `MainActor`, which
makes every app-target declaration implicitly main-actor bound — including
extensions on package types, so a `Factory` closure or an `Endpoint` property
stops compiling with *"main actor-isolated property cannot be referenced from a
nonisolated context"*.

Services are unaware of the thread they run on. The package targets are
`nonisolated`, and the app target should match.

View models opt in:

```swift
@MainActor
final class ProfileViewModel: ObservableObject {

    @Injected(\.profileService)
    private var profileService

    @Published 
    private(set) var profile: ProfileModel?

    func configure() async {
        profileService.profilePublisher
            .receive(on: DispatchQueue.main)
            .assign(to: &profile)
    }

    func refresh() async {
        try? await profileService.refresh()
    }
}
```

SwiftUI `View` bodies are already main-actor bound through the protocol, so
views need no annotation.

Anything crossing from a service to the UI hops explicitly:

```swift
profiles.profilePublisher
    .receive(on: DispatchQueue.main)
    .assign(to: &$profile)
```

## Dependency injection

Services take no constructor parameters. Dependencies come from the
container:

```swift
import Combine
import FactoryKit
import Networking
import Storage

final class ProfileService: ProfileServiceType {

    @Stored("ProfileService.profile")
    var profile: ProfileModel?

    var profilePublisher: AnyPublisher<ProfileModel?, Never> {
        $profile.publisher
    }

    @Injected(\.networkService)
    private var networkService

    func fetchProfile() async throws {
        let response: ProfileResponse = try await networkService.send(UserEndpoint.profile)
        profile = ProfileModel(response: response)
    }
}
```

Registrations: `appConfig`, `networkService`, `authorizationService`,
`credentialsService`, `transportService`, `certificatePinner`, `clock`, and
from `OAuth` `oauthCredentialsService`, `oauthConfiguration`, `tokenStore`.

`@Injected` resolves when an instance is created, and the registrations are
singletons for global services but the default should be unique on each resolution. 
Register replacements before the depending service is resolved.

Value types — `Endpoint`, `OAuthConfiguration`, `AppConfiguration`,
`ExpirationPolicy`, the property wrappers — take parameters through `init`
instead. They are constructed at the point of use, not resolved.

### `register` or `@Injected`

| | Where | What it does |
|---|---|---|
| `Container.shared.x.register { … }` | app start-up, previews, test `setUp` | replaces what the factory builds |
| `@Injected(\.x)` | anywhere the service is used | resolves the instance |
| `Container.shared.x()` | inside a `register` closure, or a value type | resolves without a property to attach to |

`register` is composition: it says which implementation the app runs with, and
belongs in one place per target (App/Test). `@Injected` is consumption. A type that calls
`register` on something it also uses is doing both, which puts the choice of
implementation inside the thing that depends on it.

`Container.shared.x()` outside a `register` closure is a last resort. It is
correct in a value type that has no initialiser to inject through — an
`Endpoint` reading its `baseURL` — and wrong in a service, which has `init()`
and can hold an `@Injected` property.

### Start-up

Register before anything resolves a service. `App.init()` runs before `body`
is evaluated, which makes it the right place; on UIKit use the first statement
of `application(_:didFinishLaunchingWithOptions:)`.

One registration is required. Configuration is not registered: the factories
already read Info.plist through `AppConfiguration`.

| Factory | Default | Register it when |
|---|---|---|
| `credentialsService` | `EmptyCredentialsService` — supplies nothing | **Always**, for authenticated requests. Without it every request with a scheme other than `.none` throws `.unauthenticated`. |
| `certificatePinner` | `nil` — system trust evaluation | Pinning the API certificate. |
| `tokenStore` | `KeychainTokenStore` | Storing tokens somewhere other than the Keychain. |
| `clock` | `Clock()` — the system clock | Tests that need a fixed time. |
| `appConfig` | reads `Bundle.main` | Tests and previews. |
| `oauthConfiguration` | reads from `appConfig` | Tests, or supplying settings from somewhere other than Info.plist. |
| `networkService`, `authorizationService`, `transportService`, `oauthCredentialsService` | the shipped implementations | Substituting a stub, e.g. `StubbingNetworkService`. |


Info.plist keys the app needs at launch:

| Key | Read by | Required |
|---|---|---|
| `ENVIRONMENT_CONFIGURATION` | `AppConfiguration.configuration()` | Yes — `development`, `staging` or `production` |
| `API_BASE_URL` | your app's `AppConfiguration.apiBaseURL` | Yes |
| `OAUTH_BASE_URL` | `AppConfiguration.oauth` | Yes, with `OAuth` |
| `OAUTH_CLIENT_ID` | `AppConfiguration.oauth` | Yes, with `OAuth` |
| `OAUTH_TOKEN_PATH` | `AppConfiguration.oauth` | No — defaults to `oauth/token` |

Without the launch check, a missing key is not fatal but is hard to read: the
configuration factory resolves to `nil`, requests fail with
`NetworkError.missingConfiguration`, and OAuth refresh returns no token.

## Configuration

Add to Info.plist, referencing build settings:

    ENVIRONMENT_CONFIGURATION = $(ENVIRONMENT_CONFIGURATION)
    API_BASE_URL              = $(API_BASE_URL)
    OAUTH_BASE_URL            = $(OAUTH_BASE_URL)
    OAUTH_CLIENT_ID           = $(OAUTH_CLIENT_ID)

and define them per configuration in the xcconfig. `$()` breaks up `//`, which
xcconfig would otherwise read as a comment:

    ENVIRONMENT_CONFIGURATION = staging
    API_BASE_URL              = https:/$()/api.staging.example.com
    OAUTH_BASE_URL            = https:/$()/auth.staging.example.com
    OAUTH_CLIENT_ID           = my-client-id

Read values through `AppConfiguration`:

```swift
import Configuration
import FactoryKit

final class SupportService: SupportServiceType {

    @Injected(\.appConfig)
    private var config

    var supportEmail: String? { config.string("SUPPORT_EMAIL") }
    var isFeatureEnabled: Bool { config.bool("FEATURE_X_ENABLED") ?? false }
    var timeout: Int { config.integer("REQUEST_TIMEOUT") ?? 30 }
}
```

`string(_:)` trims whitespace and removes backslashes, which xcconfig inserts
when escaping `/` in URLs.

Info.plist ships in the app bundle as readable plaintext. Use it for
endpoints, client identifiers and feature flags.

### Extending it

Settings belong to whoever reads them, and how you declare them follows from
that.

App settings are computed accessors. Add one to `AppConfiguration` so the key
sits in one place, then read it where it is needed:

```swift
import Configuration

extension AppConfiguration {

    nonisolated var apiBaseURL: URL? { url("API_BASE_URL") }

    nonisolated var defaultHeaders: [String: String] {
        [
            "Accept": "application/json",
            "X-Client-Version": string("CFBundleShortVersionString") ?? "unknown",
        ]
    }

    nonisolated var requestTimeout: TimeInterval {
        integer("REQUEST_TIMEOUT").map(TimeInterval.init) ?? 30
    }
}
```

No struct and no factory: `appConfig` is already substitutable, so a test that
registers a `DictionaryConfigurationSource` changes every accessor built on it.
A second registration for the same value would be a second place to keep in
sync.

Package settings are different. `oauthConfiguration` is a type plus a factory
because `OAuthCredentialsService` reads the values as a unit, the package
cannot be extended from the app, and a UI test wants to register a fake token
endpoint without a plist source at all. Reach for that shape when one of those
applies — several types reading the same settings, values that need validating
together, or substituting the whole bundle in a test.

Values that never vary by environment are convention, not configuration.
`Accept` is the same everywhere, so it is a literal in `defaultHeaders` rather
than a plist key.

Base headers are sent on every request. Credentials do not belong here —
`AuthorizationService` sets `Authorization`, and a token placed in base headers
would bypass the fail-closed check and be attached to requests declaring
`.none`.

Accessors are optional, so a missing key is a value rather than a crash.
`Endpoint.baseURL` is optional for the same reason: `makeRequest()` throws
`NetworkError.missingConfiguration` instead of sending a request to an
unintended host.

### Deployment

```swift
switch AppConfiguration.deployment {
    case .debug:      ...
    case .testFlight: ...
    case .appStore:   ...
    case .unknown:    ...   // no receipt yet; do not treat as appStore
}
```

Only `.debug` is decided at compile time; the rest are inferred from the
bundle.

### In tests

Swap the source:

```swift
Container.shared.appConfig.register {
    AppConfiguration(source: DictionaryConfigurationSource([
        "OAUTH_BASE_URL": "https://auth.test",
        "OAUTH_CLIENT_ID": "test-client",
    ]))
}
```

or register the typed value directly:

```swift
Container.shared.oauthConfiguration.register {
    OAuthConfiguration(baseURL: URL(string: "https://auth.test")!, clientID: "test-client")
}
```

## Storage

```swift
import Storage

final class Settings {

    @StoredWithDefault("Settings.launch_count", defaultValue: 0)
    var launchCount: Int

    @SecureStored("Settings.refresh_token")
    var refreshToken: String?

    @Stored("Settings.profile", store: InMemoryStore.processShared, expiration: .interval(600))
    var profile: Profile?
}
```

Property wrappers take a key, store as parameters and a optional expiration, those select
storage per property rather than injecting a dependency.

Backends: `UserDefaultsStore` (unencrypted plist, for preferences),
`KeychainStore` (encrypted at rest, for secrets), `InMemoryStore` (nothing on
disk). `@SecureStored` can only build a `KeychainStore`.

Wrappers sharing a key, store identifier and value type share a publisher:

```swift
settings.$profile.publisher
    .receive(on: DispatchQueue.main)   // values arrive on the engine's queue
    .sink { profile in ... }

settings.$refreshToken.errors
    .sink { error in ... }
```

The publisher emits `nil` on removal and expiry. `errors` reports encoding,
decoding and keychain failures.

Expiration is applied on read: an expired entry is removed and `nil` is
published. Defaults in `@StoredWithDefault` are applied on read and never
written, so changing one in a new build takes effect for users with no stored
value.

Store operations throw. Failures are logged, published on `errors`, and
trigger `assertionFailure` in DEBUG. On a write failure the subject is not
updated.

## Networking

Give the app one protocol that supplies the shared configuration, so each
endpoint declares only what differs:

```swift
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
        // On a key collision the endpoint wins.
        Container.shared.appConfig().defaultHeaders
            .merging(additionalHeaders) { _, endpoint in endpoint }
    }
}
```

```swift

import Configuration
import Networking

import FactoryKit

enum UserEndpoint: APIEndpoint {

    case profile
    case update(Data)

    var path: String { "users/me" }

    var method: HTTPMethod {
        switch self {
            case .profile:
                return .get
            case .update:
                return .put
        }
    }

    var body: Data? {
        switch self {
            case .profile:
                return nil
            case .update(let data):
                return data
        }
    }

    var additionalHeaders: [String: String] {
        switch self {
            case .profile:
                return [:]
            case .update:
                return ["Content-Type": "application/json"]
        }
    }

    var authentication: AuthenticationScheme { .oauth }
}

let profileResponse: ProfileResponse = try await network.send(UserEndpoint.profile)
```

`baseURL` is optional because it comes from configuration. A `nil` throws
`NetworkError.missingConfiguration` before a request is built, so a
misconfigured build fails with a readable error rather than a crash or a
request to an unintended host.

The reply type comes from the call site. Discarding the result needs an
annotation, since there is no context to infer from:

```swift
let _: EmptyReply = try await network.send(UserEndpoint.update(data))
```

The completion-handler form takes the type explicitly, since there is no
return value to infer from. It runs once, on the main actor, and the returned
task cancels the request:

```swift
network.send(UserEndpoint.profile, as: Profile.self) { result in
    switch result {
        case .success(let profile):
            show(profile)
        case .failure(let error):
            present(error)
    }
}
```

`NetworkError` carries a status code and URL, not the response body.

### Conditional requests

`sendWithResponse` returns the decoded value together with the status code and
headers, and treats `304 Not Modified` as success with no value. The endpoint
sends the condition as an ordinary header:

```swift
enum ManifestEndpoint: APIEndpoint {
    case manifest(url: String, etag: String?)

    var path: String { ... }

    var additionalHeaders: [String: String] {
        switch self {
            case .manifest(_, let etag):
                return etag.map { ["If-None-Match": $0] } ?? [:]
        }
    }
}

let reply: NetworkResponse<ManifestResponse> = try await network.sendWithResponse(ManifestEndpoint.manifest(url: url, etag: storedETag))
if reply.isNotModified { return }                  // keep what is stored
save(reply.value, etag: reply.etag)
```

`send` is unchanged: a 304 there is still `NetworkError.unsuccessful`. The
transport has no URL cache, so a 304 is always the server's answer to the
caller's own header. Conformers that only implement `send` (test doubles) get a
default `sendWithResponse` that reports `200` with no headers.

### Transport

`URLSessionTransportService` uses an ephemeral configuration with no URL cache
and cookies disabled, so response bodies and cookies are not written to the app
container. Credential headers are removed when a redirect changes scheme, host
or port.

Requests to non-HTTPS URLs are rejected by `Endpoint.makeRequest()` before they
are sent. Keep App Transport Security enabled.

### Stubbing

```swift
#if DEBUG
Container.shared.networkService.register {
    StubbingNetworkService(wrapping: NetworkService(),
                           mocks: ["users/me": profileJSON])
}
#endif
```

## OAuth

`oauthConfiguration` reads `OAUTH_BASE_URL` and `OAUTH_CLIENT_ID` from
Info.plist, so the only registration an app makes is naming this service as
its credentials source — see [Start-up](#start-up).

Inject the service where the session is managed:

```swift
import FactoryKit
import OAuth

final class SessionService: SessionServiceType {

    @Injected(\.oauthCredentialsService)
    private var credentials

    /// Call after an interactive sign-in.
    func signIn(with tokens: OAuthTokens) async {
        await credentials.store(tokens)
    }

    /// Clears the Keychain items and cancels any refresh in flight.
    func signOut() async {
        await credentials.signOut()
    }
}
```

Refresh goes through `networkService`, which resolves its credentials from
this service. `@LazyInjected` and singleton registrations mean the reference
back is not followed while the graph is built.

Concurrent callers join a refresh already running. A 400, 401 or 403 from the
token endpoint clears stored tokens; 5xx leaves them.

Supply your own persistence by conforming to `TokenStore`:

```swift
Container.shared.tokenStore.register { MyTokenStore() }
```

## Documentation

Each target has a DocC catalog: **Product → Build Documentation**.

## Tests

The package is iOS only, so tests run on a simulator. `swift test` builds for
macOS and fails on UIKit.

```bash
xcodebuild test -scheme FoundationKit-Package \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -skipPackagePluginValidation
```

Tests register doubles on the container. `.singleton` instances live in a
global scope that `Container.shared.reset()` does not clear, so reset both:

```swift
override func setUp() {
    super.setUp()
    Container.shared.reset()
    Scope.singleton.reset()
}
```

A test that constructs a service directly must register every factory that
service injects; relying on a default only works once the scope is cleared.

Coverage: credentials missing means the request is not sent, cleartext URLs
are rejected, expired values are removed and published as `nil`, defaults are
not written, errors exclude response bodies, completion handlers run once, and
concurrent refreshes make one call.
