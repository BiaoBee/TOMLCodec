//
//  DateTimeFormatterTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Testing

@testable import TOMLCodec

@Suite struct DateTimeFormatterTests {
    @Test func dateTimeFormatterParsesEachTomlDateTimeType() throws {
        let offsetDateTime = try #require(
            offsetDateTime(
                try TOML.DateTimeFormatter.parse("1979-05-27T00:32:00.999999-07:00")
            )
        )
        let localDateTime = try #require(
            localDateTime(try TOML.DateTimeFormatter.parse("1979-05-27T07:32:00.5"))
        )
        let localDate = try #require(
            localDate(try TOML.DateTimeFormatter.parse("1979-05-27"))
        )
        let localTime = try #require(
            localTime(try TOML.DateTimeFormatter.parse("07:32:00"))
        )

        #expect(offsetDateTime.offsetMinutes == -420)
        #expect(offsetDateTime.localTime.nanosecond == 999_999_000)
        #expect(localDateTime.time.nanosecond == 500_000_000)
        #expect(localDate == TOML.LocalDate(year: 1979, month: 5, day: 27))
        #expect(localTime == TOML.LocalTime(hour: 7, minute: 32))
    }

    @Test func dateTimeFormatterAcceptsTomlElevenVariants() throws {
        let offsetDateTime = try #require(
            offsetDateTime(try TOML.DateTimeFormatter.parse("1979-05-27 07:32z"))
        )
        let localDateTime = try #require(
            localDateTime(try TOML.DateTimeFormatter.parse("1979-05-27t07:32"))
        )
        let localTime = try #require(
            localTime(try TOML.DateTimeFormatter.parse("07:32"))
        )

        #expect(offsetDateTime.offsetMinutes == 0)
        #expect(offsetDateTime.localTime.second == 0)
        #expect(localDateTime.time.second == 0)
        #expect(localTime.second == 0)
    }

    @Test func dateTimeFormatterTruncatesFractionalSecondsToNanoseconds() throws {
        let localTime = try #require(
            localTime(try TOML.DateTimeFormatter.parse("00:32:00.1234567899"))
        )

        #expect(localTime.nanosecond == 123_456_789)
    }

    @Test func dateTimeFormatterParsesFractionalSecondPrecision() throws {
        let cases = [
            ("00:00:00.1", 100_000_000, "00:00:00.1"),
            ("00:00:00.000000001", 1, "00:00:00.000000001"),
            ("00:00:00.123456789", 123_456_789, "00:00:00.123456789"),
            ("00:00:00.123456789999", 123_456_789, "00:00:00.123456789"),
            ("00:00:00.500000000", 500_000_000, "00:00:00.5"),
            ("00:00:00.999999000", 999_999_000, "00:00:00.999999"),
        ]

        for (source, nanosecond, canonical) in cases {
            let value = try #require(localTime(try TOML.DateTimeFormatter.parse(source)))
            #expect(value.nanosecond == nanosecond)
            #expect(try TOML.DateTimeFormatter.format(value) == canonical)
        }
    }

    @Test func dateTimeFormatterPreservesYearZero() throws {
        let localDate = try #require(
            localDate(try TOML.DateTimeFormatter.parse("0000-02-29"))
        )
        let localDateTime = try #require(
            localDateTime(try TOML.DateTimeFormatter.parse("0000-01-01T00:00:00"))
        )
        let offsetDateTime = try #require(
            offsetDateTime(try TOML.DateTimeFormatter.parse("0000-12-31T23:59:59Z"))
        )

        #expect(try TOML.DateTimeFormatter.format(localDate) == "0000-02-29")
        #expect(try TOML.DateTimeFormatter.format(localDateTime) == "0000-01-01T00:00:00")
        #expect(try TOML.DateTimeFormatter.format(offsetDateTime) == "0000-12-31T23:59:59Z")
    }

    @Test func dateTimeFormatterValidatesGregorianLeapYears() throws {
        let validDates = ["0000-02-29", "2000-02-29", "2024-02-29", "9999-12-31"]
        let invalidDates = ["1900-02-29", "2023-02-29", "9999-02-29"]

        for source in validDates {
            #expect(localDate(try TOML.DateTimeFormatter.parse(source)) != nil)
        }
        for source in invalidDates {
            #expect(throws: TOML.DateTimeFormatError.self) {
                try TOML.DateTimeFormatter.parse(source)
            }
        }
    }

    @Test func dateTimeFormatterNormalizesOffsets() throws {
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
                offsetDateTime(try TOML.DateTimeFormatter.parse(source))
            )
            #expect(value.offsetMinutes == offsetMinutes)
            #expect(try TOML.DateTimeFormatter.format(value) == canonical)
        }
    }

    @Test func dateTimeFormatterPreservesLeapSeconds() throws {
        let localTime = try #require(
            localTime(try TOML.DateTimeFormatter.parse("23:59:60.5"))
        )
        let localDateTime = try #require(
            localDateTime(try TOML.DateTimeFormatter.parse("1990-12-31T23:59:60"))
        )
        let offsetDateTime = try #require(
            offsetDateTime(try TOML.DateTimeFormatter.parse("1990-12-31T15:59:60-08:00"))
        )

        #expect(localTime.second == 60)
        #expect(try TOML.DateTimeFormatter.format(localTime) == "23:59:60.5")
        #expect(try TOML.DateTimeFormatter.format(localDateTime) == "1990-12-31T23:59:60")
        #expect(try TOML.DateTimeFormatter.format(offsetDateTime) == "1990-12-31T15:59:60-08:00")
    }

    @Test func dateTimeFormatterProducesCanonicalText() throws {
        #expect(
            try TOML.DateTimeFormatter.format(TOML.LocalDate(year: 1979, month: 5, day: 27))
                == "1979-05-27"
        )
        #expect(
            try TOML.DateTimeFormatter.format(TOML.LocalDate(year: 0, month: 1, day: 1))
                == "0000-01-01"
        )
        #expect(
            try TOML.DateTimeFormatter.format(
                TOML.LocalTime(hour: 0, minute: 32, nanosecond: 500_000_000)
            ) == "00:32:00.5"
        )
        #expect(
            try TOML.DateTimeFormatter.format(
                TOML.LocalDateTime(
                    date: TOML.LocalDate(year: 1979, month: 5, day: 27),
                    time: TOML.LocalTime(hour: 7, minute: 32)
                )
            ) == "1979-05-27T07:32:00"
        )
        #expect(
            try TOML.DateTimeFormatter.format(
                TOML.OffsetDateTime(
                    localDate: TOML.LocalDate(year: 1979, month: 5, day: 27),
                    localTime: TOML.LocalTime(hour: 0, minute: 32, nanosecond: 999_999_000),
                    offsetMinutes: -7 * 60
                )
            ) == "1979-05-27T00:32:00.999999-07:00"
        )
        #expect(
            try TOML.DateTimeFormatter.format(
                TOML.OffsetDateTime(
                    localDate: TOML.LocalDate(year: 1979, month: 5, day: 27),
                    localTime: TOML.LocalTime(hour: 7, minute: 32),
                    offsetMinutes: 0
                )
            ) == "1979-05-27T07:32:00Z"
        )
    }

    @Test func dateTimeFormatterRoundTripsValues() throws {
        let values: [TOML.DateTimeFormatter.Value] = [
            .localDate(TOML.LocalDate(year: 2024, month: 2, day: 29)),
            .localTime(TOML.LocalTime(hour: 23, minute: 59, second: 59, nanosecond: 123_456_789)),
            .localDateTime(
                TOML.LocalDateTime(
                    date: TOML.LocalDate(year: 2026, month: 5, day: 31),
                    time: TOML.LocalTime(hour: 7, minute: 32)
                )
            ),
            .offsetDateTime(
                TOML.OffsetDateTime(
                    localDate: TOML.LocalDate(year: 1979, month: 5, day: 27),
                    localTime: TOML.LocalTime(hour: 0, minute: 32),
                    offsetMinutes: 5 * 60 + 30
                )
            ),
        ]

        for value in values {
            let formatted: String
            switch value {
            case .localDate(let value):
                formatted = try TOML.DateTimeFormatter.format(value)
            case .localTime(let value):
                formatted = try TOML.DateTimeFormatter.format(value)
            case .localDateTime(let value):
                formatted = try TOML.DateTimeFormatter.format(value)
            case .offsetDateTime(let value):
                formatted = try TOML.DateTimeFormatter.format(value)
            }
            #expect(try TOML.DateTimeFormatter.parse(formatted) == value)
        }
    }

    @Test func dateTimeFormatterRejectsInvalidLiterals() {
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
            #expect(throws: TOML.DateTimeFormatError.self) {
                try TOML.DateTimeFormatter.parse(value)
            }
        }
    }

    @Test func dateTimeFormatterRejectsInvalidConstructedValues() {
        #expect(throws: TOML.DateTimeFormatError.self) {
            try TOML.DateTimeFormatter.format(TOML.LocalDate(year: -1, month: 1, day: 1))
        }
        #expect(throws: TOML.DateTimeFormatError.self) {
            try TOML.DateTimeFormatter.format(TOML.LocalDate(year: 10_000, month: 1, day: 1))
        }
        #expect(throws: TOML.DateTimeFormatError.self) {
            try TOML.DateTimeFormatter.format(TOML.LocalDate(year: 2026, month: 2, day: 29))
        }
        #expect(throws: TOML.DateTimeFormatError.self) {
            try TOML.DateTimeFormatter.format(TOML.LocalTime(hour: 24, minute: 0))
        }
        #expect(throws: TOML.DateTimeFormatError.self) {
            try TOML.DateTimeFormatter.format(
                TOML.LocalTime(hour: 0, minute: 0, nanosecond: 1_000_000_000)
            )
        }
        #expect(throws: TOML.DateTimeFormatError.self) {
            try TOML.DateTimeFormatter.format(
                TOML.OffsetDateTime(
                    localDate: TOML.LocalDate(year: 1979, month: 5, day: 27),
                    localTime: TOML.LocalTime(hour: 7, minute: 32),
                    offsetMinutes: 24 * 60
                )
            )
        }
    }

    private func localDate(_ value: TOML.DateTimeFormatter.Value) -> TOML.LocalDate? {
        guard case .localDate(let value) = value else {
            return nil
        }
        return value
    }

    private func localTime(_ value: TOML.DateTimeFormatter.Value) -> TOML.LocalTime? {
        guard case .localTime(let value) = value else {
            return nil
        }
        return value
    }

    private func localDateTime(_ value: TOML.DateTimeFormatter.Value) -> TOML.LocalDateTime? {
        guard case .localDateTime(let value) = value else {
            return nil
        }
        return value
    }

    private func offsetDateTime(_ value: TOML.DateTimeFormatter.Value) -> TOML.OffsetDateTime? {
        guard case .offsetDateTime(let value) = value else {
            return nil
        }
        return value
    }
}
