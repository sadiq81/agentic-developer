import XCTest
import Combine
@testable import Storage

/// Movable clock. A class so the `@Sendable` closure captures a reference.
private final class TestClock: @unchecked Sendable {
    var now: Date
    init(_ start: Date) { self.now = start }
}

final class ExpirationPolicyTests: XCTestCase {

    private let epoch = Date(timeIntervalSince1970: 1_000_000)

    func testNeverIsAlwaysValid() {
        let clock = TestClock(epoch)
        let policy = ExpirationPolicy(rule: .never, now: { clock.now })
        clock.now = epoch.addingTimeInterval(10_000_000)
        XCTAssertTrue(policy.isValid(createdAt: epoch))
    }

    func testIntervalExpiresAfterTheWindow() {
        let clock = TestClock(epoch)
        let policy = ExpirationPolicy(rule: .interval(60), now: { clock.now })

        XCTAssertTrue(policy.isValid(createdAt: epoch))
        clock.now = epoch.addingTimeInterval(59)
        XCTAssertTrue(policy.isValid(createdAt: epoch))
        clock.now = epoch.addingTimeInterval(61)
        XCTAssertFalse(policy.isValid(createdAt: epoch))
    }

    func testFixedCutoffIgnoresWriteTime() {
        let clock = TestClock(epoch)
        let cutoff = epoch.addingTimeInterval(100)
        let policy = ExpirationPolicy(rule: .at(cutoff), now: { clock.now })

        XCTAssertTrue(policy.isValid(createdAt: epoch.addingTimeInterval(-10_000)))
        clock.now = cutoff.addingTimeInterval(1)
        XCTAssertFalse(policy.isValid(createdAt: epoch))
    }

    func testWeekdayRuleUsesTheGivenCalendar() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!

        // 1970-01-01 was a Thursday; the next Monday begins 1970-01-05.
        let created = Date(timeIntervalSince1970: 0)
        let clock = TestClock(created)
        let policy = ExpirationPolicy(rule: .nextOccurrence(of: .monday),
                                      calendar: calendar,
                                      now: { clock.now })

        XCTAssertTrue(policy.isValid(createdAt: created))
        clock.now = Date(timeIntervalSince1970: 4 * 86_400 + 1)
        XCTAssertFalse(policy.isValid(createdAt: created))
    }

    func testInvalidHourIsTreatedAsExpired() {
        let policy = ExpirationPolicy(rule: .nextHour(99), now: { self.epoch })
        XCTAssertFalse(policy.isValid(createdAt: epoch))
    }
}

final class StoredTests: XCTestCase {

    func testRoundTrip() {
        let storage = Stored<String>("greeting", store: InMemoryStore())
        XCTAssertNil(storage.wrappedValue)

        storage.wrappedValue = "hej"
        XCTAssertEqual(storage.wrappedValue, "hej")

        storage.wrappedValue = nil
        XCTAssertNil(storage.wrappedValue)
    }

    func testExpiredValueIsRemovedAndPublishesNil() {
        let epoch = Date(timeIntervalSince1970: 1_000_000)
        let clock = TestClock(epoch)
        let store = InMemoryStore()
        let storage = Stored<String>(
            "token",
            store: store,
            policy: ExpirationPolicy(rule: .interval(60), now: { clock.now })
        )

        storage.wrappedValue = "abc"
        XCTAssertEqual(storage.wrappedValue, "abc")

        var published: [String?] = []
        let cancellable = storage.projectedValue.publisher.sink { published.append($0) }
        defer { cancellable.cancel() }

        clock.now = epoch.addingTimeInterval(120)

        XCTAssertNil(storage.wrappedValue)
        XCTAssertEqual(published.last ?? "unset", String?.none)
        XCTAssertNil(try? store.read("token"))
    }

    func testWrappersShareAPublisher() {
        let store = InMemoryStore()
        let a = Stored<Int>("counter", store: store)
        let b = Stored<Int>("counter", store: store)

        var seen: [Int?] = []
        let cancellable = b.projectedValue.publisher.sink { seen.append($0) }
        defer { cancellable.cancel() }

        a.wrappedValue = 42

        XCTAssertEqual(b.wrappedValue, 42)
        XCTAssertEqual(seen.last, 42)
    }

    func testInstanceStoresAreIsolated() {
        let a = Stored<Int>("counter", store: InMemoryStore())
        let b = Stored<Int>("counter", store: InMemoryStore())

        a.wrappedValue = 1
        XCTAssertNil(b.wrappedValue)
    }
}

final class StoredWithDefaultTests: XCTestCase {

    func testDefaultIsNotWritten() {
        let store = InMemoryStore()
        let storage = StoredWithDefault<Int>("retries", defaultValue: 3, store: store)

        XCTAssertEqual(storage.wrappedValue, 3)
        XCTAssertNil(try? store.read("retries"))

        storage.wrappedValue = 5
        XCTAssertEqual(storage.wrappedValue, 5)
        XCTAssertNotNil(try? store.read("retries"))
    }
}
