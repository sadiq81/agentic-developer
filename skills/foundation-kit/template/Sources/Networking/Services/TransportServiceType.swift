//
//  Transport.swift
//  Networking
//

import Foundation
import Security
import FactoryKit

/// Performs a request and returns the reply.
public protocol TransportServiceType: Sendable {
    func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// Evaluates the server's certificate against pinned keys.
///
/// Consider `NSPinnedDomains` in Info.plist when static pins are sufficient.
/// https://developer.apple.com/documentation/security/identity-pinning-how-to-configure-server-certificates-for-your-app
public protocol CertificatePinner: Sendable {

    /// `true` to accept the trust object for `host`.
    func accepts(serverTrust: SecTrust, host: String) -> Bool
}

/// URLSession delegate applying transport-level policy.
///
/// URLSession replays headers set on the original request when following a
/// redirect, including `Authorization`. This delegate removes credential
/// headers when the redirect changes scheme, host or port.
/// https://developer.apple.com/documentation/foundation/urlsessiontaskdelegate/urlsession(_:task:willperformhttpredirection:newrequest:completionhandler:)
///
/// When a ``CertificatePinner`` is present it decides the server-trust
/// challenge; otherwise system evaluation applies.
public final class TransportSecurityDelegate: NSObject, URLSessionTaskDelegate {

    private static let credentialHeaders = ["Authorization", "Cookie", "Proxy-Authorization"]

    private let pinner: (any CertificatePinner)?

    public init(pinner: (any CertificatePinner)? = nil) {
        self.pinner = pinner
    }

    public func urlSession(_ session: URLSession,
                           task: URLSessionTask,
                           willPerformHTTPRedirection response: HTTPURLResponse,
                           newRequest request: URLRequest,
                           completionHandler: @escaping (URLRequest?) -> Void) {
        
        guard let originalURL = task.originalRequest?.url, let newURL = request.url else {
            completionHandler(request)
            return
        }

        let sameOrigin = originalURL.scheme == newURL.scheme
            && originalURL.host == newURL.host
            && originalURL.port == newURL.port

        guard !sameOrigin else {
            completionHandler(request)
            return
        }

        var sanitized = request
        for header in Self.credentialHeaders {
            sanitized.setValue(nil, forHTTPHeaderField: header)
        }
        networkLog.notice("Cross-origin redirect: credential headers removed")
        completionHandler(sanitized)
    }

    public func urlSession(_ session: URLSession,
                           didReceive challenge: URLAuthenticationChallenge,
                           completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = challenge.protectionSpace.serverTrust,
              let pinner else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        if pinner.accepts(serverTrust: trust, host: challenge.protectionSpace.host) {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            networkLog.error("Pinning rejected server trust")
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }
}

/// URLSession-backed transport.
///
/// Built from `URLSessionConfiguration.ephemeral` with no URL cache and cookie
/// storage disabled, so response bodies and cookies are not written to the app
/// container. Minimum TLS 1.2.
///
/// `URLSession.shared` is not used: it ignores delegates, which rules out
/// redirect sanitizing and pinning.
public final class URLSessionTransportService: TransportServiceType, @unchecked Sendable {

    @Injected(\.certificatePinner)
    private var pinner

    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpCookieAcceptPolicy = .never
        configuration.httpShouldSetCookies = false
        configuration.tlsMinimumSupportedProtocolVersion = .TLSv12
        configuration.waitsForConnectivity = true

        return URLSession(configuration: configuration,
                          delegate: TransportSecurityDelegate(pinner: pinner),
                          delegateQueue: nil)
    }()

    public init() {}

    /// Uses `data(for:)`, which propagates task cancellation to the request.
    public func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw NetworkError.nonHTTPResponse(url: request.url)
        }
        return (data, http)
    }
}
