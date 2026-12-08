//
//  Endpoint.swift
//  Networking
//

import Foundation

/// HTTP methods used by the client.
public enum HTTPMethod: String, Sendable {
    case get = "GET", post = "POST", put = "PUT", patch = "PATCH", delete = "DELETE"
}

/// Which credential to attach. ``AuthorizationService`` resolves it.
public enum AuthenticationScheme: Sendable, Hashable {

    /// No credentials.
    case none

    /// OAuth access token, checked for expiry and refreshed when stale.
    case oauth

    /// Static bearer token.
    case bearer

    /// HTTP Basic. HTTPS only.
    case basic
}

/// One API call.
///
/// Only `baseURL` and `path` are required; the rest have defaults, so an API
/// fits in one enum:
///
/// ```swift
/// enum UserEndpoint: Endpoint {
///     case profile
///     case update(Data)
///
///     var baseURL: URL { AppConfig.apiBaseURL }
///     var path: String { "users/me" }
///
///     var method: HTTPMethod {
///         switch self {
///             case .profile:
///                 return .get
///             case .update:
///                 return .put
///         }
///     }
///
///     var body: Data? {
///         switch self {
///             case .profile:
///                 return nil
///             case .update(let data):
///                 return data
///         }
///     }
///
///     var authentication: AuthenticationScheme { .oauth }
/// }
/// ```
///
/// `makeRequest()` is a requirement with a default implementation, so an
/// override in a conformance is used. The default enforces HTTPS and disables
/// caching; an override does not.
public protocol Endpoint: Sendable {

    /// Root of the API. Must be HTTPS.
    var baseURL: URL? { get }

    /// Path appended to `baseURL`.
    var path: String { get }

    var method: HTTPMethod { get }
    var queryItems: [URLQueryItem] { get }
    var headers: [String: String] { get }
    var body: Data? { get }
    var authentication: AuthenticationScheme { get }

    /// Per-request timeout.
    var timeout: TimeInterval { get }

    /// Builds the unauthorised request.
    func makeRequest() throws -> URLRequest
}

public extension Endpoint {

    var method: HTTPMethod { .get }
    var queryItems: [URLQueryItem] { [] }
    var headers: [String: String] { [:] }
    var body: Data? { nil }
    var authentication: AuthenticationScheme { .none }
    var timeout: TimeInterval { 30 }

    /// Rejects non-HTTPS URLs and sets `.reloadIgnoringLocalCacheData`, so
    /// responses are neither served from nor written to the URL cache.
    /// Complements App Transport Security rather than replacing it.
    func makeRequest() throws -> URLRequest {
        
        guard let baseURL else {
            throw NetworkError.missingConfiguration(key: "API_BASE_URL")
        }
        
        var components = URLComponents(
            url: baseURL.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        )
        if !queryItems.isEmpty { components?.queryItems = queryItems }

        guard let url = components?.url else {
            throw NetworkError.insecureOrInvalidURL("could not build URL for path \(path)")
        }
        guard url.scheme?.lowercased() == "https" else {
            throw NetworkError.insecureOrInvalidURL("scheme must be https")
        }

        var request = URLRequest(url: url,
                                 cachePolicy: .reloadIgnoringLocalCacheData,
                                 timeoutInterval: timeout)
        request.httpMethod = method.rawValue
        request.httpBody = body
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }
        return request
    }
}

/// An ``Endpoint`` for calls that do not warrant their own type.
public struct AnyEndpoint: Endpoint {

    public var baseURL: URL?
    public var path: String
    public var method: HTTPMethod
    public var queryItems: [URLQueryItem]
    public var headers: [String: String]
    public var body: Data?
    public var authentication: AuthenticationScheme
    public var timeout: TimeInterval

    public init(baseURL: URL,
                path: String,
                method: HTTPMethod = .get,
                queryItems: [URLQueryItem] = [],
                headers: [String: String] = [:],
                body: Data? = nil,
                authentication: AuthenticationScheme = .none,
                timeout: TimeInterval = 30) {
        self.baseURL = baseURL
        self.path = path
        self.method = method
        self.queryItems = queryItems
        self.headers = headers
        self.body = body
        self.authentication = authentication
        self.timeout = timeout
    }
}
