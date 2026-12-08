# Mixed (UIKit navigation + SwiftUI views) and pure UIKit, on the foundation kit

Use this variant only when the app already navigates with the kit's coordinators: it has `CoordinatorType` / `UIKitCoordinatorType`, an `AppCoordinator` and `UINavigationController`. New apps use pure SwiftUI with NavigatorUI (`SKILL.md`).

Models, responses, endpoints, services, storage, DI, Theme and folder numbering are the **same** as in `SKILL.md`. Only navigation differs, plus the ViewModel shape in pure UIKit.

## How the variants compare

| Piece | UIKit ([Part 1](https://medium.com/@tommysadiqhinrichsen/building-scalable-ios-apps-a-modern-mvvm-coordinator-architecture-with-service-dependency-7ecf18c269ac)) | Mixed ([Part 2](https://medium.com/@tommysadiqhinrichsen/mvvm-cs-architecture-for-ios-part-2-bridging-uikit-and-swiftui-370cb996b4e5)) | SwiftUI ([Part 3](https://medium.com/@tommysadiqhinrichsen/mvvm-cs-architecture-for-ios-part-3-pure-swiftui-f2ca9888962a)) |
| --- | --- | --- | --- |
| Entry point | `AppDelegate` + `AppCoordinator(window:)` | Same | `@main App` + `AppRootView` |
| Navigation owner | `UIKitCoordinatorType` per `UINavigationController` | Same | NavigatorUI `Navigator` |
| Routes | `<Module>Transition: CoordinatorTransition` enum | Same | `<Module>Destination` enum |
| Screen | `UIViewController` | SwiftUI `View` in `UIHostingController` | SwiftUI `View` |
| View → navigation | `self.coordinator.transition(to:)` | `@EnvironmentObject HostingCoordinator` | `navigator.navigate(to:)` |
| Child → parent | `CoordinatorDelegate.completed(child:completion:)` | Same | `navigator.send(AppEvent…)` |
| ViewModel | `<Name>ViewModelType` protocol + publishers | Concrete `ObservableObject` | Concrete `ObservableObject` |

## The kit's Coordinator API

```swift
@MainActor protocol CoordinatorType: NSObjectProtocol, ObservableObject {
    func start() throws
    func stop() throws                                      // default: stop(with: nil)
    func stop(with completion: CoordinatorCompletion?) throws   // default: no-op
    func transition(to transition: CoordinatorTransition) throws
    func route(to route: CoordinatorRoute)                  // deep links
}

protocol UIKitCoordinatorType: CoordinatorType { var baseController: UIViewController? { get } }
protocol CoordinatorDelegate: CoordinatorType { func completed(child:completion:) throws }

HostingCoordinator(coordinator:)   // ObservableObject wrapper for @EnvironmentObject
HostingCoordinator.preview         // a no-op coordinator for #Preview
```

`CoordinatorTransition`, `CoordinatorCompletion` and `CoordinatorRoute` are marker protocols that your enums conform to.

## Module folder

```
<NNN>_<Module>/
  Routing/<Module>Coordinator.swift
  Routing/<Module>Transition.swift
  ViewModel/<Screen>ViewModel.swift
  Views/<Screen>View.swift                 Mixed
  ViewController/<Screen>ViewController/   UIKit
```

**When to create a coordinator:** create one for every new `UINavigationController`. A child flow can reuse its parent's navigation controller.

## Transition — `Routing/ItemsTransition.swift`

```swift
import Coordinator

enum ItemsTransition: CoordinatorTransition {
    case detail(ItemModel)
    case create
    case pop
    case dismiss
}

enum ItemsCompletion: CoordinatorCompletion {
    case saved(ItemModel)
}
```

## Coordinator (Mixed) — `Routing/ItemsCoordinator.swift`

```swift
import SwiftUI
import UIKit

import Coordinator
import FactoryKit

@MainActor
final class ItemsCoordinator: NSObject, UIKitCoordinatorType {

    // MARK: - State

    var baseController: UIViewController? { self.navigationController }

    weak var parent: (any CoordinatorDelegate)?
    weak var navigationController: UINavigationController?

    // MARK: - Init

    init(parent: (any CoordinatorDelegate)?, navigationController: UINavigationController) {
        self.parent = parent
        self.navigationController = navigationController
        super.init()
    }

    // MARK: - Lifecycle

    func start() throws {
        let controller = self.hosted(ItemsView())
        self.navigationController?.setViewControllers([controller], animated: false)
    }

    func stop(with completion: CoordinatorCompletion?) throws {
        try self.parent?.completed(child: self, completion: completion)
    }

    // MARK: - Transitions

    func transition(to transition: CoordinatorTransition) throws {
        guard let transition = transition as? ItemsTransition else { return }
        switch transition {
            case .detail(let item):
                let view = ItemDetailView(viewModel: Container.shared.itemDetailViewModel(item))
                self.navigationController?.pushViewController(self.hosted(view), animated: true)
            case .create:
                let view = ItemDetailView(viewModel: Container.shared.itemDetailViewModel(nil))
                let modal = UINavigationController(rootViewController: self.hosted(view))
                self.navigationController?.present(modal, animated: true)
            case .pop:
                self.navigationController?.popViewController(animated: true)
            case .dismiss:
                self.navigationController?.dismiss(animated: true)
        }
    }

    func route(to route: CoordinatorRoute) {}

    // MARK: - Hosting

    /// Every hosted view gets the HostingCoordinator, so it can trigger further transitions.
    private func hosted<V: View>(_ view: V) -> UIViewController {
        UIHostingController(rootView: view.environmentObject(HostingCoordinator(coordinator: self)))
    }

    deinit {
        debugPrint("deinit \(self)")
    }
}
```

## View (Mixed)

```swift
import SwiftUI

import Coordinator
import FactoryKit
import Theme

struct ItemsView: View {

    @EnvironmentObject
    private var coordinator: HostingCoordinator

    @InjectedObject(\.itemsViewModel)
    private var viewModel

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(self.viewModel.items) { item in
                    Button {
                        try? self.coordinator.transition(to: ItemsTransition.detail(item))
                    } label: {
                        Text(item.title)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .cardStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(PageColor.primary.background.ignoresSafeArea())
    }
}

#if DEBUG
#Preview {
    Container.shared.itemService.register { PreviewItemService() }
    return ItemsView()
        .environmentObject(HostingCoordinator.preview)
}
#endif
```

The ViewModel stays free of navigation here too. The three navigation cases from `SKILL.md` apply, with `coordinator.transition(to:)` in place of `navigator.navigate(to:)`, and `coordinator.stop(with:)` to hand a result to the parent.

## Pure UIKit ViewModel and binding

```swift
protocol ItemsViewModelType {
    var itemsPublisher: AnyPublisher<[ItemModel], Never> { get }
    func refresh() async throws
}

@MainActor
final class ItemsViewModel: ItemsViewModelType {

    var itemsPublisher: AnyPublisher<[ItemModel], Never> {
        self.itemService.itemsPublisher.receive(on: DispatchQueue.main).eraseToAnyPublisher()
    }

    @Injected(\.itemService)
    private var itemService

    func refresh() async throws { try await self.itemService.refresh() }
}

// Registration: protocol type for UIKit
var itemsViewModelType: Factory<any ItemsViewModelType> {
    self { MainActor.assumeIsolated { ItemsViewModel() } }.shared
}

// ViewController
final class ItemsViewController: UIViewController {

    @Injected(\.itemsViewModelType)
    private var viewModel

    var coordinator: (any UIKitCoordinatorType)!   // strong: the view controller keeps its coordinator alive

    private var cancellables = Set<AnyCancellable>()

    override func viewDidLoad() {
        super.viewDidLoad()
        self.configureBindings()
    }

    private func configureBindings() {
        self.viewModel.itemsPublisher
            .sink { [weak self] items in self?.update(with: items) }
            .store(in: &self.cancellables)
    }
}
```

## Memory

View controllers hold their coordinator strongly, and parents and navigation controllers are `weak`. When a flow's view controllers go away, its coordinator is released too. This is the inverse-reference coordinator pattern the kit's `CoordinatorType` is built on.

## Migration order (UIKit → SwiftUI)

1. The kit's DI and services
2. ViewModels
3. Coordinators
4. Modularise
5. Replace screens one at a time with hosted SwiftUI views (Mixed)
6. Replace coordinators with NavigatorUI destinations (SwiftUI)
