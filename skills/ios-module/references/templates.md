# Templates (SwiftUI on the foundation kit)

Replace `Item` / `item` with the domain name, `Items` with the module name and `NNN` with the module number. Before using these, check that the app already has `APIEndpoint` and `AppConfiguration+App.swift` (see the `foundation-kit` skill).

## Response — `Networking/Responses/ItemResponse.swift`

```swift
import Foundation

struct ItemResponse: Decodable, Sendable {

    let id: String
    let title: String
    let createdAt: Date
}
```

## Model — `Models/ItemModel.swift`

```swift
import Foundation

struct ItemModel: Codable, Hashable, Identifiable, Sendable {

    let id: String
    var title: String
    var createdAt: Date
}

extension ItemModel {

    init(response: ItemResponse) {
        self.init(id: response.id, title: response.title, createdAt: response.createdAt)
    }
}

#if DEBUG
extension ItemModel {

    static let mockData: [ItemModel] = [
        ItemModel(id: "1", title: "Morning run", createdAt: .now),
        ItemModel(id: "2", title: "Team lunch", createdAt: .now.addingTimeInterval(-86_400))
    ]
}
#endif
```

## Endpoint — `Networking/Endpoints/ItemEndpoint.swift`

```swift
import Foundation

import Networking

enum ItemEndpoint: APIEndpoint {

    case list
    case save(Data)
    case delete(String)

    var path: String {
        switch self {
            case .list, .save:
                return "items"
            case .delete(let id):
                return "items/\(id)"
        }
    }

    var method: HTTPMethod {
        switch self {
            case .list:
                return .get
            case .save:
                return .put
            case .delete:
                return .delete
        }
    }

    var body: Data? {
        switch self {
            case .save(let data):
                return data
            case .list, .delete:
                return nil
        }
    }

    var additionalHeaders: [String: String] {
        switch self {
            case .save:
                return ["Content-Type": "application/json"]
            case .list, .delete:
                return [:]
        }
    }

    var authentication: AuthenticationScheme { .oauth }
}
```

## Service — `Services/ItemServiceType.swift`

Non-isolated, with no init parameters. State lives in `@Stored`, so every unique instance shares it.

```swift
import Combine
import Foundation

import FactoryKit
import Networking
import Storage

protocol ItemServiceType: AnyObject {

    var items: [ItemModel] { get }
    var itemsPublisher: AnyPublisher<[ItemModel], Never> { get }

    func refresh() async throws
    func save(_ item: ItemModel) async throws
    func delete(_ item: ItemModel) async throws
    func clearState()
}

final class ItemService: ItemServiceType {

    // MARK: - State

    @StoredWithDefault("ItemService.items", defaultValue: [])
    private(set) var items: [ItemModel]

    var itemsPublisher: AnyPublisher<[ItemModel], Never> {
        self.$items.publisher
    }

    // MARK: - Services

    @Injected(\.networkService)
    private var networkService

    // MARK: - Functions

    func refresh() async throws {
        let response: [ItemResponse] = try await self.networkService.send(ItemEndpoint.list)
        self.items = response.map(ItemModel.init(response:))
    }

    func save(_ item: ItemModel) async throws {
        let body = try JSONEncoder().encode(item)
        let _: EmptyReply = try await self.networkService.send(ItemEndpoint.save(body))
        var items = self.items
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
        } else {
            items.append(item)
        }
        self.items = items
    }

    func delete(_ item: ItemModel) async throws {
        let _: EmptyReply = try await self.networkService.send(ItemEndpoint.delete(item.id))
        self.items = self.items.filter { $0.id != item.id }
    }

    func clearState() {
        self.items = []
    }

    deinit {
        debugPrint("deinit \(self)")
    }
}
```

If the data only needs to live as long as the process, cache it with `@Stored("ItemService.items", store: InMemoryStore.processShared, expiration: .interval(600))`.

## Preview service — `Services/Preview/PreviewItemService.swift`

```swift
#if DEBUG

import Combine
import Foundation

final class PreviewItemService: ItemServiceType {

    private let subject = CurrentValueSubject<[ItemModel], Never>(ItemModel.mockData)

    var items: [ItemModel] { self.subject.value }

    var itemsPublisher: AnyPublisher<[ItemModel], Never> {
        self.subject.eraseToAnyPublisher()
    }

    func refresh() async throws {}
    func save(_ item: ItemModel) async throws { self.subject.value.append(item) }
    func delete(_ item: ItemModel) async throws { self.subject.value.removeAll { $0.id == item.id } }
    func clearState() { self.subject.value = [] }
}

#endif
```

## Service registration — `Extensions/Factory/Container+Services.swift`

```swift
import FactoryKit

extension Container {

    // Unique: a new instance per resolution. Shared data lives in @Stored.
    var itemService: Factory<any ItemServiceType> {
        self { ItemService() }
    }
}
```

## ViewModel without input — `Modules/NNN_Items/ViewModel/ItemsViewModel.swift`

```swift
import Combine
import SwiftUI

import FactoryKit

@MainActor
final class ItemsViewModel: ObservableObject {

    // MARK: - State

    @Published var searchText = ""
    @Published private(set) var items: [ItemModel] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    // MARK: - Services

    @Injected(\.itemService)
    private var itemService

    // MARK: - Init

    init() {
        self.configure()
    }

    // MARK: - Configure

    private func configure() {
        Publishers.CombineLatest(
            self.itemService.itemsPublisher,
            self.$searchText.removeDuplicates().debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
        )
        .map { items, text in
            text.isEmpty ? items : items.filter { $0.title.localizedCaseInsensitiveContains(text) }
        }
        .receive(on: DispatchQueue.main)
        .assign(to: &self.$items)
    }

    // MARK: - Functions

    func refresh() async {
        self.isLoading = true
        defer { self.isLoading = false }
        do {
            try await self.itemService.refresh()
        } catch {
            self.errorMessage = String(localized: "Couldn't load items. Try again.")
        }
    }

    func delete(_ item: ItemModel) {
        Task {
            try? await self.itemService.delete(item)
        }
    }
}
```

## ViewModel with input — `Modules/NNN_Items/ViewModel/ItemDetailViewModel.swift`

```swift
import Combine
import SwiftUI

import FactoryKit

@MainActor
final class ItemDetailViewModel: ObservableObject {

    // MARK: - State

    @Published var title: String
    @Published private(set) var isSaving = false
    @Published private(set) var didSave = false   // navigation case 2: the view reacts
    @Published private(set) var errorMessage: String?

    // MARK: - Services

    @Injected(\.itemService)
    private var itemService

    private let original: ItemModel?

    // MARK: - Init

    init(item: ItemModel?) {
        self.original = item
        self.title = item?.title ?? ""
    }

    // MARK: - Functions

    var canSave: Bool {
        !self.title.trimmingCharacters(in: .whitespaces).isEmpty && !self.isSaving
    }

    func save() async {
        self.isSaving = true
        defer { self.isSaving = false }
        let item = ItemModel(
            id: self.original?.id ?? UUID().uuidString,
            title: self.title,
            createdAt: self.original?.createdAt ?? .now
        )
        do {
            try await self.itemService.save(item)
            self.didSave = true
        } catch {
            self.errorMessage = String(localized: "Couldn't save. Try again.")
        }
    }
}
```

## ViewModel registration — `Extensions/Factory/Container+ViewModels.swift`

```swift
import FactoryKit

extension Container {

    var itemsViewModel: Factory<ItemsViewModel> {
        self { MainActor.assumeIsolated { ItemsViewModel() } }.shared
    }

    var itemDetailViewModel: ParameterFactory<ItemModel?, ItemDetailViewModel> {
        self { item in MainActor.assumeIsolated { ItemDetailViewModel(item: item) } }.shared
    }
}
```

## Destination — `Modules/NNN_Items/Routing/ItemsDestination.swift`

```swift
import SwiftUI

import FactoryKit
import NavigatorUI

@MainActor
enum ItemsDestination: NavigationDestination {

    case detail(ItemModel)
    case create

    var body: some View {
        switch self {
            case .detail(let item):
                ItemDetailView(viewModel: Container.shared.itemDetailViewModel(item))
            case .create:
                ItemDetailView(viewModel: Container.shared.itemDetailViewModel(nil))
        }
    }

    var method: NavigationMethod {
        switch self {
            case .detail:
                .push
            case .create:
                .managedSheet
        }
    }
}
```

## View without input — `Modules/NNN_Items/Views/ItemsView.swift`

```swift
import SwiftUI

import FactoryKit
import NavigatorUI
import Theme

struct ItemsView: View {

    @Environment(\.navigator)
    private var navigator: Navigator

    @InjectedObject(\.itemsViewModel)
    private var viewModel

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(self.viewModel.items) { item in
                    Button {
                        self.navigator.navigate(to: ItemsDestination.detail(item))   // navigation case 1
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
        .scrollBounceBehavior(.basedOnSize)
        .overlay {
            if self.viewModel.items.isEmpty && !self.viewModel.isLoading {
                self.emptyState
            }
        }
        .background(PageColor.primary.background.ignoresSafeArea())
        .searchable(text: self.$viewModel.searchText)
        .refreshable { await self.viewModel.refresh() }
        .navigationTitle("Items")
        .toolbar {
            Button("Add", systemImage: "plus") {
                self.navigator.navigate(to: ItemsDestination.create)
            }
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 12) {
            Text("No items yet")
                .textStyle(.primary, textStyle: .title3)
            Text("Add your first item to get started.")
                .textStyle(.secondary)
            Button("Add item") {
                self.navigator.navigate(to: ItemsDestination.create)
            }
            .buttonStyle(.primary)
        }
        .padding(24)
    }
}

#if DEBUG
#Preview {
    Container.shared.itemService.register { PreviewItemService() }
    return ManagedNavigationStack {
        ItemsView()
    }
}
#endif
```

## View with input — `Modules/NNN_Items/Views/ItemDetailView.swift`

```swift
import SwiftUI

import NavigatorUI
import Theme

struct ItemDetailView: View {

    @Environment(\.navigator)
    private var navigator: Navigator

    @StateObject
    private var viewModel: ItemDetailViewModel

    init(viewModel: @autoclosure @escaping () -> ItemDetailViewModel) {
        self._viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        VStack(spacing: 16) {
            FloatingTextField("Title", text: self.$viewModel.title, leftIcon: "pencil")
                .fieldStyle(self.viewModel.errorMessage == nil ? .primary : .warning)

            if let message = self.viewModel.errorMessage {
                Text(message)
                    .textStyle(.destructive, textStyle: .footnote)
            }

            Spacer()

            Button("Save") {
                Task { await self.viewModel.save() }
            }
            .buttonStyle(.primary)
            .disabled(!self.viewModel.canSave)
        }
        .padding(16)
        .background(PageColor.primary.background.ignoresSafeArea())
        .navigationTitle("Item")
        .onChange(of: self.viewModel.didSave) { _, saved in
            if saved {
                self.navigator.dismiss()   // navigation case 2
            }
        }
    }
}
```

## Navigation case 3: the ViewModel decides, the view routes

```swift
// ViewModel: a domain result, no navigation types
enum OpenItemResult: Equatable { case open(ItemModel), needsUnlock, notFound }

@Published private(set) var openResult: OpenItemResult?

// View: maps the result to a route
.onChange(of: self.viewModel.openResult) { _, result in
    switch result {
        case .open(let item):
            self.navigator.navigate(to: ItemsDestination.detail(item))
        case .needsUnlock:
            self.navigator.navigate(to: PinDestination.validate)
        case .notFound, nil:
            break
    }
}
```

## Hooking the module up

A tab, in `002_TabBar/TabBarView.swift`:

```swift
ManagedNavigationStack(scene: "items") { ItemsView() }
    .tabItem { Label("Items", systemImage: "tray") }
    .tag(TabBarIndex.items)
```

An app-level flow, in `001_Application/Routing/AppRootView.swift`: add a case to `AppScreen` and to `AppEvent`, then map the event in `handleEvent(_:)`. The view raises it with `self.navigator.send(AppEvent.x)`.

## Preview services — `Services/Preview/PreviewServices.swift`

```swift
#if DEBUG

import FactoryKit

enum PreviewServices {

    /// Previews, screenshot tests and the -demoData launch argument share this.
    static func register() {
        Container.shared.itemService.register { PreviewItemService() }
        // one line per service
    }
}

#endif
```

## ViewModel test — `<App>Tests/ItemsViewModelTests.swift`

```swift
import XCTest

import FactoryKit
@testable import <App>

@MainActor
final class ItemsViewModelTests: XCTestCase {

    override func setUp() {
        super.setUp()
        Container.shared.reset()
        Scope.singleton.reset()
        Container.shared.itemService.register { PreviewItemService() }
    }

    override func tearDown() {
        Container.shared.reset()
        Scope.singleton.reset()
        super.tearDown()
    }

    func test_search_filters_items_by_title() async throws {
        let viewModel = ItemsViewModel()
        viewModel.searchText = "run"
        try await Task.sleep(for: .milliseconds(400))   // wait for the debounce
        XCTAssertEqual(viewModel.items.map(\.title), ["Morning run"])
    }
}
```

## Service test with a stubbed network

```swift
func test_refresh_stores_items() async throws {
    Container.shared.appConfig.register {
        AppConfiguration(source: DictionaryConfigurationSource(["API_BASE_URL": "https://api.test"]))
    }
    Container.shared.networkService.register {
        StubbingNetworkService(wrapping: NetworkService(), mocks: ["items": Self.itemsJSON])
    }
    let service = ItemService()
    service.clearState()

    try await service.refresh()

    XCTAssertEqual(service.items.count, 2)
}
```

`@Stored` writes to real UserDefaults by default, so clear state before and after a service test.
