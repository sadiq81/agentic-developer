//
//  MissingConfigurationKeys.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 27/08/2026.
//


/// Keys that were absent or empty.
public struct MissingConfigurationKeys: Error, Sendable, Equatable, CustomStringConvertible {

    public let keys: [String]

    public init(keys: [String]) {
        self.keys = keys
    }

    public var description: String {
        "Missing configuration keys: \(keys.joined(separator: ", "))"
    }
}