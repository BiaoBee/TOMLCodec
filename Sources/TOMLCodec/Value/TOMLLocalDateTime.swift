//
//  TOMLLocalDateTime.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation

/// A TOML local date-time without an offset.
///
/// This type combines parsed components. It does not perform additional
/// validation.
public struct TOMLLocalDateTime: Equatable, Hashable, Sendable {
    /// The local calendar date.
    public let date: TOMLLocalDate

    /// The local clock time.
    public let time: TOMLLocalTime

    init(date: TOMLLocalDate, time: TOMLLocalTime) {
        self.date = date
        self.time = time
    }

    /// Creates a local date-time from an absolute instant interpreted by a
    /// calendar.
    init(_ date: Date, calendar: Calendar) {
        self.init(
            date: TOMLLocalDate(date, calendar: calendar),
            time: TOMLLocalTime(date, calendar: calendar)
        )
    }

    /// The Foundation representation of this local date-time.
    public var dateComponents: DateComponents {
        DateComponents(
            year: date.year,
            month: date.month,
            day: date.day,
            hour: time.hour,
            minute: time.minute,
            second: time.second,
            nanosecond: time.nanosecond
        )
    }

    /// Resolves this local date-time using a calendar and its time zone.
    ///
    /// The value is `nil` if Foundation cannot construct an instant from the
    /// components.
    public func date(calendar: Calendar) -> Date? {
        calendar.date(from: dateComponents)
    }

    /// Resolves this local date-time using a fixed UTC offset.
    ///
    /// Gregorian rules apply to every year. The value is `nil` if the offset is
    /// outside -23:59 to +23:59.
    public func date(offsetMinutes: Int) -> Date? {
        guard TOMLConstants.validOffsetMinutes.contains(offsetMinutes) else {
            return nil
        }
        guard let utc = TOMLGregorianDateFormatter.date(from: dateComponents) else {
            return nil
        }
        // Date cannot store a leap second, so it counts as the following second.
        let correction = DateComponents(
            minute: -offsetMinutes,
            second: time.second == 60 ? 1 : 0,
            nanosecond: time.nanosecond
        )
        return TOMLGregorianDateFormatter.utcCalendar.date(byAdding: correction, to: utc)
    }
}
