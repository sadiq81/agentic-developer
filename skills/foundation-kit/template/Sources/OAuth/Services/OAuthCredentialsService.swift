//
//  OAuthCredentialsService.swift
//  OAuth
//

import Foundation
import FactoryKit
import Networking

/// Token endpoint settings.
public struct OAuthConfiguration: Sendable {

    public var baseURL: URL
    public var tokenPath: String
    public var clientID: String

    public init(baseURL: URL, tokenPath: String = "oauth/token", clientID: String) {
        self.baseURL = baseURL
        self.tokenPath = tokenPath
        self.clientID = clientID
    }
}

/// The refresh-grant call.
///
/// `authentication` is a `let` on a concrete type, so it stays `.none`. If this
/// endpoint requested OAuth credentials, ``AuthorizationService`` would call
/// back into `refreshOAuthToken()` while the outer refresh is suspended
/// awaiting this request; that call would await the task waiting on it and
/// neither would complete.
struct RefreshGrantEndpoint: Endpoint {

    let baseURL: URL?
    let path: String
    let method: HTTPMethod = .post
    let headers = ["Content-Type": "application/x-www-form-urlencoded"]
    let body: Data?
    let authentication: AuthenticationScheme = .none

    init(baseURL: URL, path: String, fields: [String: String]) {
        self.baseURL = baseURL
        self.path = path
        self.body = Self.formBody(fields)
    }

    /// Percent-encodes a form body. `+` is encoded explicitly: it is valid in a
    /// token but decodes as a space in `application/x-www-form-urlencoded`, and
    /// `URLComponents` leaves it unescaped.
    private static func formBody(_ fields: [String: String]) -> Data {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        let encoded = fields
            .map { key, value in
                let k = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
                let v = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
                return "\(k)=\(v)"
            }
            .joined(separator: "&")
        return Data(encoded.utf8)
    }
}

/// Supplies OAuth credentials, refreshing against the token endpoint and
/// persisting the result.
///
/// ```swift
/// Container.shared.oauthConfiguration.register {
///     OAuthConfiguration(baseURL: authURL, clientID: "app")
/// }
/// Container.shared.credentialsService.register {
///     Container.shared.oauthCredentialsService()
/// }
/// ```
///
/// Refresh goes through `networkService`, which resolves its credentials from
/// this type. `@LazyInjected` resolves on first use and both registrations are
/// singletons, so the reference back is not followed while the graph is being
/// built.
///
/// An actor: concurrent callers join a refresh already running. With
/// refresh-token rotation a second refresh would invalidate the first result.
public actor OAuthCredentialsService: CredentialsServiceType {

    @LazyInjected(\.networkService)
    private var network
    
    @Injected(\.oauthConfiguration)
    private var configuration
    
    @Injected(\.tokenStore)
    private var store
    
    @Injected(\.clock)
    private var clock

    private var inFlight: Task<OAuthToken?, Error>?

    public init() {}

    public func oauthToken() async -> OAuthToken? {
        guard let tokens = store.configure() else { return nil }
        return OAuthToken(accessToken: tokens.accessToken, expiresAt: tokens.expiresAt)
    }

    /// Refreshes, or joins a refresh already running.
    ///
    /// Returns `nil` when no refresh token or configuration is available; the
    /// caller then throws and the request is not sent.
    public func refreshOAuthToken() async throws -> OAuthToken? {
        if let inFlight {
            return try await inFlight.value
        }
        guard configuration != nil, let refreshToken = store.configure()?.refreshToken else {
            return nil
        }

        let task = Task { try await self.performRefresh(using: refreshToken) }
        inFlight = task
        do {
            let token = try await task.value
            inFlight = nil
            return token
        } catch {
            inFlight = nil
            throw error
        }
    }

    /// Stores tokens after an interactive sign-in.
    public func store(_ tokens: OAuthTokens) {
        store.save(tokens)
    }

    /// Clears stored tokens and cancels any refresh in flight.
    public func signOut() {
        store.clear()
        inFlight?.cancel()
        inFlight = nil
    }

    private func performRefresh(using refreshToken: String) async throws -> OAuthToken? {
        guard let configuration else { return nil }

        let endpoint = RefreshGrantEndpoint(
            baseURL: configuration.baseURL,
            path: configuration.tokenPath,
            fields: [
                "grant_type": "refresh_token",
                "refresh_token": refreshToken,
                "client_id": configuration.clientID,
            ]
        )

        let payload: TokenResponse
        do {
            payload = try await network.send(endpoint)
        } catch let error as NetworkError {
            if isDeadGrant(error) { store.clear() }
            throw error
        }

        let tokens = OAuthTokens(
            accessToken: payload.accessToken,
            expiresAt: clock.now().addingTimeInterval(payload.expiresIn),
            // Rotation: use the new refresh token when one is returned.
            refreshToken: payload.refreshToken ?? refreshToken
        )
        store.save(tokens)

        return OAuthToken(accessToken: tokens.accessToken, expiresAt: tokens.expiresAt)
    }

    /// 400 and 401/403 mean the grant will not work again, so stored tokens are
    /// removed. 5xx and transport failures are transient and leave them.
    private func isDeadGrant(_ error: NetworkError) -> Bool {
        switch error {
            case .unauthorized:
                return true
            case .unsuccessful(let code, _):
                return code == 400
            default:
                return false
        }
    }

    /// RFC 6749 section 5.1.
    private struct TokenResponse: Decodable {
        let accessToken: String
        let expiresIn: TimeInterval
        let refreshToken: String?

        enum CodingKeys: String, CodingKey {
            case accessToken = "access_token"
            case expiresIn = "expires_in"
            case refreshToken = "refresh_token"
        }
    }
}
