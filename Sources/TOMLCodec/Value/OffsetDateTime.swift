//
//  OffsetDateTime.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation

extension TOML {
    /// A TOML date-time with an explicit UTC offset.
    ///
    /// This type stores parsed components. It does not validate the components or
    /// offset. The TOML parser validates source text before constructing a value.
    struct OffsetDateTime: Equatable, Hashable, Sendable {
        /// The calendar date expressed at the parsed offset.
        let localDate: LocalDate

        /// The clock time expressed at the parsed offset.
        let localTime: LocalTime

        /// The signed UTC offset in minutes.
        ///
        /// For example, `-05:30` is represented as `-330`.
        let offsetMinutes: Int

        init(localDate: LocalDate, localTime: LocalTime, offsetMinutes: Int) {
            self.localDate = localDate
            self.localTime = localTime
            self.offsetMinutes = offsetMinutes
        }

        /// Creates an offset date-time from an absolute instant and a fixed UTC
        /// offset.
        init?(_ date: Date, offsetMinutes: Int) {
            var calendar = Calendar(identifier: .gregorian)
            let (offsetSeconds, overflow) = offsetMinutes.multipliedReportingOverflow(by: 60)
            guard !overflow, let timeZone = TimeZone(secondsFromGMT: offsetSeconds) else {
                return nil
            }
            calendar.timeZone = timeZone
            self.init(
                localDate: LocalDate(date, calendar: calendar),
                localTime: LocalTime(date, calendar: calendar),
                offsetMinutes: offsetMinutes
            )
        }

        /// The absolute instant represented by this offset date-time.
        ///
        /// The value is `nil` if Foundation cannot construct an instant from the
        /// components.
        var date: Date? {
            LocalDateTime(date: localDate, time: localTime)
                .date(offsetMinutes: offsetMinutes)
        }
    }
}
