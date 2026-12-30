//
//  DateCodingTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation
import TOMLCodec
import Testing

@Suite("TOML date coding tests")
struct DateCodingTests {
    @Test("Round-trip local dates", arguments: ["0000-01-01", "1582-10-10", "2026-12-20"])
    func roundTripLocalDate(text: String) throws {
        try expectRoundTrip(try #require(TOMLLocalDate(text)), as: text)
    }

    @Test("Round-trip local times", arguments: ["00:00:00", "23:59:60", "07:32:00.999999999"])
    func roundTripLocalTime(text: String) throws {
        try expectRoundTrip(try #require(TOMLLocalTime(text)), as: text)
    }

    @Test(
        "Round-trip local date-times",
        arguments: ["1979-05-27T07:32:00", "1582-10-10T23:59:60.5"])
    func roundTripLocalDateTime(text: String) throws {
        try expectRoundTrip(try #require(TOMLLocalDateTime(text)), as: text)
    }

    @Test(
        "Round-trip offset date-times",
        arguments: [
            "1979-05-27T07:32:00Z",
            "1979-05-27T07:32:00.25+23:59",
            "1000-01-01T00:00:00-23:59",
        ])
    func roundTripOffsetDateTime(text: String) throws {
        try expectRoundTrip(try #require(TOMLOffsetDateTime(text)), as: text)
    }

    @Test("Write other TOML spellings in one canonical form")
    func normalizeSpelling() throws {
        let value = try #require(TOMLOffsetDateTime("1979-05-27 07:32z"))

        #expect(try json(value) == "\"1979-05-27T07:32:00Z\"")
    }

    @Test("Reject invalid text and other date types")
    func rejectInvalidStrings() {
        #expect(TOMLLocalDate("2026-02-30") == nil)
        #expect(TOMLLocalDate("2026-12-20T00:00:00") == nil)
        #expect(TOMLLocalTime("25:00:00") == nil)
        #expect(TOMLLocalDateTime("1979-05-27T07:32:00Z") == nil)
        #expect(TOMLOffsetDateTime("1979-05-27T07:32:00") == nil)
        #expect(TOMLLocalDate("") == nil)
    }

    @Test("Throw DecodingError for an invalid encoded string")
    func throwWhenDecodingInvalidString() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(TOMLLocalDate.self, from: Data("\"2026-02-30\"".utf8))
        }
    }

    @Test("Throw EncodingError for an invalid date")
    func throwWhenEncodingInvalidDate() {
        #expect(throws: EncodingError.self) {
            try JSONEncoder().encode(TOMLLocalDate(year: 2026, month: 13, day: 1))
        }
    }

    private func expectRoundTrip<Value: Codable & Equatable>(
        _ value: Value,
        as text: String
    ) throws {
        let encoded = try json(value)

        #expect(encoded == "\"\(text)\"")
        #expect(try JSONDecoder().decode(Value.self, from: Data(encoded.utf8)) == value)
    }

    private func json(_ value: some Encodable) throws -> String {
        String(decoding: try JSONEncoder().encode(value), as: UTF8.self)
    }
}
