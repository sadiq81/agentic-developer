//
//  Page.swift
//

import SwiftUI

/// Screen-level background and rules. Maps to `Background/<case>` and
/// `Border/<case>`. Not used by any component — those own their own colors.
public enum PageColor: String, CaseIterable {
    case primary = "Primary"
    case secondary = "Secondary"
    case tertiary = "Tertiary"
    
    public var background: Color { Color("Background/\(rawValue)", bundle: BundleToken.bundle) }
    public var border: Color { Color("Border/\(rawValue)", bundle: BundleToken.bundle) }
}
