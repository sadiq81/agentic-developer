//
//  BundleToken.swift
//

import Foundation

/// Resolves the bundle the asset catalog lives in. Shared by every component's
/// color enum, so internal rather than private.
// swiftlint:disable convenience_type
final internal class BundleToken {
    static let bundle: Bundle = {
#if SWIFT_PACKAGE
        return Bundle.module
#else
        return Bundle(for: BundleToken.self)
#endif
    }()
}
// swiftlint:enable convenience_type
