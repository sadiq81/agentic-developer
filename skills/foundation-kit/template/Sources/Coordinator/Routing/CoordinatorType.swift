//
//  CoordinatorType.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 28/08/2026.
//

import Foundation

// https://medium.com/concretelatinoamérica/inverse-reference-coordinator-pattern-d5a5948c0d90
@MainActor
public protocol CoordinatorType: NSObjectProtocol, ObservableObject {
    
    func start() throws
    
    func stop() throws
    
    func stop(with completion: CoordinatorCompletion?) throws
    
    func transition(to transition: CoordinatorTransition) throws
    
    func route(to route: CoordinatorRoute)
    
}

public extension CoordinatorType {
    
    func stop() throws {
        try self.stop(with: nil)
    }
    
    func stop(with completion: CoordinatorCompletion?) throws { }
    
    func route(to route: CoordinatorRoute) throws {}
    
}

public protocol CoordinatorTransition {
    
}

public protocol CoordinatorCompletion {
    
}

public protocol CoordinatorRoute {
    
}

