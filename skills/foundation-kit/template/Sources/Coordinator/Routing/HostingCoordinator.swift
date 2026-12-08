//
//  HostingCoordinator.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 28/08/2026.
//


import Foundation
#if os(iOS)
import UIKit

@MainActor
public class HostingCoordinator: ObservableObject {
    
    public let coordinator: any CoordinatorType
    
    public init(coordinator: any CoordinatorType) {
        self.coordinator = coordinator
    }
    
    public func transition(to transition: CoordinatorTransition) throws {
        try self.coordinator.transition(to: transition)
    }
    
    public func route(to route: any CoordinatorRoute) {
        self.coordinator.route(to: route)
    }

    public func stop() throws {
        try self.coordinator.stop()
    }
    
    public func stop(with completion: CoordinatorCompletion?) throws {
        try self.coordinator.stop(with: completion)
    }
    
    
}

public extension HostingCoordinator {
    
    static var preview: HostingCoordinator {
        HostingCoordinator(coordinator: PreviewCoordinator.preview)
    }
}

@MainActor
public class PreviewCoordinator: NSObject, CoordinatorType, Observable  {
    
    public var baseController: UIViewController?
    
    public func start() throws { }
    
    public func transition(to transition: any CoordinatorTransition) throws { }
    
    public func route(to route: any CoordinatorRoute) { }
    
    deinit {
        debugPrint("deinit: \(self)")
    }
    
}

public extension PreviewCoordinator {
    
    static var preview: PreviewCoordinator {
        PreviewCoordinator()
    }
}

#endif
