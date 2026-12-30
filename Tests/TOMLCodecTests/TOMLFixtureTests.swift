//
//  TOMLFixtureTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 01/06/2026.
//

import Foundation
import Testing

@testable import TOMLCodec

@Suite("TOML fixture tests")
struct TOMLFixtureTests {
    @Test("Compare valid fixtures with expected JSON")
    func compareValidFixturesWithExpectedJSON() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "valid")
        #expect(fixtures.count == 214)
        for fixture in fixtures {
            do {
                let table = try TOML.table(from: fixture.source())
                let actual = try FixtureJSON.encode(
                    table: table
                )
                let expected = try fixture.expectedJSON()
                #expect(
                    fixtureJSONEquals(actual, expected),
                    "\(fixture.path): expected \(fixtureJSONDescription(expected)), got \(fixtureJSONDescription(actual))"
                )
            } catch {
                #expect(Bool(false), "\(fixture.path): \(error)")
            }
        }
    }

    @Test("Decode valid fixtures with TOMLDecoder")
    func decodeValidFixtures() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "valid")
        #expect(fixtures.count == 214)
        for fixture in fixtures {
            do {
                let decoded = try TOMLDecoder().decode(
                    [String: AnyTOMLValue].self, from: Data(contentsOf: fixture.url))
                let actual = try FixtureJSON.encode(table: decoded.mapValues(\.value))
                let expected = try fixture.expectedJSON()
                #expect(
                    fixtureJSONEquals(actual, expected),
                    "\(fixture.path): expected \(fixtureJSONDescription(expected)), got \(fixtureJSONDescription(actual))"
                )
            } catch {
                #expect(Bool(false), "\(fixture.path): \(error)")
            }
        }
    }

    @Test("Reject syntax-invalid fixtures")
    func rejectSyntaxInvalidFixtures() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "invalid")
            .filter { !Self.deferredCompositionFixtures.contains($0.path) }
            .filter { !Self.decoderBoundaryFixtures.contains($0.path) }
        #expect(fixtures.count == 397)
        for fixture in fixtures {
            let source = try fixture.source()
            var didThrow = false
            do {
                var parser = TOMLDocumentParser(source)
                _ = try parser.parseDocument()
            } catch {
                didThrow = true
            }
            #expect(didThrow, "\(fixture.path): expected parse error")
        }
    }

    @Test("Reject semantic-invalid fixtures")
    func rejectSemanticInvalidFixtures() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "invalid")
            .filter { Self.deferredCompositionFixtures.contains($0.path) }
        #expect(fixtures.count == Self.deferredCompositionFixtures.count)
        for fixture in fixtures {
            var didThrow = false
            do {
                _ = try TOML.table(from: fixture.source())
            } catch {
                didThrow = true
            }
            #expect(didThrow, "\(fixture.path): expected composition error")
        }
    }

    @Test("Reject invalid UTF-8 fixtures")
    func rejectInvalidUTF8Fixtures() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "invalid")
            .filter { Self.decoderBoundaryFixtures.contains($0.path) }
        #expect(fixtures.count == 11)
        for fixture in fixtures {
            let data = try Data(contentsOf: fixture.url)
            #expect(throws: DecodingError.self, "\(fixture.path)") {
                try TOMLDecoder().decode([String: String].self, from: data)
            }
        }
    }

    // TOMLDocumentParser preserves source declarations for a separate semantic
    // composition phase. These fixtures become errors during that phase.
    private static let deferredCompositionFixtures: Set<String> = [
        "invalid/array/extend-defined-aot.toml",
        "invalid/array/extending-table.toml",
        "invalid/array/tables-01.toml",
        "invalid/array/tables-02.toml",
        "invalid/inline-table/duplicate-key-01.toml",
        "invalid/inline-table/duplicate-key-02.toml",
        "invalid/inline-table/duplicate-key-03.toml",
        "invalid/inline-table/duplicate-key-04.toml",
        "invalid/inline-table/overwrite-01.toml",
        "invalid/inline-table/overwrite-02.toml",
        "invalid/inline-table/overwrite-03.toml",
        "invalid/inline-table/overwrite-04.toml",
        "invalid/inline-table/overwrite-05.toml",
        "invalid/inline-table/overwrite-06.toml",
        "invalid/inline-table/overwrite-07.toml",
        "invalid/inline-table/overwrite-08.toml",
        "invalid/inline-table/overwrite-09.toml",
        "invalid/inline-table/overwrite-10.toml",
        "invalid/key/dotted-redefine-table-01.toml",
        "invalid/key/dotted-redefine-table-02.toml",
        "invalid/key/duplicate-keys-01.toml",
        "invalid/key/duplicate-keys-02.toml",
        "invalid/key/duplicate-keys-03.toml",
        "invalid/key/duplicate-keys-04.toml",
        "invalid/key/duplicate-keys-05.toml",
        "invalid/key/duplicate-keys-06.toml",
        "invalid/key/duplicate-keys-07.toml",
        "invalid/key/duplicate-keys-08.toml",
        "invalid/key/duplicate-keys-09.toml",
        "invalid/spec-1.1.0/common-46-0.toml",
        "invalid/spec-1.1.0/common-46-1.toml",
        "invalid/spec-1.1.0/common-49-0.toml",
        "invalid/spec-1.1.0/common-50-0.toml",
        "invalid/table/append-with-dotted-keys-01.toml",
        "invalid/table/append-with-dotted-keys-02.toml",
        "invalid/table/append-with-dotted-keys-03.toml",
        "invalid/table/append-with-dotted-keys-04.toml",
        "invalid/table/append-with-dotted-keys-05.toml",
        "invalid/table/append-with-dotted-keys-06.toml",
        "invalid/table/append-with-dotted-keys-07.toml",
        "invalid/table/append-with-dotted-keys-08.toml",
        "invalid/table/array-implicit.toml",
        "invalid/table/duplicate-key-01.toml",
        "invalid/table/duplicate-key-02.toml",
        "invalid/table/duplicate-key-03.toml",
        "invalid/table/duplicate-key-04.toml",
        "invalid/table/duplicate-key-05.toml",
        "invalid/table/duplicate-key-06.toml",
        "invalid/table/duplicate-key-07.toml",
        "invalid/table/duplicate-key-08.toml",
        "invalid/table/duplicate-key-09.toml",
        "invalid/table/duplicate-key-10.toml",
        "invalid/table/overwrite-array-in-parent.toml",
        "invalid/table/overwrite-bool-with-array.toml",
        "invalid/table/overwrite-with-deep-table.toml",
        "invalid/table/redefine-01.toml",
        "invalid/table/redefine-02.toml",
        "invalid/table/redefine-03.toml",
        "invalid/table/super-twice.toml",
    ]

    // TOMLDocumentParser accepts String. These malformed UTF-8 fixtures become
    // errors in TOMLDecoder's Data input, before source parsing begins.
    private static let decoderBoundaryFixtures: Set<String> = [
        "invalid/encoding/bad-codepoint.toml",
        "invalid/encoding/bad-utf8-at-end.toml",
        "invalid/encoding/bad-utf8-in-array.toml",
        "invalid/encoding/bad-utf8-in-comment.toml",
        "invalid/encoding/bad-utf8-in-multiline.toml",
        "invalid/encoding/bad-utf8-in-multiline-literal.toml",
        "invalid/encoding/bad-utf8-in-string.toml",
        "invalid/encoding/bad-utf8-in-string-literal.toml",
        "invalid/encoding/bom-not-at-start-01.toml",
        "invalid/encoding/bom-not-at-start-02.toml",
        "invalid/encoding/utf16-bom.toml",
    ]
}

/// Any TOML value, decoded as whichever type accepts it.
private struct AnyTOMLValue: Decodable {
    let value: any TOMLValue

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let scalarTypes: [any (Decodable & TOMLValue).Type] = [
            TOMLLocalDate.self, TOMLLocalTime.self, TOMLLocalDateTime.self,
            TOMLOffsetDateTime.self, Bool.self, Int64.self, Double.self, String.self,
        ]
        for type in scalarTypes {
            if let scalar = try? container.decode(type) {
                value = scalar
                return
            }
        }
        if let array = try? container.decode([AnyTOMLValue].self) {
            value = array.map(\.value)
        } else {
            value = try container.decode([String: AnyTOMLValue].self).mapValues(\.value)
        }
    }
}

private struct TOMLTestFixture {
    let path: String
    let url: URL

    static func fixtures(in group: String) throws -> [Self] {
        let manifestURL = try #require(
            Bundle.module.url(
                forResource: "files-toml-1.1.0",
                withExtension: nil,
                subdirectory: "Fixtures/toml-test-v2.2.0/tests"
            )
        )
        let testsURL = manifestURL.deletingLastPathComponent()
        return try String(contentsOf: manifestURL, encoding: .utf8)
            .split(separator: "\n")
            .map(String.init)
            .filter { $0.hasPrefix("\(group)/") && $0.hasSuffix(".toml") }
            .map { path in
                Self(path: path, url: testsURL.appending(path: path))
            }
    }

    func expectedJSON() throws -> Any {
        let jsonURL = url.deletingPathExtension().appendingPathExtension("json")
        let data = try Data(contentsOf: jsonURL)
        return try JSONSerialization.jsonObject(with: data)
    }

    func source() throws -> String {
        let data = try Data(contentsOf: url)
        return try #require(String(data: data, encoding: .utf8))
    }
}

private enum FixtureJSON {
    static func encode(table: TOMLTable) throws -> Any {
        try table.mapValues { try encode(value: $0) }
    }

    private static func encode(value: any TOMLValue) throws -> Any {
        switch value {
        case let value as String:
            return tagged(type: "string", value: value)
        case let value as Int64:
            return tagged(type: "integer", value: String(value))
        case let value as Double:
            return tagged(type: "float", value: formattedFloat(value))
        case let value as Bool:
            return tagged(type: "bool", value: value ? "true" : "false")
        case let value as TOMLLocalDate:
            return tagged(type: "date-local", value: try TOMLDateTimeFormatter.format(value))
        case let value as TOMLLocalTime:
            return tagged(type: "time-local", value: try TOMLDateTimeFormatter.format(value))
        case let value as TOMLLocalDateTime:
            return tagged(
                type: "datetime-local",
                value: try TOMLDateTimeFormatter.format(value)
            )
        case let value as TOMLOffsetDateTime:
            return tagged(type: "datetime", value: try TOMLDateTimeFormatter.format(value))
        case let value as TOMLArray:
            return try value.map { try encode(value: $0) }
        case let value as TOMLTable:
            return try encode(table: value)
        case let value as TOMLArrayOfTables:
            return try value.map { entries in
                try encode(table: entries)
            }
        default:
            throw SemanticValueError.unsupported(String(describing: type(of: value)))
        }
    }

    private static func tagged(type: String, value: String) -> [String: String] {
        ["type": type, "value": value]
    }

    private static func formattedFloat(_ value: Double) -> String {
        if value.isNaN {
            return "nan"
        }
        if value == .infinity {
            return "inf"
        }
        if value == -.infinity {
            return "-inf"
        }
        if value == 0 {
            return value.sign == .minus ? "-0" : "0"
        }
        return String(value)
    }

    enum SemanticValueError: Error {
        case unsupported(String)
    }
}

private func fixtureJSONEquals(_ lhs: Any, _ rhs: Any) -> Bool {
    if let lhs = lhs as? [String: Any], let rhs = rhs as? [String: Any] {
        if let lhsTag = fixtureJSONTag(lhs), let rhsTag = fixtureJSONTag(rhs) {
            return fixtureJSONTagsEqual(lhsTag, rhsTag)
        }
        guard lhs.keys == rhs.keys else {
            return false
        }
        return lhs.allSatisfy { key, value in
            rhs[key].map { fixtureJSONEquals(value, $0) } == true
        }
    }

    if let lhs = lhs as? [Any], let rhs = rhs as? [Any] {
        guard lhs.count == rhs.count else {
            return false
        }
        return zip(lhs, rhs).allSatisfy { fixtureJSONEquals($0, $1) }
    }

    return false
}

private func fixtureJSONDescription(_ value: Any) -> String {
    if let dictionary = value as? [String: Any] {
        let body = dictionary.keys.sorted()
            .map { "\($0): \(fixtureJSONDescription(dictionary[$0]!))" }
            .joined(separator: ", ")
        return "{\(body)}"
    }

    if let array = value as? [Any] {
        return "[\(array.map(fixtureJSONDescription).joined(separator: ", "))]"
    }

    return String(describing: value).debugDescription
}

private func fixtureJSONTag(_ value: [String: Any]) -> (type: String, value: String)? {
    guard value.count == 2,
        let type = value["type"] as? String,
        let value = value["value"] as? String
    else {
        return nil
    }
    return (type, value)
}

private func fixtureJSONTagsEqual(
    _ lhs: (type: String, value: String),
    _ rhs: (type: String, value: String)
) -> Bool {
    guard lhs.type == rhs.type else {
        return false
    }

    if lhs.type == "float" {
        return fixtureJSONFloatsEqual(lhs.value, rhs.value)
    }

    if fixtureJSONDateTimeTypes.contains(lhs.type) {
        return fixtureJSONDateTimesEqual(lhs.value, rhs.value)
    }

    return lhs.value == rhs.value
}

private let fixtureJSONDateTimeTypes: Set<String> = [
    "datetime",
    "datetime-local",
    "date-local",
    "time-local",
]

private func fixtureJSONDateTimesEqual(_ lhs: String, _ rhs: String) -> Bool {
    (try? TOMLDateTimeFormatter.parse(lhs)) == (try? TOMLDateTimeFormatter.parse(rhs))
}

private func fixtureJSONFloatsEqual(_ lhs: String, _ rhs: String) -> Bool {
    guard let lhsValue = Double(lhs), let rhsValue = Double(rhs) else {
        return false
    }
    if lhsValue.isNaN || rhsValue.isNaN {
        return lhsValue.isNaN && rhsValue.isNaN
    }
    if lhsValue == 0 && rhsValue == 0 {
        return lhsValue.sign == rhsValue.sign
    }
    return lhsValue == rhsValue
}
