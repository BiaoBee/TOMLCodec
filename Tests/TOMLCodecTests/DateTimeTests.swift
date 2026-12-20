//
//  DateTimeTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation
import Testing

@testable import TOMLCodec

@Suite("TOML date-time value tests")
struct DateTimeTests {
    @Test("Store date-time components")
    func storeDateTimeComponents() throws {
        let date = TOMLLocalDate(year: 1979, month: 5, day: 27)
        let time = TOMLLocalTime(hour: 0, minute: 32, nanosecond: 500_000_000)
        let localDateTime = TOMLLocalDateTime(date: date, time: time)
        let instant = Date(timeIntervalSince1970: 296_638_320.5)
        let offsetDateTime = TOMLOffsetDateTime(
            localDate: date,
            localTime: time,
            offsetMinutes: -7 * 60
        )

        #expect(localDateTime.date == date)
        #expect(localDateTime.time.second == 0)
        #expect(date.dateComponents == DateComponents(year: 1979, month: 5, day: 27))
        #expect(
            time.dateComponents
                == DateComponents(hour: 0, minute: 32, second: 0, nanosecond: 500_000_000))
        #expect(
            localDateTime.dateComponents
                == DateComponents(
                    year: 1979,
                    month: 5,
                    day: 27,
                    hour: 0,
                    minute: 32,
                    second: 0,
                    nanosecond: 500_000_000
                )
        )
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: -7 * 60 * 60))
        #expect(localDateTime.date(calendar: calendar) == instant)
        #expect(localDateTime.date(offsetMinutes: -7 * 60) == instant)
        #expect(offsetDateTime.date == instant)
        #expect(offsetDateTime.localDate == date)
        #expect(offsetDateTime.localTime == time)
        #expect(offsetDateTime.offsetMinutes == -420)
    }

    @Test("Initialize values from Foundation Date")
    func initializeValuesFromFoundationDate() throws {
        let instant = Date(timeIntervalSince1970: 296_638_320.5)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: -7 * 60 * 60))

        let localDate = TOMLLocalDate(instant, calendar: calendar)
        let localTime = TOMLLocalTime(instant, calendar: calendar)
        let localDateTime = TOMLLocalDateTime(instant, calendar: calendar)
        let offsetDateTime = TOMLOffsetDateTime(instant, offsetMinutes: -7 * 60)

        #expect(localDate == TOMLLocalDate(year: 1979, month: 5, day: 27))
        #expect(localTime == TOMLLocalTime(hour: 0, minute: 32, nanosecond: 500_000_000))
        #expect(localDateTime == TOMLLocalDateTime(date: localDate, time: localTime))
        #expect(offsetDateTime?.localDate == localDate)
        #expect(offsetDateTime?.localTime == localTime)
        #expect(offsetDateTime?.date == instant)
    }

    @Test("Apply positive fractional-hour offsets")
    func applyPositiveFractionalHourOffsets() throws {
        let instant = try #require(
            ISO8601DateFormatter().date(from: "2026-05-31T06:15:30Z")
        )
        let offsetDateTime = try #require(TOMLOffsetDateTime(instant, offsetMinutes: 5 * 60 + 30))

        #expect(offsetDateTime.localDate == TOMLLocalDate(year: 2026, month: 5, day: 31))
        #expect(offsetDateTime.localTime == TOMLLocalTime(hour: 11, minute: 45, second: 30))
        #expect(offsetDateTime.offsetMinutes == 330)
        #expect(offsetDateTime.date == instant)
    }

    @Test("Apply UTC offset")
    func applyUTCOffset() throws {
        let instant = try #require(
            ISO8601DateFormatter().date(from: "2026-05-31T06:15:30Z")
        )
        let offsetDateTime = try #require(TOMLOffsetDateTime(instant, offsetMinutes: 0))

        #expect(offsetDateTime.localDate == TOMLLocalDate(year: 2026, month: 5, day: 31))
        #expect(offsetDateTime.localTime == TOMLLocalTime(hour: 6, minute: 15, second: 30))
        #expect(offsetDateTime.date == instant)
    }

    @Test("Initialize local date-time with calendar time zone")
    func initializeLocalDateTimeWithCalendarTimeZone() throws {
        let instant = try #require(
            ISO8601DateFormatter().date(from: "2026-05-31T06:15:30Z")
        )
        var utcCalendar = Calendar(identifier: .gregorian)
        utcCalendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        var offsetCalendar = Calendar(identifier: .gregorian)
        offsetCalendar.timeZone = try #require(TimeZone(secondsFromGMT: 12 * 60 * 60))

        #expect(
            TOMLLocalDateTime(instant, calendar: utcCalendar)
                == TOMLLocalDateTime(
                    date: TOMLLocalDate(year: 2026, month: 5, day: 31),
                    time: TOMLLocalTime(hour: 6, minute: 15, second: 30)
                )
        )
        #expect(
            TOMLLocalDateTime(instant, calendar: offsetCalendar)
                == TOMLLocalDateTime(
                    date: TOMLLocalDate(year: 2026, month: 5, day: 31),
                    time: TOMLLocalTime(hour: 18, minute: 15, second: 30)
                )
        )
    }

    @Test("Reject unsupported fixed offsets")
    func rejectUnsupportedFixedOffsets() {
        let instant = Date(timeIntervalSince1970: 0)
        let localDateTime = TOMLLocalDateTime(
            date: TOMLLocalDate(year: 1970, month: 1, day: 1),
            time: TOMLLocalTime(hour: 0, minute: 0)
        )

        #expect(TOMLOffsetDateTime(instant, offsetMinutes: Int.max) == nil)
        #expect(localDateTime.date(offsetMinutes: Int.max) == nil)
    }

    @Test("Expose raw invalid components")
    func exposeRawInvalidComponents() {
        let localDate = TOMLLocalDate(year: 2026, month: 2, day: 31)
        let localTime = TOMLLocalTime(hour: 24, minute: 61, second: 62, nanosecond: 1_000_000_000)

        #expect(localDate.dateComponents == DateComponents(year: 2026, month: 2, day: 31))
        #expect(
            localTime.dateComponents
                == DateComponents(hour: 24, minute: 61, second: 62, nanosecond: 1_000_000_000))
    }

    // Expected seconds come from Python's proleptic Gregorian `datetime`.
    @Test(
        "Apply Gregorian rules before October 1582",
        arguments: [
            (1, 1, 1, -62_135_596_800),
            (1000, 1, 1, -30_610_224_000),
            (1582, 10, 10, -12_219_724_800),
            (1582, 10, 20, -12_218_860_800),
            (1582, 12, 31, -12_212_640_000),
            (1583, 1, 1, -12_212_553_600),
        ])
    func applyProlepticGregorianRules(year: Int, month: Int, day: Int, seconds: Int) throws {
        let localDate = TOMLLocalDate(year: year, month: month, day: day)
        let value = TOMLOffsetDateTime(
            localDate: localDate,
            localTime: TOMLLocalTime(hour: 0, minute: 0),
            offsetMinutes: 0
        )
        let instant = Date(timeIntervalSince1970: Double(seconds))

        #expect(value.date == instant)
        #expect(TOMLOffsetDateTime(instant, offsetMinutes: 0) == value)
        #expect(
            try TOMLDateTimeFormatter.format(localDate)
                == String(format: "%04d-%02d-%02d", year, month, day))
    }

    @Test("Keep an instant just before midnight on its own day", arguments: [1582, 2026])
    func keepInstantBeforeMidnight(year: Int) throws {
        let formatter = TOMLGregorianDateFormatter(format: "uuuu-MM-dd")
        let midnight = try #require(formatter.date(from: "\(year)-10-10"))
        let value = try #require(
            TOMLOffsetDateTime(midnight.addingTimeInterval(-0.0001), offsetMinutes: 0))

        #expect(value.localDate == TOMLLocalDate(year: year, month: 10, day: 9))
        #expect(value.localTime.hour == 23)
        #expect(value.localTime.second == 59)
    }

    @Test("Keep the fraction and roll a leap second into the next second")
    func applyFractionAndLeapSecond() {
        let value = TOMLLocalDateTime(
            date: TOMLLocalDate(year: 1970, month: 1, day: 1),
            time: TOMLLocalTime(hour: 0, minute: 0, second: 60, nanosecond: 250_000_000)
        )

        #expect(value.date(offsetMinutes: 0) == Date(timeIntervalSince1970: 60.25))
        #expect(value.date(offsetMinutes: 60) == Date(timeIntervalSince1970: -3539.75))
    }

    @Test("Reject offsets just outside the TOML range", arguments: [-1440, 1440])
    func rejectOffsetsOutsideRange(offsetMinutes: Int) {
        let value = TOMLLocalDateTime(
            date: TOMLLocalDate(year: 1970, month: 1, day: 1),
            time: TOMLLocalTime(hour: 0, minute: 0)
        )

        #expect(value.date(offsetMinutes: offsetMinutes) == nil)
        #expect(
            TOMLOffsetDateTime(Date(timeIntervalSince1970: 0), offsetMinutes: offsetMinutes) == nil)
    }

    @Test("Support every TOML offset", arguments: [-1439, -1081, 1081, 1439])
    func supportEveryTOMLOffset(offsetMinutes: Int) throws {
        let instant = Date(timeIntervalSince1970: 0)
        let value = try #require(TOMLOffsetDateTime(instant, offsetMinutes: offsetMinutes))

        #expect(value.date == instant)
    }
}
