//
//  TOMLGregorianDateFormatter.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation

/// A UTC date formatter that applies Gregorian rules to every year.
///
/// TOML dates follow RFC 3339. Foundation's Gregorian calendar uses Julian rules
/// before October 1582 unless the formatter's start date is moved back.
struct TOMLGregorianDateFormatter {
    /// A UTC calendar for offsets and time fields.
    ///
    /// Use the formatter for year, month, and day, which this calendar gets wrong
    /// before October 1582.
    static let utcCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private let formatter = Foundation.DateFormatter()

    init(format: String) {
        formatter.calendar = Self.utcCalendar
        formatter.locale = Locale(identifier: TOMLConstants.dateLocaleIdentifier)
        formatter.timeZone = Self.utcCalendar.timeZone
        formatter.gregorianStartDate = TOMLConstants.gregorianStartDate
        formatter.dateFormat = format
    }

    /// The instant of the given UTC date and time fields.
    ///
    /// Missing time fields are zero, and nanoseconds are ignored. `Date` cannot
    /// store a leap second, so second 60 gives the instant of second 59.
    static func date(from components: DateComponents) -> Date? {
        // Calendar agrees with the formatter after 1582 and is far faster.
        if let year = components.year, year > 1582 {
            var wholeSeconds = components
            wholeSeconds.second = min(components.second ?? 0, 59)
            wholeSeconds.nanosecond = 0
            return utcCalendar.date(from: wholeSeconds)
        }
        let text = String(
            format: "%04d-%02d-%02d %02d:%02d:%02d",
            components.year ?? 0, components.month ?? 0, components.day ?? 0,
            components.hour ?? 0, components.minute ?? 0, min(components.second ?? 0, 59))
        return Self(format: "uuuu-MM-dd HH:mm:ss").date(from: text)
    }

    /// The UTC date and time fields of an instant.
    static func components(from date: Date) -> DateComponents? {
        // Formatting the start of the day avoids rounding into the next day.
        let fields = Self(format: "uuuu MM dd")
            .string(from: utcCalendar.startOfDay(for: date))
            .split(separator: " ")
            .compactMap { Int($0) }
        guard fields.count == 3 else {
            return nil
        }
        var components = utcCalendar.dateComponents(
            [.hour, .minute, .second, .nanosecond], from: date)
        components.year = fields[0]
        components.month = fields[1]
        components.day = fields[2]
        return components
    }

    func string(from date: Date) -> String {
        formatter.string(from: date)
    }

    func date(from string: String) -> Date? {
        formatter.date(from: string)
    }
}
