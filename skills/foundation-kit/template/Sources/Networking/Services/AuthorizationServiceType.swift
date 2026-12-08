//
//  Authorization.swift
//  Networking
//

import Foundation
import FactoryKit

/// Attaches credentials to a request.
///
/// Throws ``NetworkError/unauthenticated(reason:)`` when the credential for a
/// scheme is missing or expired; the caller does not send the request. A
/// conformance must not return the request unchanged in that case, which would
/// send it without credentials.
public protocol AuthorizationServiceType: Sendable {
    func authorize(_ request: inout URLRequest, for scheme: AuthenticationScheme) async throws -> URLRequest
}

/// Switches on ``AuthenticationScheme`` and applies the matching credential.
public final class AuthorizationService: AuthorizationServiceType, @unchecked Sendable {
    
    @Injected(\.credentialsService)
    private var credentials
    
    @Injected(\.clock)
    private var clock
    
    public init() {}
    
    public func authorize( _ request: inout URLRequest, for scheme: AuthenticationScheme) async throws -> URLRequest {
        switch scheme {
                
            case .none:
                break

            case .bearer:
                // A static token has no expiry to check; 401 is the only signal
                // that it was revoked.
                guard let token = await credentials.bearerToken(), !token.isEmpty else {
                    throw NetworkError.unauthenticated(reason: "no bearer token available")
                }
                request.settingAuthorization("Bearer \(token)")
                
            case .oauth:
                var token = await credentials.oauthToken()
                if token?.isValid(at: clock.now()) != true {
                    token = try await credentials.refreshOAuthToken()
                }
                guard let token, token.isValid(at: clock.now()) else {
                    throw NetworkError.unauthenticated(reason: "no valid OAuth token")
                }
                request.settingAuthorization("Bearer \(token.accessToken)")
                
            case .basic:
                // Base64 is an encoding, not encryption; require TLS here as well
                // as at request construction.
                guard request.url?.scheme?.lowercased() == "https" else {
                    throw NetworkError.insecureOrInvalidURL("Basic auth requires https")
                }
                guard let (username, password) = await credentials.basicCredentials() else {
                    throw NetworkError.unauthenticated(reason: "no basic credentials available")
                }
                // RFC 7617 splits the pair on the first colon, so a colon in the
                // username moves the password boundary.
                guard !username.contains(":") else {
                    throw NetworkError.unauthenticated(reason: "username must not contain ':'")
                }
                guard let encoded = "\(username):\(password)".data(using: .utf8)?.base64EncodedString() else {
                    throw NetworkError.unauthenticated(reason: "credentials are not valid UTF-8")
                }
                request.settingAuthorization("Basic \(encoded)")
        }
        return request
    }
}

private extension URLRequest {
    mutating func settingAuthorization(_ value: String)  {
        self.setValue(value, forHTTPHeaderField: "Authorization")
    }
}
