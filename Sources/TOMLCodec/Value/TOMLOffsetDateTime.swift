//
//  TOMLOffsetDateTime.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation

/// A TOML date-time with an explicit UTC offset.
///
/// This type stores parsed components. It does not validate the components or
/// offset. The TOML parser validates source text before constructing a value.
public struct TOMLOffsetDateTime: Equatable, Hashable, Sendable {
    /// The calendar date expressed at the parsed offset.
    public let localDate: TOMLLocalDate

    /// The clock time expressed at the parsed offset.
    public let localTime: TOMLLocalTime

    /// The signed UTC offset in minutes.
    ///
    /// For example, `-05:30` is represented as `-330`.
    public let offsetMinutes: Int

    init(localDate: TOMLLocalDate, localTime: TOMLLocalTime, offsetMinutes: Int) {
        self.localDate = localDate
        self.localTime = localTime
        self.offsetMinutes = offsetMinutes
    }

    /// Creates an offset date-time from an absolute instant and a fixed UTC
    /// offset.
    init?(_ date: Date, offsetMinutes: Int) {
        // The magnitude limit rejects instants that have no meaningful calendar date.
        guard TOMLConstants.validOffsetMinutes.contains(offsetMinutes),
            abs(date.timeIntervalSince1970) < TOMLConstants.maximumEpochSeconds,
            let localDate = TOMLGregorianDateFormatter.utcCalendar.date(
                byAdding: .minute, value: offsetMinutes, to: date),
            let fields = TOMLGregorianDateFormatter.components(from: localDate),
            let year = fields.year, let month = fields.month, let day = fields.day,
            let hour = fields.hour, let minute = fields.minute,
            let second = fields.second, let nanosecond = fields.nanosecond
        else {
            return nil
        }
        self.init(
            localDate: TOMLLocalDate(year: year, month: month, day: day),
            localTime: TOMLLocalTime(
                hour: hour, minute: minute, second: second, nanosecond: nanosecond),
            offsetMinutes: offsetMinutes
        )
    }

    /// The absolute instant represented by this offset date-time.
    ///
    /// The value is `nil` if Foundation cannot construct an instant from the
    /// components.
    public var date: Date? {
        TOMLLocalDateTime(date: localDate, time: localTime)
            .date(offsetMinutes: offsetMinutes)
    }
}
