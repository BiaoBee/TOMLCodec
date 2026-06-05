//
//  LocalTime.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation

/// A TOML local time without a date or offset.
///
/// This type stores parsed components. It does not validate component
/// ranges. The TOML parser validates source text before constructing a value.
public struct TOMLLocalTime: Equatable, Hashable, Sendable {
    /// The hour of the day.
    public let hour: Int

    /// The minute of the hour.
    public let minute: Int

    /// The second of the minute.
    public let second: Int

    /// The fractional second, truncated to nanosecond precision.
    public let nanosecond: Int

    public init(hour: Int, minute: Int, second: Int = 0, nanosecond: Int = 0) {
        self.hour = hour
        self.minute = minute
        self.second = second
        self.nanosecond = nanosecond
    }

    /// Creates a local time from an absolute instant interpreted by a calendar.
    public init(_ date: Date, calendar: Calendar) {
        self.init(
            hour: calendar.component(.hour, from: date),
            minute: calendar.component(.minute, from: date),
            second: calendar.component(.second, from: date),
            nanosecond: calendar.component(.nanosecond, from: date)
        )
    }

    /// The Foundation representation of this local time.
    public var dateComponents: DateComponents {
        DateComponents(hour: hour, minute: minute, second: second, nanosecond: nanosecond)
    }
}
