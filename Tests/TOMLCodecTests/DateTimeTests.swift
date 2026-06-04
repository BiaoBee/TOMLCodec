//
//  DateTimeTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation
import Testing

@testable import TOMLCodec

@Suite struct DateTimeTests {
    @Test func dateTimeValuesPreserveComponents() throws {
        let date = TOML.LocalDate(year: 1979, month: 5, day: 27)
        let time = TOML.LocalTime(hour: 0, minute: 32, nanosecond: 500_000_000)
        let localDateTime = TOML.LocalDateTime(date: date, time: time)
        let instant = Date(timeIntervalSince1970: 296_638_320.5)
        let offsetDateTime = TOML.OffsetDateTime(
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

    @Test func dateTimeValuesInitializeFromFoundationDate() throws {
        let instant = Date(timeIntervalSince1970: 296_638_320.5)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: -7 * 60 * 60))

        let localDate = TOML.LocalDate(instant, calendar: calendar)
        let localTime = TOML.LocalTime(instant, calendar: calendar)
        let localDateTime = TOML.LocalDateTime(instant, calendar: calendar)
        let offsetDateTime = TOML.OffsetDateTime(instant, offsetMinutes: -7 * 60)

        #expect(localDate == TOML.LocalDate(year: 1979, month: 5, day: 27))
        #expect(localTime == TOML.LocalTime(hour: 0, minute: 32, nanosecond: 500_000_000))
        #expect(localDateTime == TOML.LocalDateTime(date: localDate, time: localTime))
        #expect(offsetDateTime?.localDate == localDate)
        #expect(offsetDateTime?.localTime == localTime)
        #expect(offsetDateTime?.date == instant)
    }

    @Test func offsetDateTimeSupportsPositiveFractionalHourOffset() throws {
        let instant = try #require(
            ISO8601DateFormatter().date(from: "2026-05-31T06:15:30Z")
        )
        let offsetDateTime = try #require(TOML.OffsetDateTime(instant, offsetMinutes: 5 * 60 + 30))

        #expect(offsetDateTime.localDate == TOML.LocalDate(year: 2026, month: 5, day: 31))
        #expect(offsetDateTime.localTime == TOML.LocalTime(hour: 11, minute: 45, second: 30))
        #expect(offsetDateTime.offsetMinutes == 330)
        #expect(offsetDateTime.date == instant)
    }

    @Test func offsetDateTimeSupportsUTCOffset() throws {
        let instant = try #require(
            ISO8601DateFormatter().date(from: "2026-05-31T06:15:30Z")
        )
        let offsetDateTime = try #require(TOML.OffsetDateTime(instant, offsetMinutes: 0))

        #expect(offsetDateTime.localDate == TOML.LocalDate(year: 2026, month: 5, day: 31))
        #expect(offsetDateTime.localTime == TOML.LocalTime(hour: 6, minute: 15, second: 30))
        #expect(offsetDateTime.date == instant)
    }

    @Test func localDateTimeUsesCalendarTimeZone() throws {
        let instant = try #require(
            ISO8601DateFormatter().date(from: "2026-05-31T06:15:30Z")
        )
        var utcCalendar = Calendar(identifier: .gregorian)
        utcCalendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        var offsetCalendar = Calendar(identifier: .gregorian)
        offsetCalendar.timeZone = try #require(TimeZone(secondsFromGMT: 12 * 60 * 60))

        #expect(
            TOML.LocalDateTime(instant, calendar: utcCalendar)
                == TOML.LocalDateTime(
                    date: TOML.LocalDate(year: 2026, month: 5, day: 31),
                    time: TOML.LocalTime(hour: 6, minute: 15, second: 30)
                )
        )
        #expect(
            TOML.LocalDateTime(instant, calendar: offsetCalendar)
                == TOML.LocalDateTime(
                    date: TOML.LocalDate(year: 2026, month: 5, day: 31),
                    time: TOML.LocalTime(hour: 18, minute: 15, second: 30)
                )
        )
    }

    @Test func fixedOffsetConversionRejectsUnsupportedOffset() {
        let instant = Date(timeIntervalSince1970: 0)
        let localDateTime = TOML.LocalDateTime(
            date: TOML.LocalDate(year: 1970, month: 1, day: 1),
            time: TOML.LocalTime(hour: 0, minute: 0)
        )

        #expect(TOML.OffsetDateTime(instant, offsetMinutes: Int.max) == nil)
        #expect(localDateTime.date(offsetMinutes: Int.max) == nil)
    }

    @Test func dateTimeContainersDoNotValidateRawComponents() {
        let localDate = TOML.LocalDate(year: 2026, month: 2, day: 31)
        let localTime = TOML.LocalTime(hour: 24, minute: 61, second: 62, nanosecond: 1_000_000_000)

        #expect(localDate.dateComponents == DateComponents(year: 2026, month: 2, day: 31))
        #expect(
            localTime.dateComponents
                == DateComponents(hour: 24, minute: 61, second: 62, nanosecond: 1_000_000_000))
    }
}
