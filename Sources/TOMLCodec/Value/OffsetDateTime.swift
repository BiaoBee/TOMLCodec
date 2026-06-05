//
//  OffsetDateTime.swift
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

    public init(localDate: TOMLLocalDate, localTime: TOMLLocalTime, offsetMinutes: Int) {
        self.localDate = localDate
        self.localTime = localTime
        self.offsetMinutes = offsetMinutes
    }

    /// Creates an offset date-time from an absolute instant and a fixed UTC
    /// offset.
    public init?(_ date: Date, offsetMinutes: Int) {
        var calendar = Calendar(identifier: .gregorian)
        let (offsetSeconds, overflow) = offsetMinutes.multipliedReportingOverflow(by: 60)
        guard !overflow, let timeZone = TimeZone(secondsFromGMT: offsetSeconds) else {
            return nil
        }
        calendar.timeZone = timeZone
        self.init(
            localDate: TOMLLocalDate(date, calendar: calendar),
            localTime: TOMLLocalTime(date, calendar: calendar),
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
