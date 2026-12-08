//
//  PropertyWrappers.swift
//  Storage
//

import Foundation
import Combine

/// Persists an optional `Codable` value.
///
/// Wrappers sharing a key, store identifier and value type share a publisher.
///
/// ```swift
/// @Stored("launch_count") var launchCount: Int?
///
/// @Stored("profile", store: InMemoryStore.processShared, expiration: .interval(600))
/// var profile: Profile?
///
/// $profile.publisher.receive(on: DispatchQueue.main).sink { ... }
/// ```
///
/// Use ``SecureStored`` for tokens and passwords.
@propertyWrapper
public final class Stored<T: Codable> {

    private let engine: StorageEngine<T>

    /// - Parameters:
    ///   - key: storage key. Also the keychain account, or the defaults key.
    ///   - store: backend. Defaults to `UserDefaults`.
    ///   - expiration: defaults to `.never`.
    ///   - calendar: used by weekday and hour rules.
    public init(_ key: String,
                store: any KeyValueStore = UserDefaultsStore(),
                expiration: ExpirationRule = .never,
                calendar: Calendar = .autoupdatingCurrent) {
        self.engine = StorageEngine(
            key: key,
            store: store,
            policy: ExpirationPolicy(rule: expiration, calendar: calendar)
        )
    }

    /// Takes a complete policy, including the clock. For tests.
    public init(_ key: String, store: any KeyValueStore, policy: ExpirationPolicy) {
        self.engine = StorageEngine(key: key, store: store, policy: policy)
    }

    public var wrappedValue: T? {
        get { engine.getValue() }
        set { engine.setValue(newValue) }
    }

    public var projectedValue: StorageStreams<T?> {
        StorageStreams(publisher: engine.subject.eraseToAnyPublisher(),
                       errors: engine.errorSubject.eraseToAnyPublisher())
    }
}

/// Non-optional ``Stored``.
///
/// The default is applied on read and never written, so changing it in a new
/// build takes effect for users with no stored value.
@propertyWrapper
public final class StoredWithDefault<T: Codable> {

    private let storage: Stored<T>
    private let defaultValue: T

    public init(_ key: String,
                defaultValue: T,
                store: any KeyValueStore = UserDefaultsStore(),
                expiration: ExpirationRule = .never,
                calendar: Calendar = .autoupdatingCurrent) {
        self.storage = Stored(key, store: store, expiration: expiration, calendar: calendar)
        self.defaultValue = defaultValue
    }

    public var wrappedValue: T {
        get { storage.wrappedValue ?? defaultValue }
        set { storage.wrappedValue = newValue }
    }

    /// Stored value, or the default when storage is empty, expired or cleared.
    /// The default is captured by value, so it is still emitted after the
    /// wrapper is deallocated.
    public var projectedValue: StorageStreams<T> {
        let fallback = defaultValue
        return StorageStreams(
            publisher: storage.projectedValue.publisher
                .map { $0 ?? fallback }
                .eraseToAnyPublisher(),
            errors: storage.projectedValue.errors
        )
    }

    /// Storage failures for this key.
    public var errors: AnyPublisher<StorageError, Never> {
        storage.projectedValue.errors
    }
}

/// ``Stored`` restricted to the Keychain.
///
/// Only a ``KeychainStore`` can be constructed here, so the backend cannot be
/// changed to an unencrypted one at the declaration site.
///
/// ```swift
/// @SecureStored("refresh_token") var refreshToken: String?
///
/// $refreshToken.errors.sink { error in ... }
/// ```
///
/// Writing `nil` removes the keychain item and publishes `nil`, releasing the
/// value held by the shared subject.
@propertyWrapper
public final class SecureStored<T: Codable> {

    private let storage: Stored<T>

    public init(_ key: String,
                service: String = Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName,
                accessibility: KeychainStore.Accessibility = .whenUnlockedThisDeviceOnly,
                expiration: ExpirationRule = .never) {
        let store = KeychainStore(service: service, accessibility: accessibility)
        precondition(store.isEncryptedAtRest)
        self.storage = Stored(key, store: store, expiration: expiration)
    }

    public var wrappedValue: T? {
        get { storage.wrappedValue }
        set { storage.wrappedValue = newValue }
    }

    public var projectedValue: StorageStreams<T?> {
        storage.projectedValue
    }
}

// The wrappers hold a single immutable reference to a StorageEngine, which
// serialises reads, writes and publication on its own queue. Unchecked because
// the compiler cannot see that synchronisation.
extension Stored: @unchecked Sendable where T: Sendable {}
extension StoredWithDefault: @unchecked Sendable where T: Sendable {}
extension SecureStored: @unchecked Sendable where T: Sendable {}
