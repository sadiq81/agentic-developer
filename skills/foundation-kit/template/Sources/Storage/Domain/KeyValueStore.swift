//
//  KeyValueStore.swift
//  Storage
//

import Foundation

/// Value plus write time. Expiration is evaluated against `createdAt`.
struct StorageEnvelope<T: Codable>: Codable {
    let value: T
    let createdAt: Date
}

/// Reads and writes `Data` by key.
///
/// `identifier` must be equal for all instances addressing the same underlying
/// storage: it is part of the key under which subjects are shared.
///
/// `isEncryptedAtRest` is `true` only for stores suitable for secrets.
/// ``SecureStored`` requires it.
public protocol KeyValueStore: Sendable {
    var identifier: String { get }
    var isEncryptedAtRest: Bool { get }
    func read(_ key: String) throws -> Data?
    func write(_ data: Data, for key: String) throws
    func remove(_ key: String) throws
}

/// `UserDefaults` backend.
///
/// Writes an unencrypted plist in the app container, included in device
/// backups. Not for secrets; use ``KeychainStore``.
/// https://developer.apple.com/documentation/foundation/userdefaults
public struct UserDefaultsStore: KeyValueStore {

    nonisolated(unsafe) private let defaults: UserDefaults
    private let suiteName: String?

    /// Derived from the suite name, not the object, so instances addressing
    /// one suite share an identifier.
    public var identifier: String { "userdefaults:\(suiteName ?? "standard")" }
    public var isEncryptedAtRest: Bool { false }

    /// - Parameter suiteName: App Group suite, or `nil` for
    ///   `UserDefaults.standard`.
    public init(suiteName: String? = nil) {
        self.suiteName = suiteName
        self.defaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }

    public func read(_ key: String) throws -> Data? {
        defaults.data(forKey: key)
    }

    public func write(_ data: Data, for key: String) throws {
        defaults.set(data, forKey: key)
    }

    public func remove(_ key: String) throws {
        defaults.removeObject(forKey: key)
    }
}

/// In-memory backend. Nothing is written to disk.
///
/// ``processShared`` lives for the process lifetime. A new instance has a
/// unique identifier, so values and subjects are not shared with other
/// wrappers using the same key.
public final class InMemoryStore: KeyValueStore, @unchecked Sendable {

    /// Process-wide store.
    public static let processShared = InMemoryStore(identifier: "memory:process")

    private let lock = NSLock()
    private var values: [String: Data] = [:]

    public let identifier: String
    public var isEncryptedAtRest: Bool { false }

    /// Instance-lifetime store with a unique identifier.
    public init() {
        self.identifier = "memory:instance:\(UUID().uuidString)"
    }

    private init(identifier: String) {
        self.identifier = identifier
    }

    public func read(_ key: String) throws -> Data? {
        lock.lock(); defer { lock.unlock() }
        return values[key]
    }

    public func write(_ data: Data, for key: String) throws {
        lock.lock(); defer { lock.unlock() }
        values[key] = data
    }

    public func remove(_ key: String) throws {
        lock.lock(); defer { lock.unlock() }
        values[key] = nil
    }
}
