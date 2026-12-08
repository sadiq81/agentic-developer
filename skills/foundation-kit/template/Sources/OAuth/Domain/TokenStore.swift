//
//  TokenStore.swift
//  OAuth
//

import Foundation
import Storage

/// Tokens held between launches.
public struct OAuthTokens: Sendable, Equatable {

    public var accessToken: String
    public var expiresAt: Date
    public var refreshToken: String

    public init(accessToken: String, expiresAt: Date, refreshToken: String) {
        self.accessToken = accessToken
        self.expiresAt = expiresAt
        self.refreshToken = refreshToken
    }
}

/// Persists ``OAuthTokens``.
///
/// A protocol so tests can substitute in-memory storage: SPM test runners have
/// no keychain entitlement. Conformances should store encrypted at rest.
public protocol TokenStore: Sendable {
    func configure() -> OAuthTokens?
    func save(_ tokens: OAuthTokens)
    func clear()
}

/// Keychain-backed ``TokenStore``.
///
/// Uses ``SecureStored``, so the backend cannot be changed to an unencrypted
/// one. Items use `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.
public struct KeychainTokenStore: TokenStore {

    @SecureStored("oauth.access_token")
    private var accessToken: String?
    
    @SecureStored("oauth.expires_at")
    private var expiresAt: Date?
    
    @SecureStored("oauth.refresh_token")
    private var refreshToken: String?

    public init() {}

    public func configure() -> OAuthTokens? {
        guard let accessToken, let expiresAt, let refreshToken else { return nil }
        return OAuthTokens(accessToken: accessToken,
                           expiresAt: expiresAt,
                           refreshToken: refreshToken)
    }

    public func save(_ tokens: OAuthTokens) {
        accessToken = tokens.accessToken
        expiresAt = tokens.expiresAt
        refreshToken = tokens.refreshToken
    }

    /// Removes all three items.
    public func clear() {
        accessToken = nil
        expiresAt = nil
        refreshToken = nil
    }
}
