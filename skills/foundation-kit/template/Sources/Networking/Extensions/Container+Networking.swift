//
//  Container+Networking.swift
//  Networking
//

import Foundation
import FactoryKit

/// Supplies the current date. Register a fixed clock in tests.
public struct Clock: Sendable {

    public var now: @Sendable () -> Date

    public init(now: @escaping @Sendable () -> Date = { Date() }) {
        self.now = now
    }
}

/// Registrations for the networking stack.
///
/// Services take no constructor parameters; they resolve collaborators from
/// here. `@Injected` resolves when an instance is created, so register
/// replacements before the depending service is resolved.
///
/// `credentialsService` defaults to ``EmptyCredentialsService``. Register a
/// real one at start-up, or every authenticated request throws.
public extension Container {

    /// Source of credentials. Register in the app.
    var credentialsService: Factory<any CredentialsServiceType> {
        self { EmptyCredentialsService() }.singleton
    }

    /// Applies credentials to a request.
    var authorizationService: Factory<any AuthorizationServiceType> {
        self { AuthorizationService() }.singleton
    }

    /// Performs requests. Singleton: owns a URLSession, which pools
    /// connections.
    var transportService: Factory<any TransportServiceType> {
        self { URLSessionTransportService() }.singleton
    }

    /// Certificate pinning. `nil` uses system trust evaluation.
    var certificatePinner: Factory<(any CertificatePinner)?> {
        self { nil as (any CertificatePinner)? }.singleton
    }

    /// Sends endpoints and decodes replies.
    var networkService: Factory<any NetworkServiceType> {
        self { NetworkService() }.singleton
    }

    /// Clock used for token expiry.
    var clock: Factory<Clock> {
        self { Clock() }.singleton
    }
}
