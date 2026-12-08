//
//  AppConfiguration.swift
//  Configuration
//

import Foundation


/// Typed access to configuration values.
///
/// Extend it per module to expose the settings that module needs, keeping the
/// keys next to the type that uses them:
///
/// ```swift
/// public extension AppConfiguration {
///     var oauth: OAuthConfiguration? {
///         guard let baseURL = url("OAUTH_BASE_URL"),
///               let clientID = string("OAUTH_CLIENT_ID") else { return nil }
///         return OAuthConfiguration(baseURL: baseURL, clientID: clientID)
///     }
/// }
/// ```
///
/// The source is a parameter, so tests read from a dictionary instead of the
/// bundle and any module's accessors work unchanged.
public struct AppConfiguration: Sendable {

    private let source: any ConfigurationSource

    public init(source: any ConfigurationSource = BundleConfigurationSource()) {
        self.source = source
    }

    /// Trimmed string value, or `nil` when absent.
    ///
    /// Backslashes are removed. xcconfig escapes `/` as `\/`, so a build
    /// setting written as `https://example.com` arrives in the plist as
    /// `https:\/\/example.com`. Values that legitimately contain a backslash
    /// cannot be read through this method.
    public func string(_ key: String) -> String? {
        source.value(for: key)?
            .replacingOccurrences(of: "\\", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func url(_ key: String) -> URL? {
        string(key).flatMap(URL.init(string:))
    }

    /// `1`, `true` and `yes` are `true`; `0`, `false` and `no` are `false`.
    /// Case-insensitive. Any other value returns `nil`.
    public func bool(_ key: String) -> Bool? {
        switch string(key)?.lowercased() {
            case "1", "true", "yes":
                return true
            case "0", "false", "no":
                return false
            default:
                return nil
        }
    }

    public func integer(_ key: String) -> Int? {
        string(key).flatMap(Int.init)
    }

    /// Throws ``MissingConfigurationKeys`` listing every key that is absent or
    /// empty. Call once at start-up.
    public func validate(requiring keys: [String]) throws {
        let missing = keys.filter { string($0)?.isEmpty ?? true }
        guard missing.isEmpty else {
            throw MissingConfigurationKeys(keys: missing)
        }
    }
}
