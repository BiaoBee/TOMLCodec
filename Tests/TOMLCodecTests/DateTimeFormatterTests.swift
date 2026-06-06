//
//  DateTimeFormatterTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Testing

@testable import TOMLCodec

@Suite("TOML date-time formatter tests")
struct DateTimeFormatterTests {
    @Test("Parse date-time types")
    func parseDateTimeTypes() throws {
        let offsetDateTime = try #require(
            offsetDateTime(
                try TOMLDateTimeFormatter.parse("1979-05-27T00:32:00.999999-07:00")
            )
        )
        let localDateTime = try #require(
            localDateTime(try TOMLDateTimeFormatter.parse("1979-05-27T07:32:00.5"))
        )
        let localDate = try #require(
            localDate(try TOMLDateTimeFormatter.parse("1979-05-27"))
        )
        let localTime = try #require(
            localTime(try TOMLDateTimeFormatter.parse("07:32:00"))
        )

        #expect(offsetDateTime.offsetMinutes == -420)
        #expect(offsetDateTime.localTime.nanosecond == 999_999_000)
        #expect(localDateTime.time.nanosecond == 500_000_000)
        #expect(localDate == TOMLLocalDate(year: 1979, month: 5, day: 27))
        #expect(localTime == TOMLLocalTime(hour: 7, minute: 32))
    }

    @Test("Parse TOML 1.1 date-time variants")
    func parseToml11DateTimeVariants() throws {
        let offsetDateTime = try #require(
            offsetDateTime(try TOMLDateTimeFormatter.parse("1979-05-27 07:32z"))
        )
        let localDateTime = try #require(
            localDateTime(try TOMLDateTimeFormatter.parse("1979-05-27t07:32"))
        )
        let localTime = try #require(
            localTime(try TOMLDateTimeFormatter.parse("07:32"))
        )

        #expect(offsetDateTime.offsetMinutes == 0)
        #expect(offsetDateTime.localTime.second == 0)
        #expect(localDateTime.time.second == 0)
        #expect(localTime.second == 0)
    }

    @Test("Truncate fractional seconds to nanoseconds")
    func truncateFractionalSecondsToNanoseconds() throws {
        let localTime = try #require(
            localTime(try TOMLDateTimeFormatter.parse("00:32:00.1234567899"))
        )

        #expect(localTime.nanosecond == 123_456_789)
    }

    @Test("Parse fractional-second precision")
    func parseFractionalSecondPrecision() throws {
        let cases = [
            ("00:00:00.1", 100_000_000, "00:00:00.1"),
            ("00:00:00.000000001", 1, "00:00:00.000000001"),
            ("00:00:00.123456789", 123_456_789, "00:00:00.123456789"),
            ("00:00:00.123456789999", 123_456_789, "00:00:00.123456789"),
            ("00:00:00.500000000", 500_000_000, "00:00:00.5"),
            ("00:00:00.999999000", 999_999_000, "00:00:00.999999"),
        ]

        for (source, nanosecond, canonical) in cases {
            let value = try #require(localTime(try TOMLDateTimeFormatter.parse(source)))
            #expect(value.nanosecond == nanosecond)
            #expect(try TOMLDateTimeFormatter.format(value) == canonical)
        }
    }

    @Test("Format year zero")
    func formatYearZero() throws {
        let localDate = try #require(
            localDate(try TOMLDateTimeFormatter.parse("0000-02-29"))
        )
        let localDateTime = try #require(
            localDateTime(try TOMLDateTimeFormatter.parse("0000-01-01T00:00:00"))
        )
        let offsetDateTime = try #require(
            offsetDateTime(try TOMLDateTimeFormatter.parse("0000-12-31T23:59:59Z"))
        )

        #expect(try TOMLDateTimeFormatter.format(localDate) == "0000-02-29")
        #expect(try TOMLDateTimeFormatter.format(localDateTime) == "0000-01-01T00:00:00")
        #expect(try TOMLDateTimeFormatter.format(offsetDateTime) == "0000-12-31T23:59:59Z")
    }

    @Test("Validate Gregorian leap years")
    func validateGregorianLeapYears() throws {
        let validDates = ["0000-02-29", "2000-02-29", "2024-02-29", "9999-12-31"]
        let invalidDates = ["1900-02-29", "2023-02-29", "9999-02-29"]

        for source in validDates {
            #expect(localDate(try TOMLDateTimeFormatter.parse(source)) != nil)
        }
        for source in invalidDates {
            #expect(throws: TOMLDateTimeFormatError.self) {
                try TOMLDateTimeFormatter.parse(source)
            }
        }
    }

    @Test("Normalize UTC offsets")
    func normalizeUTCOffsets() throws {
        let cases = [
            ("1979-05-27T07:32:00Z", 0, "1979-05-27T07:32:00Z"),
            ("1979-05-27T07:32:00z", 0, "1979-05-27T07:32:00Z"),
            ("1979-05-27T07:32:00+00:00", 0, "1979-05-27T07:32:00Z"),
            ("1979-05-27T07:32:00-00:00", 0, "1979-05-27T07:32:00Z"),
            ("1979-05-27T07:32:00+23:59", 1439, "1979-05-27T07:32:00+23:59"),
            ("1979-05-27T07:32:00-23:59", -1439, "1979-05-27T07:32:00-23:59"),
        ]

        for (source, offsetMinutes, canonical) in cases {
            let value = try #require(
                offsetDateTime(try TOMLDateTimeFormatter.parse(source))
            )
            #expect(value.offsetMinutes == offsetMinutes)
            #expect(try TOMLDateTimeFormatter.format(value) == canonical)
        }
    }

    @Test("Format leap seconds")
    func formatLeapSeconds() throws {
        let localTime = try #require(
            localTime(try TOMLDateTimeFormatter.parse("23:59:60.5"))
        )
        let localDateTime = try #require(
            localDateTime(try TOMLDateTimeFormatter.parse("1990-12-31T23:59:60"))
        )
        let offsetDateTime = try #require(
            offsetDateTime(try TOMLDateTimeFormatter.parse("1990-12-31T15:59:60-08:00"))
        )

        #expect(localTime.second == 60)
        #expect(try TOMLDateTimeFormatter.format(localTime) == "23:59:60.5")
        #expect(try TOMLDateTimeFormatter.format(localDateTime) == "1990-12-31T23:59:60")
        #expect(try TOMLDateTimeFormatter.format(offsetDateTime) == "1990-12-31T15:59:60-08:00")
    }

    @Test("Format canonical TOML text")
    func formatCanonicalTomlText() throws {
        #expect(
            try TOMLDateTimeFormatter.format(TOMLLocalDate(year: 1979, month: 5, day: 27))
                == "1979-05-27"
        )
        #expect(
            try TOMLDateTimeFormatter.format(TOMLLocalDate(year: 0, month: 1, day: 1))
                == "0000-01-01"
        )
        #expect(
            try TOMLDateTimeFormatter.format(
                TOMLLocalTime(hour: 0, minute: 32, nanosecond: 500_000_000)
            ) == "00:32:00.5"
        )
        #expect(
            try TOMLDateTimeFormatter.format(
                TOMLLocalDateTime(
                    date: TOMLLocalDate(year: 1979, month: 5, day: 27),
                    time: TOMLLocalTime(hour: 7, minute: 32)
                )
            ) == "1979-05-27T07:32:00"
        )
        #expect(
            try TOMLDateTimeFormatter.format(
                TOMLOffsetDateTime(
                    localDate: TOMLLocalDate(year: 1979, month: 5, day: 27),
                    localTime: TOMLLocalTime(hour: 0, minute: 32, nanosecond: 999_999_000),
                    offsetMinutes: -7 * 60
                )
            ) == "1979-05-27T00:32:00.999999-07:00"
        )
        #expect(
            try TOMLDateTimeFormatter.format(
                TOMLOffsetDateTime(
                    localDate: TOMLLocalDate(year: 1979, month: 5, day: 27),
                    localTime: TOMLLocalTime(hour: 7, minute: 32),
                    offsetMinutes: 0
                )
            ) == "1979-05-27T07:32:00Z"
        )
    }

    @Test("Round-trip date-time values")
    func roundTripDateTimeValues() throws {
        let values: [TOMLDateTimeFormatter.Value] = [
            .localDate(TOMLLocalDate(year: 2024, month: 2, day: 29)),
            .localTime(TOMLLocalTime(hour: 23, minute: 59, second: 59, nanosecond: 123_456_789)),
            .localDateTime(
                TOMLLocalDateTime(
                    date: TOMLLocalDate(year: 2026, month: 5, day: 31),
                    time: TOMLLocalTime(hour: 7, minute: 32)
                )
            ),
            .offsetDateTime(
                TOMLOffsetDateTime(
                    localDate: TOMLLocalDate(year: 1979, month: 5, day: 27),
                    localTime: TOMLLocalTime(hour: 0, minute: 32),
                    offsetMinutes: 5 * 60 + 30
                )
            ),
        ]

        for value in values {
            let formatted: String
            switch value {
            case .localDate(let value):
                formatted = try TOMLDateTimeFormatter.format(value)
            case .localTime(let value):
                formatted = try TOMLDateTimeFormatter.format(value)
            case .localDateTime(let value):
                formatted = try TOMLDateTimeFormatter.format(value)
            case .offsetDateTime(let value):
                formatted = try TOMLDateTimeFormatter.format(value)
            }
            #expect(try TOMLDateTimeFormatter.parse(formatted) == value)
        }
    }

    @Test("Reject invalid date-time literals")
    func rejectInvalidDateTimeLiterals() {
        let values = [
            "",
            "000-01-01",
            "00000-01-01",
            "2026-02-29",
            "2024-02-30",
            "2024-00-01",
            "2024-01-00",
            "2024-01-01X00:00:00",
            "2024-01-01T0:00:00",
            "2024-01-01T00:0:00",
            "1979-05-27T24:00:00Z",
            "1979-05-27T07:60:00Z",
            "1979-05-27T07:32:61Z",
            "1979-05-27T07:32:00.",
            "1979-05-27T07:32:00+0:00",
            "1979-05-27T07:32:00+00:0",
            "1979-05-27T07:32:00+24:00",
            "1979-05-27T07:32:00+00:60",
            "1979-05-27T07:32:00Z trailing",
            "07:32.5",
            "０7:32:00",
        ]

        for value in values {
            #expect(throws: TOMLDateTimeFormatError.self) {
                try TOMLDateTimeFormatter.parse(value)
            }
        }
    }

    @Test("Reject invalid constructed date-time values")
    func rejectInvalidConstructedDateTimeValues() {
        #expect(throws: TOMLDateTimeFormatError.self) {
            try TOMLDateTimeFormatter.format(TOMLLocalDate(year: -1, month: 1, day: 1))
        }
        #expect(throws: TOMLDateTimeFormatError.self) {
            try TOMLDateTimeFormatter.format(TOMLLocalDate(year: 10_000, month: 1, day: 1))
        }
        #expect(throws: TOMLDateTimeFormatError.self) {
            try TOMLDateTimeFormatter.format(TOMLLocalDate(year: 2026, month: 2, day: 29))
        }
        #expect(throws: TOMLDateTimeFormatError.self) {
            try TOMLDateTimeFormatter.format(TOMLLocalTime(hour: 24, minute: 0))
        }
        #expect(throws: TOMLDateTimeFormatError.self) {
            try TOMLDateTimeFormatter.format(
                TOMLLocalTime(hour: 0, minute: 0, nanosecond: 1_000_000_000)
            )
        }
        #expect(throws: TOMLDateTimeFormatError.self) {
            try TOMLDateTimeFormatter.format(
                TOMLOffsetDateTime(
                    localDate: TOMLLocalDate(year: 1979, month: 5, day: 27),
                    localTime: TOMLLocalTime(hour: 7, minute: 32),
                    offsetMinutes: 24 * 60
                )
            )
        }
    }

    private func localDate(_ value: TOMLDateTimeFormatter.Value) -> TOMLLocalDate? {
        guard case .localDate(let value) = value else {
            return nil
        }
        return value
    }

    private func localTime(_ value: TOMLDateTimeFormatter.Value) -> TOMLLocalTime? {
        guard case .localTime(let value) = value else {
            return nil
        }
        return value
    }

    private func localDateTime(_ value: TOMLDateTimeFormatter.Value) -> TOMLLocalDateTime? {
        guard case .localDateTime(let value) = value else {
            return nil
        }
        return value
    }

    private func offsetDateTime(_ value: TOMLDateTimeFormatter.Value) -> TOMLOffsetDateTime? {
        guard case .offsetDateTime(let value) = value else {
            return nil
        }
        return value
    }
}
