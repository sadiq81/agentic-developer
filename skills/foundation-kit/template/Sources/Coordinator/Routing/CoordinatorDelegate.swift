//
//  CoordinatorDelegate.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 01/09/2026.
//

import Foundation

#if os(iOS)

public protocol CoordinatorDelegate: CoordinatorType {
    
    func completed(child: (any CoordinatorType)?) throws
    
    func completed(child: (any CoordinatorType)?, completion: CoordinatorCompletion?) throws
    
}

public extension CoordinatorDelegate {
    
    func completed(child: (any CoordinatorType)?) throws {
        try self.completed(child: child, completion: nil)
    }
    
    func completed(child: (any CoordinatorType)?, completion: CoordinatorCompletion?) throws {}
    
}

#endif
