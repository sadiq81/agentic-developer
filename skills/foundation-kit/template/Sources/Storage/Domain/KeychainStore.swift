//
//  KeychainStore.swift
//  Storage
//

import Foundation
import Security

/// Keychain backend, storing generic-password items via Security.framework.
///
/// Items are encrypted at rest. Every query sets
/// `kSecUseDataProtectionKeychain` for consistent behaviour across iOS, macOS
/// and Catalyst.
/// https://developer.apple.com/documentation/security/keychain-services
///
/// `SecItem*` results other than `errSecSuccess` and `errSecItemNotFound`
/// throw ``StorageError/keychain(status:message:)``.
public struct KeychainStore: KeyValueStore {

    /// Protection class. Both variants are `ThisDeviceOnly`: items are not
    /// synced to iCloud Keychain and not migrated to another device.
    public enum Accessibility: Sendable {

        /// Readable only while the device is unlocked.
        /// https://developer.apple.com/documentation/security/ksecattraccessiblewhenunlockedthisdeviceonly
        case whenUnlockedThisDeviceOnly

        /// Readable after the first unlock since boot. Needed for background
        /// access.
        case afterFirstUnlockThisDeviceOnly

        var secAttr: CFString {
            switch self {
                case .whenUnlockedThisDeviceOnly:
                    return kSecAttrAccessibleWhenUnlockedThisDeviceOnly
                case .afterFirstUnlockThisDeviceOnly:
                    return kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
                }
        }
    }

    private let service: String
    private let accessibility: Accessibility

    public var identifier: String { "keychain:\(service)" }
    public var isEncryptedAtRest: Bool { true }

    /// - Parameters:
    ///   - service: `kSecAttrService` namespace. Defaults to the bundle
    ///     identifier.
    ///   - accessibility: protection class.
    public init(service: String = Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName,
                accessibility: Accessibility = .whenUnlockedThisDeviceOnly) {
        self.service = service
        self.accessibility = accessibility
    }

    private func baseQuery(for key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecUseDataProtectionKeychain as String: true,
        ]
    }

    private static func message(for status: OSStatus) -> String {
        (SecCopyErrorMessageString(status, nil) as String?) ?? "OSStatus \(status)"
    }

    public func read(_ key: String) throws -> Data? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        switch status {
            case errSecSuccess:
                return result as? Data
            case errSecItemNotFound:
                return nil
            default:
                throw StorageError.keychain(status: status, message: Self.message(for: status))
        }
    }

    public func write(_ data: Data, for key: String) throws {
        let attributes = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: accessibility.secAttr,
        ] as CFDictionary

        let updateStatus = SecItemUpdate(baseQuery(for: key) as CFDictionary, attributes)
        switch updateStatus {
            case errSecSuccess:
                return
            case errSecItemNotFound:
                var insert = baseQuery(for: key)
                insert[kSecValueData as String] = data
                insert[kSecAttrAccessible as String] = accessibility.secAttr
                let addStatus = SecItemAdd(insert as CFDictionary, nil)
                guard addStatus == errSecSuccess else {
                    throw StorageError.keychain(status: addStatus, message: Self.message(for: addStatus))
                }
            default:
                throw StorageError.keychain(status: updateStatus, message: Self.message(for: updateStatus))
        }
    }

    public func remove(_ key: String) throws {
        let status = SecItemDelete(baseQuery(for: key) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw StorageError.keychain(status: status, message: Self.message(for: status))
        }
    }
}
