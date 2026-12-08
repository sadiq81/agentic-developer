//
//  StorageError.swift
//  Storage
//

import Foundation
import os

/// Logger for the storage stack. Interpolated values are private in release
/// builds.
/// Prefix for logger subsystems and queue labels: the host app's bundle
/// identifier, or the process name where there is none (tests, command line).
let bundlePrefix = Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName

let storageLog = Logger(subsystem: "\(bundlePrefix).storage", category: "storage")

/// Failures raised by the storage stack.
///
/// Cases carry no stored values.
public enum StorageError: Error, CustomStringConvertible {

    /// Encoding the value to `Data` failed.
    case encodingFailed(underlying: Error)

    /// Decoding stored `Data` failed. Usually means the stored type changed.
    case decodingFailed(underlying: Error)

    /// A Keychain operation failed. `message` comes from
    /// `SecCopyErrorMessageString`.
    case keychain(status: OSStatus, message: String)

    public var description: String {
        switch self {
            case .encodingFailed(let error):
                return "Encoding failed: \(error)"
            case .decodingFailed(let error): 
                return "Decoding failed: \(error)"
            case .keychain(let status, let message): 
                return "Keychain \(status): \(message)"
        }
    }
}
