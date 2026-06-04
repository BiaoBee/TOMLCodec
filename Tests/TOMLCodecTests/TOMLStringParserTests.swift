//
//  TOMLStringParserTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 01/06/2026.
//

import Testing

@testable import TOMLCodec

@Suite struct TOMLStringParserTests {
    @Test func stringParserParsesBasicStringsAndEscapes() throws {
        let cases = [
            ("\"\"", ""),
            ("\"plain\"", "plain"),
            ("\"tab\tallowed\"", "tab\tallowed"),
            (
                "\"\\b\\t\\n\\f\\r\\e\\\"\\x41\\u03B1\\U0001F600\\\\\"",
                "\u{0008}\t\n\u{000C}\r\u{001B}\"Aα😀\\"
            ),
        ]

        for (source, expected) in cases {
            #expect(try parseBasicString(source).value == expected)
        }
    }

    @Test func stringParserParsesLiteralStringsVerbatim() throws {
        let cases = [
            ("''", ""),
            ("'plain'", "plain"),
            ("'C:\\Users\\name'", "C:\\Users\\name"),
            ("'tab\tallowed'", "tab\tallowed"),
        ]

        for (source, expected) in cases {
            #expect(try parseLiteralString(source).value == expected)
        }
    }

    @Test func stringParserNormalizesAndFoldsMultilineBasicStrings() throws {
        let source = "\"\"\"\r\none \\\r\n  two \\\n \n  three\r\n\"\"\""

        #expect(try parseBasicString(source).value == "one two three\n")
    }

    @Test func stringParserNormalizesMultilineLiteralStringNewlines() throws {
        let source = "'''\r\none\r\ntwo\n'''"

        #expect(try parseLiteralString(source).value == "one\ntwo\n")
    }

    @Test func stringParserPreservesQuotesBeforeMultilineClosingDelimiter() throws {
        #expect(try parseBasicString("\"\"\"two quotes: \"\"\"\"\"").value == "two quotes: \"\"")
        #expect(try parseLiteralString("'''two quotes: '''''").value == "two quotes: ''")
    }

    @Test func stringParserLeavesFollowingInputForCaller() throws {
        let parsed = try parseBasicString("\"value\"remaining")

        #expect(parsed.value == "value")
        #expect(parsed.cursor.current == "r")
    }

    @Test(arguments: [
        ("\"line\nbreak\"", "basic string must end before newline"),
        ("\"unterminated", "unterminated basic string"),
        ("\"\"\"unterminated", "unterminated multiline basic string"),
        (#""\q""#, "invalid escape sequence"),
        (#""\x1""#, "unicode escape requires 2 hexadecimal digits"),
        (#""\uD800""#, "unicode escape is not a valid scalar"),
        ("\"\u{0007}\"", "control character is not allowed in basic string"),
        ("\"\"\"\u{000B}\"\"\"", "control character is not allowed in multiline basic string"),
        ("\"\"\"text\"\"\"\"\"\"", "multiline string delimiter contains too many quotes"),
        ("\"\"\"text\r\"\"\"", "carriage return must be followed by a line feed"),
    ])
    func stringParserRejectsInvalidBasicStrings(source: String, reason: String) {
        #expect {
            try parseBasicString(source)
        } throws: { error in
            (error as? TOML.ParseError)?.reason == reason
        }
    }

    @Test func stringParserRejectsUnterminatedEscapeSequence() {
        #expect {
            try parseBasicString("\"" + "\\")
        } throws: { error in
            (error as? TOML.ParseError)?.reason == "unterminated escape sequence"
        }
    }

    @Test(arguments: [
        ("'line\nbreak'", "literal string must end before newline"),
        ("'unterminated", "unterminated literal string"),
        ("'''unterminated", "unterminated multiline literal string"),
        ("'\u{0007}'", "control character is not allowed in literal string"),
        ("'''\u{000B}'''", "control character is not allowed in multiline literal string"),
        ("'''text''''''", "multiline string delimiter contains too many quotes"),
        ("'''text\r'''", "carriage return must be followed by a line feed"),
    ])
    func stringParserRejectsInvalidLiteralStrings(source: String, reason: String) {
        #expect {
            try parseLiteralString(source)
        } throws: { error in
            (error as? TOML.ParseError)?.reason == reason
        }
    }

    @Test func stringParserRejectsMultilineQuotedKeys() {
        #expect {
            try parseBasicString("\"\"\"value\"\"\"", allowsMultiline: false)
        } throws: { error in
            (error as? TOML.ParseError)?.reason == "multiline quoted keys are not allowed"
        }
        #expect {
            try parseLiteralString("'''value'''", allowsMultiline: false)
        } throws: { error in
            (error as? TOML.ParseError)?.reason == "multiline quoted keys are not allowed"
        }
    }

    private func parseBasicString(
        _ source: String,
        allowsMultiline: Bool = true
    ) throws -> (value: String, cursor: TOMLCursor) {
        var parser = TOMLStringParser(cursor: TOMLCursor(source), path: nil)
        let value = try parser.parseBasicString(allowsMultiline: allowsMultiline)
        return (value, parser.cursor)
    }

    private func parseLiteralString(
        _ source: String,
        allowsMultiline: Bool = true
    ) throws -> (value: String, cursor: TOMLCursor) {
        var parser = TOMLStringParser(cursor: TOMLCursor(source), path: nil)
        let value = try parser.parseLiteralString(allowsMultiline: allowsMultiline)
        return (value, parser.cursor)
    }
}
