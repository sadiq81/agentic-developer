import XCTest
import FactoryKit
@testable import Networking
@testable import OAuth

/// In-memory token store: no keychain entitlement, no state between runs.
private final class MemoryTokenStore: TokenStore, @unchecked Sendable {
    
    private let lock = NSLock()
    private var tokens: OAuthTokens?

    init(_ initial: OAuthTokens? = nil) { self.tokens = initial }

    func configure() -> OAuthTokens? { lock.lock(); defer { lock.unlock() }; return tokens }
    func save(_ new: OAuthTokens) { lock.lock(); defer { lock.unlock() }; tokens = new }
    func clear() { lock.lock(); defer { lock.unlock() }; tokens = nil }
}

/// Counts calls and can stall, so concurrent refreshes overlap.
private final class StubNetworkService: NetworkServiceType, @unchecked Sendable {
    private let lock = NSLock()
    private(set) var callCount = 0
    private(set) var lastBody: String?

    var payload = Data(#"{"access_token":"new","expires_in":3600}"#.utf8)
    var failure: NetworkError?
    var delay: Duration = .zero

    func send<T: Decodable>(_ endpoint: any Endpoint,
                            using decoder: JSONDecoder) async throws -> T {
        lock.lock()
        callCount += 1
        lastBody = endpoint.body.flatMap { String(data: $0, encoding: .utf8) }
        let (error, data, wait) = (failure, payload, delay)
        lock.unlock()

        if wait > .zero { try await Task.sleep(for: wait) }
        if let error { throw error }
        return try decoder.decode(T.self, from: data)
    }
}

private let authURL = URL(string: "https://auth.example.com")!
private let epoch = Date(timeIntervalSince1970: 1_000_000)

private func expiredTokens() -> OAuthTokens {
    OAuthTokens(accessToken: "old",
                expiresAt: epoch.addingTimeInterval(-1),
                refreshToken: "refresh-1")
}

/// `@LazyInjected` resolves on first use, so registering here covers the
/// network service even though the actor is created afterwards.
@discardableResult
private func register(network: StubNetworkService,
                      store: any TokenStore,
                      configuration: OAuthConfiguration? = OAuthConfiguration(baseURL: authURL,
                                                                              clientID: "app")) -> OAuthCredentialsService {
    Container.shared.reset()
    Scope.singleton.reset()
    Container.shared.networkService.register { network }
    Container.shared.tokenStore.register { store }
    Container.shared.oauthConfiguration.register { configuration }
    Container.shared.clock.register { Clock { epoch } }
    return OAuthCredentialsService()
}

final class OAuthCredentialsServiceTests: XCTestCase {

    func testRefreshStoresTheNewToken() async throws {
        let store = MemoryTokenStore(expiredTokens())
        let network = StubNetworkService()
        let service = register(network: network, store: store)

        let token = try await service.refreshOAuthToken()

        XCTAssertEqual(token?.accessToken, "new")
        XCTAssertEqual(store.configure()?.accessToken, "new")
        XCTAssertEqual(store.configure()?.expiresAt, epoch.addingTimeInterval(3600))
    }

    /// A returned refresh token replaces the stored one; its absence keeps it.
    func testRefreshTokenRotation() async throws {
        let store = MemoryTokenStore(expiredTokens())
        let network = StubNetworkService()
        network.payload = Data(#"{"access_token":"a","expires_in":60,"refresh_token":"refresh-2"}"#.utf8)
        let service = register(network: network, store: store)

        _ = try await service.refreshOAuthToken()
        XCTAssertEqual(store.configure()?.refreshToken, "refresh-2")

        network.payload = Data(#"{"access_token":"b","expires_in":60}"#.utf8)
        _ = try await service.refreshOAuthToken()
        XCTAssertEqual(store.configure()?.refreshToken, "refresh-2")
    }

    /// Concurrent callers must produce one call. With rotation, a second
    /// refresh would invalidate the first result.
    func testConcurrentRefreshesShareOneCall() async throws {
        let store = MemoryTokenStore(expiredTokens())
        let network = StubNetworkService()
        network.delay = .milliseconds(100)
        let service = register(network: network, store: store)

        let tokens = try await withThrowingTaskGroup(of: OAuthToken?.self) { group in
            for _ in 0..<8 {
                group.addTask { try await service.refreshOAuthToken() }
            }
            var all: [OAuthToken?] = []
            for try await token in group { all.append(token) }
            return all
        }

        XCTAssertEqual(network.callCount, 1)
        XCTAssertEqual(tokens.count, 8)
        XCTAssertTrue(tokens.allSatisfy { $0?.accessToken == "new" })
    }

    func testDeadGrantClearsStoredTokens() async {
        let store = MemoryTokenStore(expiredTokens())
        let network = StubNetworkService()
        network.failure = .unsuccessful(statusCode: 400, url: nil)
        let service = register(network: network, store: store)

        _ = try? await service.refreshOAuthToken()

        XCTAssertNil(store.configure())
    }

    func testServerErrorKeepsTheRefreshToken() async {
        let store = MemoryTokenStore(expiredTokens())
        let network = StubNetworkService()
        network.failure = .unsuccessful(statusCode: 503, url: nil)
        let service = register(network: network, store: store)

        _ = try? await service.refreshOAuthToken()

        XCTAssertEqual(store.configure()?.refreshToken, "refresh-1")
    }

    func testNoRefreshTokenReturnsNil() async throws {
        let service = register(network: StubNetworkService(), store: MemoryTokenStore())
        let token = try await service.refreshOAuthToken()
        XCTAssertNil(token)
    }

    func testMissingConfigurationReturnsNil() async throws {
        let service = register(network: StubNetworkService(),
                               store: MemoryTokenStore(expiredTokens()),
                               configuration: nil)
        let token = try await service.refreshOAuthToken()
        XCTAssertNil(token)
    }

    /// `+` is valid in a token but decodes as a space in form encoding.
    func testRefreshTokenIsFormEncoded() async throws {
        let store = MemoryTokenStore(
            OAuthTokens(accessToken: "a", expiresAt: epoch, refreshToken: "ab+cd/ef=")
        )
        let network = StubNetworkService()
        let service = register(network: network, store: store)

        _ = try await service.refreshOAuthToken()

        let body = try XCTUnwrap(network.lastBody)
        XCTAssertTrue(body.contains("refresh_token=ab%2Bcd%2Fef%3D"), "got \(body)")
    }

    func testSignOutClearsTokens() async {
        let store = MemoryTokenStore(expiredTokens())
        let service = register(network: StubNetworkService(), store: store)

        await service.signOut()

        XCTAssertNil(store.configure())
        let token = await service.oauthToken()
        XCTAssertNil(token)
    }

    /// An authenticated token endpoint would re-enter the refresh actor.
    func testRefreshGrantEndpointIsUnauthenticated() {
        let endpoint = RefreshGrantEndpoint(baseURL: authURL, path: "oauth/token", fields: [:])
        XCTAssertEqual(endpoint.authentication, .none)
    }
}
