//
//  AppConfiguration+OAuth.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 27/08/2026.
//

import Foundation
import Configuration

public extension AppConfiguration {
    
    /// Reads `OAUTH_BASE_URL`, `OAUTH_CLIENT_ID` and optionally
    /// `OAUTH_TOKEN_PATH`. Returns `nil` when a required key is absent.
    var oauth: OAuthConfiguration? {
        guard let baseURL = url("OAUTH_BASE_URL"),
              let clientID = string("OAUTH_CLIENT_ID") else { return nil }
        
        return OAuthConfiguration(
            baseURL: baseURL,
            tokenPath: string("OAUTH_TOKEN_PATH") ?? "oauth/token",
            clientID: clientID
        )
    }
}
