//
//  TOMLGregorianDateFormatterTests.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation
import Testing

@testable import TOMLCodec

@Suite("TOML Gregorian date formatter tests")
struct TOMLGregorianDateFormatterTests {
    // Expected seconds come from Python's proleptic Gregorian `datetime`. Year
    // 0000, which Python lacks, is the 366 days before year 0001.
    @Test(
        "Convert known dates in both directions",
        arguments: [
            ("0000-01-01", -62_167_219_200.0),
            ("0001-01-01", -62_135_596_800),
            ("1000-01-01", -30_610_224_000),
            ("1582-10-10", -12_219_724_800),
            ("1582-10-15", -12_219_292_800),
            ("1970-01-01", 0),
            ("2000-02-29", 951_782_400),
            ("9999-12-31", 253_402_214_400),
        ])
    func convertKnownDates(text: String, seconds: Double) {
        let formatter = TOMLGregorianDateFormatter(format: "uuuu-MM-dd")
        let date = Date(timeIntervalSince1970: seconds)

        #expect(formatter.date(from: text) == date)
        #expect(formatter.string(from: date) == text)
    }

    @Test("Keep every day around the 1582 calendar change")
    func keepEveryDayAroundCalendarChange() {
        let formatter = TOMLGregorianDateFormatter(format: "uuuu-MM-dd")
        var seconds = -14_831_769_600.0  // 1500-01-01
        var previous = ""
        while seconds < -11_676_096_000 {  // 1600-01-01
            let text = formatter.string(from: Date(timeIntervalSince1970: seconds))
            guard text > previous, formatter.date(from: text)?.timeIntervalSince1970 == seconds
            else {
                Issue.record("wrong conversion at \(text)")
                return
            }
            previous = text
            seconds += 86_400
        }
        #expect(previous == "1599-12-31")
    }
}
