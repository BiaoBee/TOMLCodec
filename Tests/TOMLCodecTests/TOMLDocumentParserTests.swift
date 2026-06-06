//
//  TOMLDocumentParserTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Testing

@testable import TOMLCodec

@Suite("TOML document parser tests")
struct TOMLDocumentParserTests {
    @Test("Parse root values in source order")
    func parseRootValuesInSourceOrder() throws {
        let document = try parse(
            """
              # comment

            name = "TOML" # trailing comment
            enabled = true
            count = 11
            """
        )

        #expect(document.sections.isEmpty)
        #expect(
            document.rootKeyValues.map(\.keyPath.components) == [["name"], ["enabled"], ["count"]])
        #expect(scalar(document.rootKeyValues[0].value) as? String == "TOML")
        #expect(scalar(document.rootKeyValues[1].value) as? Bool == true)
        #expect(scalar(document.rootKeyValues[2].value) as? Int64 == 11)
    }

    @Test("Parse scalar value families")
    func parseScalarValueFamilies() throws {
        let document = try parse(
            #"""
            basic = "line\nbreak"
            literal = 'C:\Users\name'
            empty-basic = ""
            empty-literal = ''
            multiline-basic = """
            one \
              two
            """
            multiline-literal = '''
            one
            two
            '''
            decimal = -42
            hex = 0xDEAD_BEEF
            octal = 0o755
            binary = 0b1010
            float = 6.022e23
            infinity = +inf
            not-a-number = -nan
            local-date = 1979-05-27
            local-time = 07:32
            local-date-time = 1979-05-27T07:32
            offset-date-time = 1979-05-27 07:32Z
            """#
        )

        #expect(scalar(rootValue("basic", in: document)) as? String == "line\nbreak")
        #expect(scalar(rootValue("literal", in: document)) as? String == #"C:\Users\name"#)
        #expect(scalar(rootValue("empty-basic", in: document)) as? String == "")
        #expect(scalar(rootValue("empty-literal", in: document)) as? String == "")
        #expect(scalar(rootValue("multiline-basic", in: document)) as? String == "one two\n")
        #expect(scalar(rootValue("multiline-literal", in: document)) as? String == "one\ntwo\n")
        #expect(scalar(rootValue("decimal", in: document)) as? Int64 == -42)
        #expect(scalar(rootValue("hex", in: document)) as? Int64 == 0xDEAD_BEEF)
        #expect(scalar(rootValue("octal", in: document)) as? Int64 == 0o755)
        #expect(scalar(rootValue("binary", in: document)) as? Int64 == 0b1010)
        #expect(scalar(rootValue("float", in: document)) as? Double == 6.022e23)
        #expect((scalar(rootValue("infinity", in: document)) as? Double)?.isInfinite == true)
        #expect((scalar(rootValue("not-a-number", in: document)) as? Double)?.isNaN == true)
        #expect(scalar(rootValue("local-date", in: document)) is TOMLLocalDate)
        #expect(scalar(rootValue("local-time", in: document)) is TOMLLocalTime)
        #expect(scalar(rootValue("local-date-time", in: document)) is TOMLLocalDateTime)
        #expect(scalar(rootValue("offset-date-time", in: document)) is TOMLOffsetDateTime)
    }

    @Test("Parse TOML 1.1 string escapes")
    func parseToml11StringEscapes() throws {
        let document = try parse(
            #"""
            value = "\b\t\n\f\r\e\"\x41\u03B1\U0001F600\\"
            """#
        )

        #expect(
            scalar(rootValue("value", in: document)) as? String
                == "\u{0008}\t\n\u{000C}\r\u{001B}\"Aα😀\\")
    }

    @Test("Parse numeric boundaries and underscores")
    func parseNumericBoundariesAndUnderscores() throws {
        let document = try parse(
            """
            minimum = -9223372036854775808
            maximum = 9223372036854775807
            grouped = 1_000_000
            hexadecimal = 0x7fff_ffff_ffff_ffff
            fraction = -0.5
            exponent = 5e+22
            """
        )

        #expect(scalar(rootValue("minimum", in: document)) as? Int64 == .min)
        #expect(scalar(rootValue("maximum", in: document)) as? Int64 == .max)
        #expect(scalar(rootValue("grouped", in: document)) as? Int64 == 1_000_000)
        #expect(scalar(rootValue("hexadecimal", in: document)) as? Int64 == .max)
        #expect(scalar(rootValue("fraction", in: document)) as? Double == -0.5)
        #expect(scalar(rootValue("exponent", in: document)) as? Double == 5e22)
    }

    @Test("Parse quotes inside multiline strings")
    func parseQuotesInsideMultilineStrings() throws {
        let document = try parse(
            #"""
            basic = """two quotes: """""
            literal = '''two quotes: '''''
            """#
        )

        #expect(scalar(rootValue("basic", in: document)) as? String == #"two quotes: """#)
        #expect(scalar(rootValue("literal", in: document)) as? String == "two quotes: ''")
    }

    @Test("Parse dotted and quoted key paths")
    func parseDottedAndQuotedKeyPaths() throws {
        let document = try parse(
            #"""
            physical.color = "orange"
            "site"."google.com" = true
            "" = "empty"
            "escaped\u0020key" = true
            'literal.key' = false
            """#
        )

        #expect(
            document.rootKeyValues.map(\.keyPath.components)
                == [
                    ["physical", "color"],
                    ["site", "google.com"],
                    [""],
                    ["escaped key"],
                    ["literal.key"],
                ]
        )
    }

    @Test("Parse table sections with positions")
    func parseTableSectionsWithPositions() throws {
        let document = try parse(
            """
            title = "example"

            [[fruits]]
            name = "apple"

            [[fruits.varieties]]
            name = "red"

            [servers."api.internal"]
            port = 443
            """
        )

        #expect(document.rootKeyValues[0].position == TOMLSourcePosition(line: 1, column: 1))
        #expect(document.sections.count == 3)
        #expect(document.sections[0].kind == .arrayOfTables)
        #expect(document.sections[0].keyPath.components == ["fruits"])
        #expect(document.sections[0].position == TOMLSourcePosition(line: 3, column: 1))
        #expect(document.sections[0].keyValues.map(\.keyPath.components) == [["name"]])
        #expect(document.sections[1].kind == .arrayOfTables)
        #expect(document.sections[1].keyPath.components == ["fruits", "varieties"])
        #expect(document.sections[2].kind == .table)
        #expect(document.sections[2].keyPath.components == ["servers", "api.internal"])
    }

    @Test("Parse semantic conflicts for composition")
    func parseSemanticConflictsForComposition() throws {
        let document = try parse(
            """
            name = "first"
            name = "second"

            [server]
            port = 8080

            [server]
            port = 9090
            """
        )

        #expect(document.rootKeyValues.map(\.keyPath.components) == [["name"], ["name"]])
        #expect(document.sections.map(\.keyPath.components) == [["server"], ["server"]])
        #expect(document.sections.map(\.keyValues.count) == [1, 1])
    }

    @Test("Parse empty sections and contextual headers")
    func parseEmptySectionsAndContextualHeaders() throws {
        let document = try parse(
            """
            values = [1, 2]

            [first]
            # comment between empty sections

            [second]

            [third]
            """
        )

        guard case .array(let values) = rootValue("values", in: document) else {
            Issue.record("expected array")
            return
        }
        #expect(values.count == 2)
        #expect(document.sections.map(\.keyPath.components) == [["first"], ["second"], ["third"]])
        #expect(document.sections.map(\.keyValues.count) == [0, 0, 0])
    }

    @Test("Parse mixed nested multiline arrays")
    func parseMixedNestedMultilineArrays() throws {
        let document = try parse(
            """
            values = [
              1,
              "two", # comment
              [true, 1979-05-27,],
            ]
            """
        )
        guard case .array(let values) = rootValue("values", in: document) else {
            Issue.record("expected array")
            return
        }

        #expect(values.count == 3)
        #expect(scalar(values[0]) as? Int64 == 1)
        #expect(scalar(values[1]) as? String == "two")
        guard case .array(let nested) = values[2] else {
            Issue.record("expected nested array")
            return
        }
        #expect(scalar(nested[0]) as? Bool == true)
        #expect(scalar(nested[1]) is TOMLLocalDate)
    }

    @Test("Parse multiline nested inline tables")
    func parseMultilineNestedInlineTables() throws {
        let document = try parse(
            """
            contact = {
              personal.email = "a@example.com", # comment
              address = { city = "Auckland", },
            }
            """
        )
        guard case .inlineTable(let keyValues) = rootValue("contact", in: document) else {
            Issue.record("expected inline table")
            return
        }

        #expect(keyValues.map(\.keyPath.components) == [["personal", "email"], ["address"]])
        #expect(scalar(keyValues[0].value) as? String == "a@example.com")
        guard case .inlineTable(let address) = keyValues[1].value else {
            Issue.record("expected nested inline table")
            return
        }
        #expect(address.map(\.keyPath.components) == [["city"]])
        #expect(scalar(address[0].value) as? String == "Auckland")
    }

    @Test(
        "Reject invalid table headers",
        arguments: [
            ("[]", "expected bare key"),
            ("[server", "expected ']' after table header"),
            ("[[server]", "expected ']]' after array-of-tables header"),
            ("[server] trailing", "expected newline or end of file"),
            (#"["server]"#, "unterminated basic string"),
            (#"["""server"""]"#, "multiline quoted keys are not allowed"),
        ])
    func rejectInvalidTableHeaders(source: String, reason: String) {
        #expect {
            try parse(source)
        } throws: { error in
            (error as? TOMLError)?.reason == reason
        }
    }

    @Test(
        "Reject invalid documents",
        arguments: [
            ("= 1", "expected bare key"),
            ("name 1", "expected '=' after key"),
            ("name =", "expected value"),
            ("name = 1 extra", "invalid bare value"),
            ("name = 01", "decimal integer must not contain a leading zero"),
            ("name = 1__0", "invalid bare value"),
            ("name = 9223372036854775808", "integer is outside the Int64 range"),
            ("name = 0x", "invalid integer"),
            ("name = 0x_1", "invalid integer"),
            ("name = +0x1", "invalid bare value"),
            ("name = 1.", "invalid float fraction"),
            ("name = .1", "invalid bare value"),
            ("name = 1e", "invalid float exponent"),
            ("name = 1e_2", "invalid float exponent"),
            ("name = 00.1", "float integer part must not contain a leading zero"),
            (#"name = "\q""#, "invalid escape sequence"),
            (#"name = "\U00110000""#, "unicode escape is not a valid scalar"),
            ("name = 2023-02-29", "invalid date-time: day is invalid for the month"),
            ("value = [1 2]", "invalid bare value"),
            ("value = [1", "unterminated array"),
            ("value = { key = 1", "unterminated inline table"),
            ("value = { key = }", "expected value"),
            ("value = { key =\n1 }", "expected value"),
        ])
    func rejectInvalidDocuments(source: String, reason: String) {
        #expect {
            try parse(source)
        } throws: { error in
            (error as? TOMLError)?.reason == reason
        }
    }

    @Test("Reject comment control characters")
    func rejectCommentControlCharacters() {
        #expect {
            try parse("# invalid \u{0007}")
        } throws: { error in
            (error as? TOMLError)?.reason == "control character is not allowed in comment"
        }
    }

    @Test("Reject standalone carriage returns")
    func rejectStandaloneCarriageReturns() {
        #expect {
            try parse("name = true\rnext = false")
        } throws: { error in
            (error as? TOMLError)?.reason == "carriage return must be followed by a line feed"
        }
    }

    @Test("Reject standalone carriage returns in folded multiline strings")
    func rejectStandaloneCarriageReturnsInFoldedMultilineStrings() {
        #expect {
            try parse("value = \"\"\"\\  \rnext\"\"\"")
        } throws: { error in
            guard let error = error as? TOMLError else {
                return false
            }
            return error.reason == "carriage return must be followed by a line feed"
                && error.line == 1
                && error.column == 15
        }
    }

    private func parse(_ source: String) throws -> TOMLDocument {
        var parser = TOMLDocumentParser(source)
        return try parser.parseDocument()
    }

    private func rootValue(_ name: String, in document: TOMLDocument) -> TOMLDocument.Value? {
        document.rootKeyValues.first(where: { $0.keyPath.components == [name] })?.value
    }

    private func scalar(_ value: TOMLDocument.Value?) -> Any? {
        switch value {
        case .string(let value):
            return value
        case .integer(let value):
            return value
        case .float(let value):
            return value
        case .boolean(let value):
            return value
        case .localDate(let value):
            return value
        case .localTime(let value):
            return value
        case .localDateTime(let value):
            return value
        case .offsetDateTime(let value):
            return value
        case .array, .inlineTable, nil:
            return nil
        }
    }
}
