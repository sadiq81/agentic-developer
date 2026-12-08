//
//  NetworkService.swift
//  Networking
//

import Foundation
import FactoryKit

/// Reply type for endpoints that return no body.
///
/// Asking for `EmptyReply` skips decoding: a 204, or a 200 with no payload,
/// satisfies it. The branch is chosen by the requested type before parsing, so
/// one of the two paths runs.
public struct EmptyReply: Codable {
    public init() {}
}

/// A decoded reply together with its status code and headers.
///
/// Returned by ``NetworkServiceType/sendWithResponse(_:using:)`` for calls that
/// need more than the body, such as conditional requests:
///
/// ```swift
/// let reply: NetworkResponse<Manifest> = try await network.sendWithResponse(ManifestEndpoint.get(etag: storedETag))
/// if reply.isNotModified { return }          // 304: keep what is stored
/// store(reply.value, etag: reply.etag)
/// ```
///
/// `value` is `nil` only for `304 Not Modified`. Header names are matched
/// case-insensitively.
public struct NetworkResponse<T> {

    public let value: T?
    public let statusCode: Int
    public let headers: [String: String]

    public init(value: T?, statusCode: Int, headers: [String: String]) {
        self.value = value
        self.statusCode = statusCode
        self.headers = headers
    }

    /// `true` when the server replied `304 Not Modified` to a conditional request.
    public var isNotModified: Bool { statusCode == 304 }

    /// The `ETag` header, for the next request's `If-None-Match`.
    public var etag: String? { header("ETag") }

    /// The `Last-Modified` header, for the next request's `If-Modified-Since`.
    public var lastModified: String? { header("Last-Modified") }

    /// A header value by name, ignoring case.
    public func header(_ name: String) -> String? {
        headers.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value
    }
}

extension NetworkResponse: Sendable where T: Sendable {}

/// Sends endpoints and decodes replies.
///
/// No `URLSessionDataTask` is returned. Cancel the enclosing `Task` and the
/// transport cancels the request.
public protocol NetworkServiceType: Sendable {

    func send<T: Decodable>(_ endpoint: any Endpoint, using decoder: JSONDecoder) async throws -> T

    /// Like `send`, but returns the status code and headers too, and treats
    /// `304 Not Modified` as success with no value. For conditional requests:
    /// the endpoint sets `If-None-Match` or `If-Modified-Since` in `headers`.
    func sendWithResponse<T: Decodable>(_ endpoint: any Endpoint, using decoder: JSONDecoder) async throws -> NetworkResponse<T>
}

public extension NetworkServiceType {

    /// Sends using a default `JSONDecoder`.
    ///
    /// The reply type comes from the call site:
    /// `let profile: Profile = try await network.send(UserAPI.profile)`.
    func send<T: Decodable>(_ endpoint: any Endpoint) async throws -> T {
        try await send(endpoint, using: JSONDecoder())
    }

    /// Sends using a default `JSONDecoder` and returns status and headers.
    func sendWithResponse<T: Decodable>(_ endpoint: any Endpoint) async throws -> NetworkResponse<T> {
        try await sendWithResponse(endpoint, using: JSONDecoder())
    }

    /// Default for conformers that only implement `send`, such as test
    /// doubles: reports `200` with no headers, so conditional requests always
    /// look modified.
    func sendWithResponse<T: Decodable>(_ endpoint: any Endpoint, using decoder: JSONDecoder) async throws -> NetworkResponse<T> {
        let value: T = try await send(endpoint, using: decoder)
        return NetworkResponse(value: value, statusCode: 200, headers: [:])
    }

    /// Completion-handler form for call sites that are not async.
    ///
    /// The handler runs once, on the main actor. The returned task cancels the
    /// request.
    @discardableResult
    func send<T: Decodable>(_ endpoint: any Endpoint,
                            using decoder: JSONDecoder = JSONDecoder(),
                            completionHandler: @escaping @MainActor (Result<T, NetworkError>) -> Void) -> Task<Void, Never> {
        Task {
            do {
                let value: T = try await send(endpoint, using: decoder)
                await completionHandler(.success(value))
            } catch {
                await completionHandler(.failure(NetworkError.from(error)))
            }
        }
    }
}

/// Authorises, sends, validates and decodes.
///
/// Collaborators are resolved from the container. Register replacements before
/// the instance is created; `networkService` is a singleton and resolves once.
///
/// ```swift
/// @Injected(\.networkService)
/// private var network
///
/// let response: ProfileResponse = try await network.send(UserEndpoint.profile)
///
/// let task = network.send(UserEndpoint.profile, as: ProfileResponse.self) { result in
///     switch result {
///         case .success(let profile):
///             show(profile)
///         case .failure(.cancelled):
///             break
///         case .failure(let error):
///             present(error)
///     }
/// }
/// task.cancel()
/// ```
///
/// `send` has no main-thread requirement. `@unchecked Sendable` because
/// `@Injected` stores its resolved value in a mutable property; the properties
/// are written at init and read afterwards.
public final class NetworkService: NetworkServiceType, @unchecked Sendable {

    @Injected(\.authorizationService)
    private var authorizationService
    
    @Injected(\.transportService)
    private var transport

    public init() {}

    public func send<T: Decodable>(_ endpoint: any Endpoint, using decoder: JSONDecoder) async throws -> T {
        do {
            let (data, response) = try await self.perform(endpoint)
            try self.validate(response)

            return try self.decode(from: data, decoder: decoder)
        } catch {
            throw self.logged(error)
        }
    }

    public func sendWithResponse<T: Decodable>(_ endpoint: any Endpoint, using decoder: JSONDecoder) async throws -> NetworkResponse<T> {
        do {
            let (data, response) = try await self.perform(endpoint)
            let headers = Self.headers(of: response)

            // The transport has no URL cache, so a 304 is always the server's
            // answer to the caller's own conditional header, never a cache hit.
            if response.statusCode == 304 {
                return NetworkResponse(value: nil, statusCode: 304, headers: headers)
            }
            try self.validate(response)

            let value: T = try self.decode(from: data, decoder: decoder)
            return NetworkResponse(value: value, statusCode: response.statusCode, headers: headers)
        } catch {
            throw self.logged(error)
        }
    }

    /// Builds, authorises and performs the request.
    private func perform(_ endpoint: any Endpoint) async throws -> (Data, HTTPURLResponse) {
        var request = try endpoint.makeRequest()
        let authorized = try await authorizationService.authorize(&request, for: endpoint.authentication)
        return try await transport.perform(authorized)
    }

    private func logged(_ error: Error) -> NetworkError {
        let networkError = NetworkError.from(error)
        networkLog.error("Request failed: \(networkError.description)")
        return networkError
    }

    private static func headers(of response: HTTPURLResponse) -> [String: String] {
        var headers: [String: String] = [:]
        for (key, value) in response.allHeaderFields {
            if let key = key as? String, let value = value as? String {
                headers[key] = value
            }
        }
        return headers
    }

    /// Maps status codes onto errors. 3xx is not success: URLSession follows
    /// redirects, so a 3xx arriving here was not followed.
    private func validate(_ response: HTTPURLResponse) throws {
        switch response.statusCode {
            case 200..<300:
                return
            case 401, 403:
                throw NetworkError.unauthorized(statusCode: response.statusCode, url: response.url)
            default:
                throw NetworkError.unsuccessful(statusCode: response.statusCode, url: response.url)
        }
    }

    private func decode<T: Decodable>(from data: Data, decoder: JSONDecoder) throws -> T {
        if T.self == EmptyReply.self {
            return EmptyReply() as! T
        }
        guard !data.isEmpty else {
            throw NetworkError.emptyResponse(type: String(describing: T.self))
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            guard let unwrapped = Self.unwrappingDoubleEncodedJSON(data) else {
                throw NetworkError.decoding(type: String(describing: T.self), underlying: error)
            }
            do {
                return try decoder.decode(T.self, from: unwrapped)
            } catch let retryError {
                throw NetworkError.decoding(type: String(describing: T.self), underlying: retryError)
            }
        }
    }
    
    /// Returns the inner payload when `data` is a JSON string literal wrapping JSON,
    /// otherwise nil.
    private static func unwrappingDoubleEncodedJSON(_ data: Data) -> Data? {
        let whitespace: Set<UInt8> = [0x20, 0x09, 0x0A, 0x0D]
        guard data.first(where: { !whitespace.contains($0) }) == UInt8(ascii: "\"") else { return nil }
        guard let inner = try? JSONDecoder().decode(String.self, from: data) else { return nil }
        return Data(inner.utf8)
    }
}

/// Returns mocked replies for matching paths and forwards the rest.
///
/// A decorator rather than a branch inside ``NetworkService``, so a build that
/// does not construct it cannot return stub data.
///
/// ```swift
/// #if DEBUG
/// Container.shared.networkService.register {
///     StubbingNetworkService(wrapping: NetworkService(),
///                            mocks: ["users/me": profileJSON])
/// }
/// #endif
/// ```
public struct StubbingNetworkService: NetworkServiceType {

    private let wrapped: any NetworkServiceType
    private let mocks: [String: Data]

    /// - Parameter mocks: endpoint path to canned JSON.
    public init(wrapping wrapped: any NetworkServiceType, mocks: [String: Data]) {
        self.wrapped = wrapped
        self.mocks = mocks
    }

    public func send<T: Decodable>(_ endpoint: any Endpoint, using decoder: JSONDecoder) async throws -> T {
        guard let data = mocks[endpoint.path] else {
            return try await wrapped.send(endpoint, using: decoder)
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            // A stub that does not match its model is a fixture error.
            throw NetworkError.decoding(type: String(describing: T.self), underlying: error)
        }
    }

    /// Stubbed paths reply `200` with no headers; the rest are forwarded.
    public func sendWithResponse<T: Decodable>(_ endpoint: any Endpoint, using decoder: JSONDecoder) async throws -> NetworkResponse<T> {
        guard mocks[endpoint.path] != nil else {
            return try await wrapped.sendWithResponse(endpoint, using: decoder)
        }
        let value: T = try await self.send(endpoint, using: decoder)
        return NetworkResponse(value: value, statusCode: 200, headers: [:])
    }
}
