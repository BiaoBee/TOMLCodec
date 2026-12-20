//
//  DecoderSpecialTypeTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation
import TOMLCodec
import Testing

@Suite("TOML decoder special type tests")
struct DecoderSpecialTypeTests {
    private struct Wrapped: Decodable {
        let date: TOMLLocalDate

        init(from decoder: any Decoder) throws {
            date = try TOMLLocalDate(from: decoder)
        }
    }

    private struct Schedule: Decodable {
        let date: Date?
        let times: [String: TOMLLocalTime]
    }

    @Test("Decode the four TOML date and time types")
    func decodeTOMLDates() throws {
        #expect(try decode(TOMLLocalDate.self, from: "2026-12-20") == TOMLLocalDate("2026-12-20"))
        #expect(try decode(TOMLLocalTime.self, from: "07:32:00") == TOMLLocalTime("07:32:00"))
        #expect(
            try decode(TOMLLocalDateTime.self, from: "1979-05-27T07:32:00")
                == TOMLLocalDateTime("1979-05-27T07:32:00"))
        #expect(
            try decode(TOMLOffsetDateTime.self, from: "1979-05-27T07:32:00+05:30")
                == TOMLOffsetDateTime("1979-05-27T07:32:00+05:30"))
        #expect(try decode(Wrapped.self, from: "2026-12-20").date == TOMLLocalDate("2026-12-20"))
    }

    @Test("Reject strings and other date types for TOML date types")
    func rejectForTOMLDates() {
        expectMismatch(TOMLLocalDate.self, from: "'2026-12-20'")
        expectMismatch(TOMLLocalTime.self, from: "2026-12-20")
        expectMismatch(TOMLLocalDateTime.self, from: "1979-05-27T07:32:00Z")
        expectMismatch(TOMLOffsetDateTime.self, from: "1979-05-27T07:32:00")
    }

    @Test("Decode Date from an offset date-time, including before 1582")
    func decodeDate() throws {
        #expect(
            try decode(Date.self, from: "1970-01-01T01:00:00+01:00")
                == Date(timeIntervalSince1970: 0))
        #expect(
            try decode([Date].self, from: "[1000-01-01T00:00:00Z]")
                == [Date(timeIntervalSince1970: -30_610_224_000)])
    }

    @Test("Decode optional Date and a dictionary of TOML times")
    func decodeKeyedDates() throws {
        let missing = try TOMLDecoder().decode(Schedule.self, from: "times = { a = 07:32:00 }")
        #expect(missing.date == nil)
        #expect(try missing.times == ["a": #require(TOMLLocalTime("07:32:00"))])

        let present = try TOMLDecoder().decode(
            Schedule.self, from: "date = 1970-01-01T01:00:00.5+01:00\ntimes = {}")
        #expect(present.date == Date(timeIntervalSince1970: 0.5))

        DecoderTestSupport.expectTypeMismatch(path: ["times", "b"]) {
            try TOMLDecoder().decode(Schedule.self, from: "times = { b = 1 }")
        }
    }

    @Test("Reject numbers and local values for Date")
    func rejectForDate() {
        expectMismatch(Date.self, from: "1.5")
        expectMismatch(Date.self, from: "2026-12-20")
        expectMismatch(Date.self, from: "1979-05-27T07:32:00")
    }

    @Test("Decode URL and Data from strings")
    func decodeURLAndData() throws {
        #expect(
            try decode(URL.self, from: "'https://example.com/a'")
                == URL(string: "https://example.com/a"))
        #expect(try decode(Data.self, from: "'aGk='") == Data("hi".utf8))
        #expect(throws: DecodingError.self) { try decode(URL.self, from: "''") }
        #expect(throws: DecodingError.self) { try decode(Data.self, from: "'!'") }
        expectMismatch(Data.self, from: "[1]")
        expectMismatch(URL.self, from: "1")
    }

    @Test("Decode Decimal from integers and floats")
    func decodeDecimal() throws {
        #expect(try decode(Decimal.self, from: "3.133") == Decimal(string: "3.133"))
        #expect(try decode(Decimal.self, from: "1e-07") == Decimal(string: "0.0000001"))
        #expect(
            try decode(Decimal.self, from: "9223372036854775807")
                == Decimal(string: "9223372036854775807"))
        expectMismatch(Decimal.self, from: "'1'")
    }

    @Test("Reject floats that Decimal cannot hold", arguments: ["inf", "nan", "1e200"])
    func rejectDecimalOutOfRange(text: String) {
        #expect(throws: DecodingError.self) { try decode(Decimal.self, from: text) }
    }

    private func decode<Value: Decodable>(_ type: Value.Type, from text: String) throws -> Value {
        try DecoderTestSupport.decode(type, from: text)
    }

    private func expectMismatch<Value: Decodable>(
        _ type: Value.Type,
        from text: String,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        DecoderTestSupport.expectTypeMismatch(sourceLocation: sourceLocation) {
            try decode(type, from: text)
        }
    }
}
