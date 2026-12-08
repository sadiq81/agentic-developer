//
//  for.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 28/08/2026.
//

import Foundation
#if os(iOS)
import UIKit

/// A coordinator protocol for pure UIKit navigation that has no SwiftUI dependencies.
/// Conforming types manage navigation through transitions and routing.
@MainActor
public protocol UIKitCoordinatorType: CoordinatorType { 
    
    var baseController: UIViewController? { get }
    
}
#endif
