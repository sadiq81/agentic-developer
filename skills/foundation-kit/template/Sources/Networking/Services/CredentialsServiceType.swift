//
//  CredentialsServiceType.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 27/08/2026.
//


/// Supplies credentials. Returns `nil` when one is unavailable.
///
/// All methods default to `nil`, so a conformance implements only the schemes
/// it supports. Implementations should read from the Keychain.
public protocol CredentialsServiceType: Sendable {
    func oauthToken() async -> OAuthToken?
    func refreshOAuthToken() async throws -> OAuthToken?
    func bearerToken() async -> String?
    func basicCredentials() async -> (username: String, password: String)?
}

public extension CredentialsServiceType {
    func oauthToken() async -> OAuthToken? { nil }
    func refreshOAuthToken() async throws -> OAuthToken? { nil }
    func bearerToken() async -> String? { nil }
    func basicCredentials() async -> (username: String, password: String)? { nil }
}

/// Supplies no credentials. Default registration for `credentialsService`.
///
/// With this registered, requests using a scheme other than `.none` throw
/// ``NetworkError/unauthenticated(reason:)`` and are not sent.
public struct EmptyCredentialsService: CredentialsServiceType {
    public init() {}
}