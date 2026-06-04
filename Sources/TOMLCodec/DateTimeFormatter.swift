//
//  DateTimeFormatter.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation

extension TOML {
    /// An error encountered while parsing or formatting a TOML date-time value.
    enum DateTimeFormatError: Error, Equatable, CustomStringConvertible {
        /// The date-time value does not follow the TOML date-time rules.
        case invalid(String)

        /// A human-readable explanation of the failure.
        var description: String {
            switch self {
            case .invalid(let reason):
                return reason
            }
        }
    }

    /// Parses and formats TOML 1.1 date-time values.
    ///
    /// Parsing accepts the four TOML date-time forms and their permitted
    /// spelling variants. Formatting emits canonical TOML text with explicit
    /// seconds, `T` as the date-time delimiter, `Z` for UTC, and trimmed
    /// fractional trailing zeroes.
    ///
    /// Foundation renders the calendar fields using a Gregorian UTC calendar
    /// and POSIX locale. Fractional nanoseconds and offsets are appended
    /// separately because they must preserve TOML semantics exactly.
    enum DateTimeFormatter {
        /// A parsed TOML date-time value.
        enum Value: Equatable, Sendable {
            case localDate(LocalDate)
            case localTime(LocalTime)
            case localDateTime(LocalDateTime)
            case offsetDateTime(OffsetDateTime)
        }

        /// Parses a complete TOML date-time literal.
        ///
        /// - Parameter source: A TOML offset date-time, local date-time, local
        ///   date, or local time literal.
        /// - Returns: The corresponding semantic TOML date-time value.
        /// - Throws: A ``TOML/DateTimeFormatError`` if the literal is invalid.
        static func parse(_ source: String) throws -> Value {
            var parser = DateTimeParser(source)
            return try parser.parse()
        }

        /// Formats a local date as canonical TOML text.
        static func format(_ value: LocalDate) throws -> String {
            try validate(value)
            return try render(
                value.dateComponents,
                format: "uuuu-MM-dd"
            )
        }

        /// Formats a local time as canonical TOML text.
        static func format(_ value: LocalTime) throws -> String {
            try validate(value)
            var components = value.dateComponents
            components.year = 2000
            components.month = 1
            components.day = 1
            components.nanosecond = 0
            var result = try render(
                components,
                format: value.second == 60 ? "HH:mm:'60'" : "HH:mm:ss"
            )
            if value.nanosecond != 0 {
                result += ".\(fractionalDigits(value.nanosecond))"
            }
            return result
        }

        /// Formats a local date-time as canonical TOML text.
        static func format(_ value: LocalDateTime) throws -> String {
            try validate(value.date)
            try validate(value.time)
            var components = value.dateComponents
            components.nanosecond = 0
            var result = try render(
                components,
                format: value.time.second == 60
                    ? "uuuu-MM-dd'T'HH:mm:'60'" : "uuuu-MM-dd'T'HH:mm:ss"
            )
            if value.time.nanosecond != 0 {
                result += ".\(fractionalDigits(value.time.nanosecond))"
            }
            return result
        }

        /// Formats an offset date-time as canonical TOML text.
        static func format(_ value: OffsetDateTime) throws -> String {
            try validate(offsetMinutes: value.offsetMinutes)
            return
                "\(try format(value.localDate))T\(try format(value.localTime))\(formatOffset(value.offsetMinutes))"
        }

        private static func validate(_ value: LocalDate) throws {
            guard (0...9999).contains(value.year) else {
                throw DateTimeFormatError.invalid("year must contain four digits")
            }
            guard (1...12).contains(value.month) else {
                throw DateTimeFormatError.invalid("month must be between 1 and 12")
            }
            guard (1...daysInMonth(value.month, year: value.year)).contains(value.day) else {
                throw DateTimeFormatError.invalid("day is invalid for the month")
            }
        }

        private static func validate(_ value: LocalTime) throws {
            guard (0...23).contains(value.hour) else {
                throw DateTimeFormatError.invalid("hour must be between 0 and 23")
            }
            guard (0...59).contains(value.minute) else {
                throw DateTimeFormatError.invalid("minute must be between 0 and 59")
            }
            guard (0...60).contains(value.second) else {
                throw DateTimeFormatError.invalid("second must be between 0 and 60")
            }
            guard (0...999_999_999).contains(value.nanosecond) else {
                throw DateTimeFormatError.invalid("nanosecond must be between 0 and 999999999")
            }
        }

        private static func validate(offsetMinutes: Int) throws {
            guard (-1439...1439).contains(offsetMinutes) else {
                throw DateTimeFormatError.invalid("offset must be between -23:59 and +23:59")
            }
        }

        private static func daysInMonth(_ month: Int, year: Int) -> Int {
            switch month {
            case 2:
                return isLeapYear(year) ? 29 : 28
            case 4, 6, 9, 11:
                return 30
            default:
                return 31
            }
        }

        private static func isLeapYear(_ year: Int) -> Bool {
            year.isMultiple(of: 4) && (!year.isMultiple(of: 100) || year.isMultiple(of: 400))
        }

        private static func render(
            _ components: DateComponents,
            format: String
        ) throws -> String {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(secondsFromGMT: 0)!
            var components = components
            // Foundation uses era 0, year 1 for the RFC 3339 extended year 0000.
            if components.year == 0 {
                components.era = 0
                components.year = 1
            }
            // Date cannot store leap seconds; the formatter pattern emits the
            // preserved lexical second after the remaining fields are rendered.
            if components.second == 60 {
                components.second = 59
            }
            guard let date = calendar.date(from: components) else {
                throw DateTimeFormatError.invalid("date-time components cannot be represented")
            }
            let formatter = Foundation.DateFormatter()
            formatter.calendar = calendar
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = calendar.timeZone
            formatter.dateFormat = format
            return formatter.string(from: date)
        }

        private static func twoDigits(_ value: Int) -> String {
            String(format: "%02d", value)
        }

        private static func fractionalDigits(_ nanosecond: Int) -> String {
            String(format: "%09d", nanosecond)
                .replacingOccurrences(of: "0+$", with: "", options: .regularExpression)
        }

        private static func formatOffset(_ offsetMinutes: Int) -> String {
            guard offsetMinutes != 0 else {
                return "Z"
            }
            let sign = offsetMinutes < 0 ? "-" : "+"
            let absoluteMinutes = abs(offsetMinutes)
            return "\(sign)\(twoDigits(absoluteMinutes / 60)):\(twoDigits(absoluteMinutes % 60))"
        }
    }
}

/// Parses the ASCII lexical structure of a TOML date-time literal.
///
/// Calendar rendering remains in ``TOML/DateTimeFormatter`` so this cursor only
/// owns TOML token recognition and fractional-second truncation.
private struct DateTimeParser {
    private let characters: [Character]
    private var index = 0

    init(_ source: String) {
        characters = Array(source)
    }

    mutating func parse() throws -> TOML.DateTimeFormatter.Value {
        guard !characters.isEmpty else {
            throw TOML.DateTimeFormatError.invalid("date-time literal must not be empty")
        }

        let value: TOML.DateTimeFormatter.Value
        if isDatePrefix {
            let date = try parseDate()
            if isAtEnd {
                value = .localDate(date)
            } else {
                try consumeDateTimeSeparator()
                let time = try parseTime()
                if isAtEnd {
                    value = .localDateTime(TOML.LocalDateTime(date: date, time: time))
                } else {
                    value = .offsetDateTime(
                        TOML.OffsetDateTime(
                            localDate: date,
                            localTime: time,
                            offsetMinutes: try parseOffset()
                        )
                    )
                }
            }
        } else {
            value = .localTime(try parseTime())
        }

        guard isAtEnd else {
            throw TOML.DateTimeFormatError.invalid("unexpected trailing characters")
        }
        return value
    }

    private var isAtEnd: Bool {
        index == characters.count
    }

    private var isDatePrefix: Bool {
        characters.count >= 10
            && characters[4] == "-"
            && characters[7] == "-"
    }

    private mutating func parseDate() throws -> TOML.LocalDate {
        let year = try parseDigits(count: 4, name: "year")
        try consume("-")
        let month = try parseDigits(count: 2, name: "month")
        try consume("-")
        let day = try parseDigits(count: 2, name: "day")
        let date = TOML.LocalDate(year: year, month: month, day: day)
        _ = try TOML.DateTimeFormatter.format(date)
        return date
    }

    private mutating func parseTime() throws -> TOML.LocalTime {
        let hour = try parseDigits(count: 2, name: "hour")
        try consume(":")
        let minute = try parseDigits(count: 2, name: "minute")
        var second = 0
        var nanosecond = 0
        if consumeIfPresent(":") {
            second = try parseDigits(count: 2, name: "second")
            if consumeIfPresent(".") {
                nanosecond = try parseFraction()
            }
        }
        let time = TOML.LocalTime(
            hour: hour,
            minute: minute,
            second: second,
            nanosecond: nanosecond
        )
        _ = try TOML.DateTimeFormatter.format(time)
        return time
    }

    private mutating func parseOffset() throws -> Int {
        if consumeIfPresent("Z") || consumeIfPresent("z") {
            return 0
        }
        let sign: Int
        if consumeIfPresent("+") {
            sign = 1
        } else if consumeIfPresent("-") {
            sign = -1
        } else {
            throw TOML.DateTimeFormatError.invalid("expected UTC offset")
        }
        let hours = try parseDigits(count: 2, name: "offset hour")
        try consume(":")
        let minutes = try parseDigits(count: 2, name: "offset minute")
        guard (0...23).contains(hours), (0...59).contains(minutes) else {
            throw TOML.DateTimeFormatError.invalid("offset must be between -23:59 and +23:59")
        }
        return sign * (hours * 60 + minutes)
    }

    private mutating func parseFraction() throws -> Int {
        var digits = 0
        var nanosecond = 0
        while let character = current, let digit = asciiDigit(character) {
            if digits < 9 {
                nanosecond = nanosecond * 10 + digit
            }
            digits += 1
            index += 1
        }
        guard digits > 0 else {
            throw TOML.DateTimeFormatError.invalid("fractional second requires at least one digit")
        }
        if digits < 9 {
            for _ in digits..<9 {
                nanosecond *= 10
            }
        }
        return nanosecond
    }

    private mutating func consumeDateTimeSeparator() throws {
        guard consumeIfPresent("T") || consumeIfPresent("t") || consumeIfPresent(" ") else {
            throw TOML.DateTimeFormatError.invalid("expected date-time separator")
        }
    }

    private mutating func parseDigits(count: Int, name: String) throws -> Int {
        var value = 0
        for _ in 0..<count {
            guard let character = current, let digit = asciiDigit(character) else {
                throw TOML.DateTimeFormatError.invalid("\(name) requires \(count) digits")
            }
            value = value * 10 + digit
            index += 1
        }
        return value
    }

    private mutating func consume(_ expected: Character) throws {
        guard consumeIfPresent(expected) else {
            throw TOML.DateTimeFormatError.invalid("expected '\(expected)'")
        }
    }

    private mutating func consumeIfPresent(_ expected: Character) -> Bool {
        guard current == expected else {
            return false
        }
        index += 1
        return true
    }

    private var current: Character? {
        guard index < characters.count else {
            return nil
        }
        return characters[index]
    }

    private func asciiDigit(_ character: Character) -> Int? {
        guard let asciiValue = character.asciiValue, (48...57).contains(asciiValue) else {
            return nil
        }
        return Int(asciiValue - 48)
    }
}
