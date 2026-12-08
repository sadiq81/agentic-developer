//
//  OAuthToken.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 27/08/2026.
//

import Foundation

/// An OAuth access token and its expiry.
public struct OAuthToken: Sendable {
    
    public let accessToken: String
    public let expiresAt: Date
    
    public init(accessToken: String, expiresAt: Date) {
        self.accessToken = accessToken
        self.expiresAt = expiresAt
    }
    
    /// `offset` treats the token as expired early, covering the delay between
    /// the check and the server receiving the request.
    public func isValid(at now: Date, offset: TimeInterval = 30) -> Bool {
        now.addingTimeInterval(offset) < expiresAt
    }
}
