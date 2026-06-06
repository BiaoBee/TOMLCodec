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
}
