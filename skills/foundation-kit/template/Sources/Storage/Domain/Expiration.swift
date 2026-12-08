//
//  Expiration.swift
//  Storage
//

import Foundation

/// Weekday, matching `Calendar`'s weekday numbering (1 = Sunday, Gregorian).
public enum Weekday: Int, Sendable {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday
}

/// When a stored value stops being valid.
public enum ExpirationRule: Sendable {

    /// Never expires.
    case never

    /// Valid for this many seconds after the write.
    case interval(TimeInterval)

    /// Valid until a fixed date, regardless of write time.
    case at(Date)

    /// Valid until 00:00 on the next occurrence of this weekday.
    case nextOccurrence(of: Weekday)

    /// Valid until the next occurrence of this hour (0...23).
    case nextHour(Int)
}

/// Evaluates an ``ExpirationRule``.
///
/// Calendar and clock are parameters, so results do not depend on the device
/// locale, time zone, or wall clock. Returns `false` when a cutoff cannot be
/// computed.
public struct ExpirationPolicy: Sendable {

    public var rule: ExpirationRule
    public var calendar: Calendar
    public var now: @Sendable () -> Date

    public init(rule: ExpirationRule,
                calendar: Calendar = .autoupdatingCurrent,
                now: @escaping @Sendable () -> Date = { Date() }) {
        self.rule = rule
        self.calendar = calendar
        self.now = now
    }

    /// `true` while a value written at `createdAt` is still valid.
    public func isValid(createdAt: Date) -> Bool {
        let current = now()
        switch rule {
        case .never:
            return true

        case .interval(let seconds):
            return current < createdAt.addingTimeInterval(seconds)

        case .at(let cutoff):
            return current < cutoff

        case .nextOccurrence(let weekday):
            guard let cutoff = calendar.nextDate(
                after: createdAt,
                matching: DateComponents(hour: 0, minute: 0, second: 0, weekday: weekday.rawValue),
                matchingPolicy: .nextTime
            ) else { return false }
            return current < cutoff

        case .nextHour(let hour):
            guard (0...23).contains(hour),
                  let cutoff = calendar.nextDate(
                    after: createdAt,
                    matching: DateComponents(hour: hour, minute: 0, second: 0),
                    matchingPolicy: .nextTime
                  ) else { return false }
            return current < cutoff
        }
    }
}
