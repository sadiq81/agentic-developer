//
//  for.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 28/08/2026.
//

import Foundation

/// A coordinator protocol for pure SwiftUI navigation that has no UIKit dependencies.
/// Conforming types manage navigation through @Published properties and NavigationStack paths.
@MainActor
public protocol SwiftUICoordinatorType: CoordinatorType, AnyObject {

}
