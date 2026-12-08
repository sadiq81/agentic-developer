//
//  Container+OAuth.swift
//  OAuth
//

import Foundation

import FactoryKit

/// Registrations for the OAuth stack.
public extension Container {

    /// Token endpoint settings, from Info.plist. `nil` when the keys are
    /// absent; refresh then returns `nil`.
    var oauthConfiguration: Factory<OAuthConfiguration?> {
        self { Container.shared.appConfig().oauth }.singleton
    }

    /// Token persistence.
    var tokenStore: Factory<any TokenStore> {
        self { KeychainTokenStore() }.singleton
    }

    /// OAuth credentials service. Register it as `credentialsService` to use
    /// it for authenticated requests.
    var oauthCredentialsService: Factory<OAuthCredentialsService> {
        self { OAuthCredentialsService() }.singleton
    }
}
