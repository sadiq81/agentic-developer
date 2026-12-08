//
//  Container+Configuration.swift
//  Configuration
//

import Foundation
import FactoryKit

public extension Container {

    /// Configuration values. Register a `DictionaryConfigurationSource` in
    /// tests and previews.
    var appConfig: Factory<AppConfiguration> {
        self { AppConfiguration() }.singleton
    }
}
