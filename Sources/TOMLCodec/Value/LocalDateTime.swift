//
//  LocalDateTime.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation

extension TOML {
    /// A TOML local date-time without an offset.
    ///
    /// This type combines parsed components. It does not perform additional
    /// validation.
    struct LocalDateTime: Equatable, Hashable, Sendable {
        /// The local calendar date.
        let date: LocalDate

        /// The local clock time.
        let time: LocalTime

        init(date: LocalDate, time: LocalTime) {
            self.date = date
            self.time = time
        }

        /// Creates a local date-time from an absolute instant interpreted by a
        /// calendar.
        init(_ date: Date, calendar: Calendar) {
            self.init(
                date: LocalDate(date, calendar: calendar),
                time: LocalTime(date, calendar: calendar)
            )
        }

        /// The Foundation representation of this local date-time.
        var dateComponents: DateComponents {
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
        func date(calendar: Calendar) -> Date? {
            calendar.date(from: dateComponents)
        }

        /// Resolves this local date-time using a fixed UTC offset.
        ///
        /// The value is `nil` if Foundation does not support the requested offset
        /// or cannot construct an instant from the components.
        func date(offsetMinutes: Int) -> Date? {
            var calendar = Calendar(identifier: .gregorian)
            let (offsetSeconds, overflow) = offsetMinutes.multipliedReportingOverflow(by: 60)
            guard !overflow, let timeZone = TimeZone(secondsFromGMT: offsetSeconds) else {
                return nil
            }
            calendar.timeZone = timeZone
            return date(calendar: calendar)
        }
    }
}
