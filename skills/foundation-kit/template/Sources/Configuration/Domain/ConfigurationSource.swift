//
//  ConfigurationSource.swift
//  Configuration
//

import Foundation

/// Supplies raw configuration values by key.
public protocol ConfigurationSource: Sendable {
    func value(for key: String) -> String?
}

/// Reads `Bundle.main.infoDictionary`.
public struct BundleConfigurationSource: ConfigurationSource {

    public init() {}

    public func value(for key: String) -> String? {
        Bundle.main.infoDictionary?[key] as? String
    }
}

/// Fixed values. For tests and previews.
public struct DictionaryConfigurationSource: ConfigurationSource {

    private let values: [String: String]

    public init(_ values: [String: String]) {
        self.values = values
    }

    public func value(for key: String) -> String? {
        values[key]
    }
}
