//
//  TOMLValueParserTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 01/06/2026.
//

import Testing

@testable import TOMLCodec

@Suite("TOML value parser tests")
struct TOMLValueParserTests {
    @Test("Parse string values")
    func parseStringValues() throws {
        #expect(try string(#""hello\nworld""#) == "hello\nworld")
        #expect(try string(#"'C:\Users\name'"#) == #"C:\Users\name"#)
    }

    @Test("Parse boolean values")
    func parseBooleanValues() throws {
        #expect(try boolean("true"))
        #expect(try !boolean("false"))
    }

    @Test("Parse integer values")
    func parseIntegerValues() throws {
        let cases: [(String, Int64)] = [
            ("0", 0),
            ("+42", 42),
            ("-42", -42),
            ("1_000_000", 1_000_000),
            ("0xDEAD_BEEF", 0xDEAD_BEEF),
            ("0o755", 0o755),
            ("0b1010", 0b1010),
            ("-9223372036854775808", .min),
            ("9223372036854775807", .max),
        ]

        for (source, expected) in cases {
            #expect(try integer(source) == expected)
        }
    }

    @Test("Parse float values")
    func parseFloatValues() throws {
        let cases: [(String, Double)] = [
            ("0.0", 0),
            ("+1.5", 1.5),
            ("-0.5", -0.5),
            ("1_000.25", 1_000.25),
            ("5e+22", 5e22),
            ("1E-2", 0.01),
        ]

        for (source, expected) in cases {
            #expect(try float(source) == expected)
        }
        #expect(try float("inf") == .infinity)
        #expect(try float("+inf") == .infinity)
        #expect(try float("-inf") == -.infinity)
        #expect(try float("nan").isNaN)
        #expect(try float("+nan").isNaN)
        #expect(try float("-nan").isNaN)
    }

    @Test("Parse date-time values")
    func parseDateTimeValues() throws {
        guard case .localDate(let localDate) = try parse("1979-05-27").value else {
            Issue.record("expected local date")
            return
        }
        guard case .localTime(let localTime) = try parse("07:32").value else {
            Issue.record("expected local time")
            return
        }
        guard case .localDateTime(let localDateTime) = try parse("1979-05-27T07:32").value else {
            Issue.record("expected local date-time")
            return
        }
        guard case .offsetDateTime(let offsetDateTime) = try parse("1979-05-27 07:32Z").value else {
            Issue.record("expected offset date-time")
            return
        }

        #expect(localDate == TOMLLocalDate(year: 1979, month: 5, day: 27))
        #expect(localTime == TOMLLocalTime(hour: 7, minute: 32))
        #expect(
            localDateTime
                == TOMLLocalDateTime(
                    date: TOMLLocalDate(year: 1979, month: 5, day: 27),
                    time: TOMLLocalTime(hour: 7, minute: 32)
                )
        )
        #expect(offsetDateTime.offsetMinutes == 0)
    }

    @Test("Parse nested multiline arrays")
    func parseNestedMultilineArrays() throws {
        let source = """
            [
              1,
              "two", # comment
              [true, 1979-05-27,],
            ]
            """
        guard case .array(let values) = try parse(source).value else {
            Issue.record("expected array")
            return
        }

        #expect(values.count == 3)
        #expect(integer(values[0]) == 1)
        #expect(string(values[1]) == "two")
        guard case .array(let nested) = values[2] else {
            Issue.record("expected nested array")
            return
        }
        #expect(boolean(nested[0]) == true)
        guard case .localDate(let date) = nested[1] else {
            Issue.record("expected local date")
            return
        }
        #expect(date == TOMLLocalDate(year: 1979, month: 5, day: 27))
    }

    @Test("Parse empty collections")
    func parseEmptyCollections() throws {
        guard case .array(let array) = try parse("[]").value else {
            Issue.record("expected array")
            return
        }
        guard case .inlineTable(let inlineTable) = try parse("{}").value else {
            Issue.record("expected inline table")
            return
        }

        #expect(array.isEmpty)
        #expect(inlineTable.isEmpty)
    }

    @Test("Parse ordered nested inline tables")
    func parseOrderedNestedInlineTables() throws {
        let source = """
            {
              personal.email = "a@example.com", # comment
              address = { city = "Auckland", },
            }
            """
        guard case .inlineTable(let keyValues) = try parse(source).value else {
            Issue.record("expected inline table")
            return
        }

        #expect(keyValues.map(\.keyPath.components) == [["personal", "email"], ["address"]])
        #expect(string(keyValues[0].value) == "a@example.com")
        guard case .inlineTable(let address) = keyValues[1].value else {
            Issue.record("expected nested inline table")
            return
        }
        #expect(address.map(\.keyPath.components) == [["city"]])
        #expect(string(address[0].value) == "Auckland")
    }

    @Test("Stop before terminators and comments")
    func stopBeforeTerminatorsAndComments() throws {
        let terminated = try parse("42, next", terminatingAt: [.comma])
        let commented = try parse("42 # comment")

        #expect(integer(terminated.value) == 42)
        #expect(terminated.cursor.current == .comma)
        #expect(integer(commented.value) == 42)
        #expect(commented.cursor.current == .commentMarker)
    }

    @Test(
        "Reject invalid bare values",
        arguments: [
            ("", "expected value"),
            ("truth", "invalid bare value"),
            ("01", "decimal integer must not contain a leading zero"),
            ("1__0", "invalid bare value"),
            ("9223372036854775808", "integer is outside the Int64 range"),
            ("0x", "invalid integer"),
            ("0x_1", "invalid integer"),
            ("0o8", "invalid integer"),
            ("0b2", "invalid integer"),
            ("+0x1", "invalid bare value"),
            ("1.", "invalid float fraction"),
            (".1", "invalid bare value"),
            ("1e", "invalid float exponent"),
            ("1e_2", "invalid float exponent"),
            ("00.1", "float integer part must not contain a leading zero"),
            ("1.2.3", "invalid bare value"),
            ("1e2e3", "invalid bare value"),
            ("2023-02-29", "invalid date-time: day is invalid for the month"),
        ])
    func rejectInvalidBareValues(source: String, reason: String) {
        expectError(source, reason: reason)
    }

    @Test(
        "Reject invalid collections",
        arguments: [
            ("[1", "unterminated array"),
            ("[1 2]", "invalid bare value"),
            ("[1\n2]", "expected ',' or ']' after array value"),
            ("[1,,2]", "expected value"),
            ("{ key = 1", "unterminated inline table"),
            ("{ key }", "expected '=' after key"),
            ("{ key = }", "expected value"),
            ("{ key =\n1 }", "expected value"),
        ])
    func rejectInvalidCollections(source: String, reason: String) {
        expectError(source, reason: reason)
    }

    @Test("Report error location")
    func reportErrorLocation() {
        #expect {
            try parse("[1,\n  01]")
        } throws: { error in
            guard let error = error as? TOMLError else {
                return false
            }
            return error.reason == "decimal integer must not contain a leading zero"
                && error.line == 2
                && error.column == 5
        }
    }

    @Test("Reject collection trivia controls")
    func rejectCollectionTriviaControls() {
        expectError(
            "[\n# invalid \u{0007}\n]", reason: "control character is not allowed in comment")
        expectError("[\r]", reason: "carriage return must be followed by a line feed")
    }

    private func parse(
        _ source: String,
        terminatingAt terminators: Set<Unicode.Scalar> = []
    ) throws -> (value: TOMLDocument.Value, cursor: TOMLCursor) {
        var parser = TOMLValueParser(cursor: TOMLCursor(source))
        let value = try parser.parseValue(terminatingAt: terminators)
        return (value, parser.cursor)
    }

    private func expectError(_ source: String, reason: String) {
        #expect {
            try parse(source)
        } throws: { error in
            (error as? TOMLError)?.reason == reason
        }
    }

    private func string(_ source: String) throws -> String {
        try #require(string(try parse(source).value))
    }

    private func string(_ value: TOMLDocument.Value) -> String? {
        guard case .string(let value) = value else {
            return nil
        }
        return value
    }

    private func integer(_ source: String) throws -> Int64 {
        try #require(integer(try parse(source).value))
    }

    private func integer(_ value: TOMLDocument.Value) -> Int64? {
        guard case .integer(let value) = value else {
            return nil
        }
        return value
    }

    private func float(_ source: String) throws -> Double {
        try #require(float(try parse(source).value))
    }

    private func float(_ value: TOMLDocument.Value) -> Double? {
        guard case .float(let value) = value else {
            return nil
        }
        return value
    }

    private func boolean(_ source: String) throws -> Bool {
        try #require(boolean(try parse(source).value) as Bool?)
    }

    private func boolean(_ value: TOMLDocument.Value) -> Bool? {
        guard case .boolean(let value) = value else {
            return nil
        }
        return value
    }
}
