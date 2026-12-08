//
//  Deployment.swift
//  Configuration
//

import Foundation

public extension AppConfiguration {

    /// Build configuration, from `ENVIRONMENT_CONFIGURATION`.
    enum Configuration: String, Sendable, CaseIterable {
        case development, staging, production
    }

    /// How the running binary was distributed.
    ///
    /// Only `debug` is decided at compile time. The others are inferred from
    /// the bundle:
    ///
    /// - `debug` — the `DEBUG` flag, the simulator, or a bundle containing
    ///   `embedded.mobileprovision`. That file is present in development,
    ///   ad-hoc and enterprise builds, and absent from App Store and TestFlight
    ///   builds, which Apple re-signs.
    /// - `testFlight` — the receipt is named `sandboxReceipt`.
    /// - `appStore` — a receipt file exists and is not a sandbox receipt.
    /// - `unknown` — no receipt on disk. Occurs before a device build has
    ///   fetched one. Do not treat it as `appStore`.
    ///
    /// `AppTransaction.shared` (StoreKit 2, iOS 16+) reports the same
    /// distinction from a signed payload, at the cost of being async and
    /// throwing.
    enum Deployment: Sendable {
        case debug, testFlight, appStore, unknown
    }

    /// Evaluated once per process.
    static let deployment: Deployment = {
        #if DEBUG
        return .debug
        #elseif targetEnvironment(simulator)
        return .debug
        #else
        if Bundle.main.path(forResource: "embedded", ofType: "mobileprovision") != nil {
            return .debug
        }
        guard let receipt = Bundle.main.appStoreReceiptURL else {
            return .unknown
        }
        if receipt.lastPathComponent == "sandboxReceipt" {
            return .testFlight
        }
        guard FileManager.default.fileExists(atPath: receipt.path) else {
            return .unknown
        }
        return .appStore
        #endif
    }()

    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    /// Reads `ENVIRONMENT_CONFIGURATION`.
    ///
    /// Throws ``MissingConfigurationKeys`` when the key is absent or holds a
    /// value outside ``Configuration``.
    func configuration() throws -> Configuration {
        guard let raw = string("ENVIRONMENT_CONFIGURATION"),
              let configuration = Configuration(rawValue: raw.lowercased()) else {
            throw MissingConfigurationKeys(keys: ["ENVIRONMENT_CONFIGURATION"])
        }
        return configuration
    }
}
