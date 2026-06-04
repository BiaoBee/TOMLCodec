//
//  LocalDate.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation

extension TOML {
    /// A TOML local date without a time or offset.
    ///
    /// This type stores parsed components. It does not validate calendar dates.
    /// The TOML parser validates source text before constructing a value.
    struct LocalDate: Equatable, Hashable, Sendable {
        /// The four-digit year.
        let year: Int

        /// The month of the year.
        let month: Int

        /// The day of the month.
        let day: Int

        init(year: Int, month: Int, day: Int) {
            self.year = year
            self.month = month
            self.day = day
        }

        /// Creates a local date from an absolute instant interpreted by a calendar.
        init(_ date: Date, calendar: Calendar) {
            self.init(
                year: calendar.component(.year, from: date),
                month: calendar.component(.month, from: date),
                day: calendar.component(.day, from: date)
            )
        }

        /// The Foundation representation of this local date.
        var dateComponents: DateComponents {
            DateComponents(year: year, month: month, day: day)
        }
    }
}
