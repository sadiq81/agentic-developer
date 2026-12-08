//
//  StorageEngine.swift
//  Storage
//

import Foundation
import Combine

/// Vends one `CurrentValueSubject` per key, store identifier, and value type,
/// so wrappers addressing the same value share a stream.
///
/// The value type is part of the key: two wrappers with one key and different
/// types get separate subjects. Entries are reference counted and removed when
/// the last wrapper is deallocated.
final class SubjectRegistry: @unchecked Sendable {

    static let shared = SubjectRegistry()

    struct Key: Hashable {
        let key: String
        let storeIdentifier: String
        let type: ObjectIdentifier
    }

    private struct Entry {
        var subject: Any
        var refCount: Int
    }

    private let lock = NSLock()
    private var entries: [Key: Entry] = [:]

    private init() {}

    /// Returns the shared subject, creating it with `makeInitial` if absent.
    func acquire<T>(key: String,
                    storeIdentifier: String,
                    makeInitial: () -> T?) -> CurrentValueSubject<T?, Never> {
        let registryKey = Key(key: key,
                              storeIdentifier: storeIdentifier,
                              type: ObjectIdentifier(T.self))
        lock.lock(); defer { lock.unlock() }

        if var entry = entries[registryKey] {
            guard let subject = entry.subject as? CurrentValueSubject<T?, Never> else {
                assertionFailure("SubjectRegistry type mismatch for key '\(key)'")
                let subject = CurrentValueSubject<T?, Never>(makeInitial())
                entries[registryKey] = Entry(subject: subject, refCount: 1)
                return subject
            }
            entry.refCount += 1
            entries[registryKey] = entry
            return subject
        }

        let subject = CurrentValueSubject<T?, Never>(makeInitial())
        entries[registryKey] = Entry(subject: subject, refCount: 1)
        return subject
    }

    /// Drops one reference, removing the entry at zero.
    func release<T>(key: String, storeIdentifier: String, type: T.Type) {
        let registryKey = Key(key: key,
                              storeIdentifier: storeIdentifier,
                              type: ObjectIdentifier(T.self))
        lock.lock(); defer { lock.unlock() }
        guard var entry = entries[registryKey] else { return }
        entry.refCount -= 1
        entries[registryKey] = entry.refCount <= 0 ? nil : entry
    }
}

/// Sequences storage access and publication for one key.
///
/// Operations run on a serial queue, so the write and the send that follows it
/// are ordered with respect to other operations. Subscribers receive values on
/// that queue; use `.receive(on:)` before updating UI.
///
/// Expiration is applied on read: an expired entry is removed and `nil` is
/// published.
final class StorageEngine<T: Codable>: @unchecked Sendable {

    let key: String
    let store: any KeyValueStore
    let policy: ExpirationPolicy
    let subject: CurrentValueSubject<T?, Never>
    let errorSubject = PassthroughSubject<StorageError, Never>()

    private let queue: DispatchQueue
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(key: String, store: any KeyValueStore, policy: ExpirationPolicy) {
        self.key = key
        self.store = store
        self.policy = policy
        self.queue = DispatchQueue(label: "\(bundlePrefix).storage.\(store.identifier).\(key)")

        // A local decoder is used because `self` is not yet initialised. The
        // closure runs only when no subject exists for this key.
        let bootstrapDecoder = JSONDecoder()
        self.subject = SubjectRegistry.shared.acquire(
            key: key, storeIdentifier: store.identifier
        ) {
            Self.readAndPurge(key: key, store: store, policy: policy,
                              decoder: bootstrapDecoder, onError: nil)
        }
    }

    deinit {
        SubjectRegistry.shared.release(key: key, storeIdentifier: store.identifier, type: T.self)
    }

    /// Reads the current value, applying expiration.
    func getValue() -> T? {
        queue.sync {
            let value = Self.readAndPurge(key: key, store: store, policy: policy,
                                          decoder: decoder) { [errorSubject] error in
                errorSubject.send(error)
            }
            if value == nil, subject.value != nil {
                subject.send(nil)
            }
            return value
        }
    }

    private static func readAndPurge(key: String,
                                     store: any KeyValueStore,
                                     policy: ExpirationPolicy,
                                     decoder: JSONDecoder,
                                     onError: ((StorageError) -> Void)?) -> T? {
        do {
            guard let data = try store.read(key) else { return nil }

            let envelope: StorageEnvelope<T>
            do {
                envelope = try decoder.decode(StorageEnvelope<T>.self, from: data)
            } catch {
                // Undecodable data is removed and reported.
                try? store.remove(key)
                onError?(.decodingFailed(underlying: error))
                storageLog.error("Decode failed: \(error.localizedDescription)")
                return nil
            }

            guard policy.isValid(createdAt: envelope.createdAt) else {
                try? store.remove(key)
                return nil
            }
            return envelope.value
        } catch {
            let storageError = (error as? StorageError) ?? .decodingFailed(underlying: error)
            onError?(storageError)
            storageLog.error("Read failed: \(storageError.description)")
            return nil
        }
    }

    /// Writes, or removes when `newValue` is `nil`, then publishes.
    ///
    /// On failure the previous state is kept: the subject is not updated, the
    /// error is logged and published, and `assertionFailure` fires in DEBUG.
    func setValue(_ newValue: T?) {
        queue.sync {
            do {
                if let newValue {
                    let envelope = StorageEnvelope(value: newValue, createdAt: policy.now())
                    let data: Data
                    do {
                        data = try encoder.encode(envelope)
                    } catch {
                        throw StorageError.encodingFailed(underlying: error)
                    }
                    try store.write(data, for: key)
                } else {
                    try store.remove(key)
                }
                subject.send(newValue)
            } catch {
                let storageError = (error as? StorageError) ?? .encodingFailed(underlying: error)
                storageLog.error("Write failed: \(storageError.description)")
                errorSubject.send(storageError)
                assertionFailure("Storage write failed for '\(self.key)': \(storageError)")
            }
        }
    }
}

// The streams exposed by `$property`.
public struct StorageStreams<Output> {
    
    /// Current value on subscription, then each change. `@Stored` emits `nil`
    /// on removal and expiry; `@StoredWithDefault` emits the default.
    public let publisher: AnyPublisher<Output, Never>
    
    /// Encoding, decoding and keychain failures.
    public let errors: AnyPublisher<StorageError, Never>
}
