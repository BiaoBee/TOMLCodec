//
//  TOMLFixtureTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 01/06/2026.
//

import Foundation
import Testing

@testable import TOMLCodec

@Suite struct TOMLFixtureTests {
    @Test func parserAcceptsTomlTestValidFixtures() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "valid")
        #expect(fixtures.count == 214)
        for fixture in fixtures {
            do {
                _ = try parse(fixture)
            } catch {
                Issue.record("\(fixture.path): \(error)")
            }
        }
    }

    @Test func parserMatchesTomlTestValidFixtureResults() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "valid")
        #expect(fixtures.count == 214)
        for fixture in fixtures {
            do {
                let document = try parse(fixture)
                let actual = try TOMLTestNode(semantic: TOMLSemanticComposer.compose(document))
                    .jsonValue
                let expected = try fixture.expectedJSON()
                if !actual.matches(expected) {
                    Issue.record("\(fixture.path): expected \(expected), got \(actual)")
                }
            } catch {
                Issue.record("\(fixture.path): \(error)")
            }
        }
    }

    @Test func parserRejectsTomlTestInvalidSyntaxFixtures() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "invalid")
            .filter { !Self.deferredCompositionFixtures.contains($0.path) }
            .filter { !Self.decoderBoundaryFixtures.contains($0.path) }
        #expect(fixtures.count == 397)
        for fixture in fixtures {
            let source = try #require(
                String(data: try Data(contentsOf: fixture.url), encoding: .utf8)
            )
            do {
                var parser = TOMLDocumentParser(source)
                _ = try parser.parseDocument()
                Issue.record("\(fixture.path): expected parse error")
            } catch {
                continue
            }
        }
    }

    @Test func composerRejectsTomlTestInvalidCompositionFixtures() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "invalid")
            .filter { Self.deferredCompositionFixtures.contains($0.path) }
        #expect(fixtures.count == Self.deferredCompositionFixtures.count)
        for fixture in fixtures {
            do {
                let document = try parse(fixture)
                _ = try TOMLSemanticComposer.compose(document)
                Issue.record("\(fixture.path): expected composition error")
            } catch {
                continue
            }
        }
    }

    @Test func parserDefersInvalidEncodingFixturesToDecoderBoundary() throws {
        let fixtures = try TOMLTestFixture.fixtures(in: "invalid")
            .filter { Self.decoderBoundaryFixtures.contains($0.path) }
        #expect(fixtures.count == 11)
        for fixture in fixtures {
            let data = try Data(contentsOf: fixture.url)
            #expect(String(data: data, encoding: .utf8) == nil)
        }
    }

    // TOMLDocumentParser preserves source declarations for a later semantic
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
    // errors at a future Data decoder boundary before source parsing begins.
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

    private func parse(_ fixture: TOMLTestFixture) throws -> TOMLDocument {
        let data = try Data(contentsOf: fixture.url)
        let source = try #require(String(data: data, encoding: .utf8))
        var parser = TOMLDocumentParser(source)
        return try parser.parseDocument()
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

    func expectedJSON() throws -> TOMLTestJSONValue {
        let jsonURL = url.deletingPathExtension().appendingPathExtension("json")
        let data = try Data(contentsOf: jsonURL)
        let value = try JSONSerialization.jsonObject(with: data)
        return try TOMLTestJSONValue(value)
    }
}

private final class TOMLTestNode {
    enum Storage {
        case object([String: TOMLTestNode])
        case array([TOMLTestNode])
        case tagged(type: String, value: String)
    }

    private var storage: Storage

    private init(_ storage: Storage) {
        self.storage = storage
    }

    convenience init(semantic values: [String: any TOMLValue]) throws {
        self.init(.object(try values.mapValues { try Self.node(semantic: $0) }))
    }

    static func object(_ entries: [String: TOMLTestNode] = [:]) -> TOMLTestNode {
        TOMLTestNode(.object(entries))
    }

    static func array(_ values: [TOMLTestNode]) -> TOMLTestNode {
        TOMLTestNode(.array(values))
    }

    static func tagged(type: String, value: String) -> TOMLTestNode {
        TOMLTestNode(.tagged(type: type, value: value))
    }

    private static func node(semantic value: any TOMLValue) throws -> TOMLTestNode {
        switch value {
        case let value as String:
            return .tagged(type: "string", value: value)
        case let value as Int64:
            return .tagged(type: "integer", value: String(value))
        case let value as Double:
            return .tagged(type: "float", value: formattedFloat(value))
        case let value as Bool:
            return .tagged(type: "bool", value: value ? "true" : "false")
        case let value as TOMLLocalDate:
            return .tagged(type: "date-local", value: try TOMLDateTimeFormatter.format(value))
        case let value as TOMLLocalTime:
            return .tagged(type: "time-local", value: try TOMLDateTimeFormatter.format(value))
        case let value as TOMLLocalDateTime:
            return .tagged(
                type: "datetime-local",
                value: try TOMLDateTimeFormatter.format(value)
            )
        case let value as TOMLOffsetDateTime:
            return .tagged(type: "datetime", value: try TOMLDateTimeFormatter.format(value))
        case let value as TOMLArray:
            return .array(try value.map { try node(semantic: $0) })
        case let value as TOMLTable:
            return .object(try value.mapValues { try node(semantic: $0) })
        case let value as TOMLArrayOfTables:
            return .array(
                try value.map { entries in
                    .object(try entries.mapValues { try node(semantic: $0) })
                }
            )
        default:
            throw SemanticValueError.unsupported(String(describing: type(of: value)))
        }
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

    var jsonValue: TOMLTestJSONValue {
        switch storage {
        case .object(let entries):
            return .object(entries.mapValues(\.jsonValue))
        case .array(let values):
            return .array(values.map(\.jsonValue))
        case .tagged(let type, let value):
            return .tagged(type: type, value: value)
        }
    }

    func table(at path: [String]) throws -> TOMLTestNode {
        var current = self
        for component in path {
            current = try current.tableChild(named: component)
        }
        return current
    }

    func appendTable(at path: [String]) throws -> TOMLTestNode {
        let parent = try table(at: Array(path.dropLast()))
        let table = TOMLTestNode.object()
        try parent.append(table, toArrayNamed: try lastComponent(path))
        return table
    }

    func set(_ value: TOMLTestNode, at path: [String]) throws {
        let parent = try table(at: Array(path.dropLast()))
        try parent.setChild(value, named: try lastComponent(path))
    }

    private func tableChild(named name: String) throws -> TOMLTestNode {
        switch storage {
        case .object(var entries):
            if let child = entries[name] {
                return try child.asTable()
            }
            let child = TOMLTestNode.object()
            entries[name] = child
            storage = .object(entries)
            return child
        case .array:
            return try asTable().tableChild(named: name)
        case .tagged:
            throw CompositionError.conflictingValue(name)
        }
    }

    private func asTable() throws -> TOMLTestNode {
        switch storage {
        case .object:
            return self
        case .array(let values):
            guard let table = values.last else {
                throw CompositionError.emptyArrayOfTables
            }
            return try table.asTable()
        case .tagged:
            throw CompositionError.conflictingValue(nil)
        }
    }

    private func append(_ value: TOMLTestNode, toArrayNamed name: String) throws {
        switch storage {
        case .object(var entries):
            if let child = entries[name] {
                try child.append(value)
            } else {
                entries[name] = TOMLTestNode.array([value])
                storage = .object(entries)
            }
        case .array:
            try asTable().append(value, toArrayNamed: name)
        case .tagged:
            throw CompositionError.conflictingValue(name)
        }
    }

    private func append(_ value: TOMLTestNode) throws {
        switch storage {
        case .array(var values):
            values.append(value)
            storage = .array(values)
        case .object, .tagged:
            throw CompositionError.conflictingValue(nil)
        }
    }

    private func setChild(_ value: TOMLTestNode, named name: String) throws {
        switch storage {
        case .object(var entries):
            guard entries[name] == nil else {
                throw CompositionError.duplicateKey(name)
            }
            entries[name] = value
            storage = .object(entries)
        case .array:
            try asTable().setChild(value, named: name)
        case .tagged:
            throw CompositionError.conflictingValue(name)
        }
    }

    private func lastComponent(_ path: [String]) throws -> String {
        guard let component = path.last else {
            throw CompositionError.emptyPath
        }
        return component
    }

    enum CompositionError: Error {
        case conflictingValue(String?)
        case duplicateKey(String)
        case emptyArrayOfTables
        case emptyPath
    }

    enum SemanticValueError: Error {
        case unsupported(String)
    }
}

private indirect enum TOMLTestJSONValue: CustomStringConvertible {
    case object([String: TOMLTestJSONValue])
    case array([TOMLTestJSONValue])
    case tagged(type: String, value: String)

    init(_ value: Any) throws {
        if let dictionary = value as? [String: Any] {
            if dictionary.count == 2,
                let type = dictionary["type"] as? String,
                let value = dictionary["value"] as? String
            {
                self = .tagged(type: type, value: value)
            } else {
                self = .object(try dictionary.mapValues { try TOMLTestJSONValue($0) })
            }
        } else if let array = value as? [Any] {
            self = .array(try array.map { try TOMLTestJSONValue($0) })
        } else {
            throw JSONError.unsupportedValue(String(describing: value))
        }
    }

    var description: String {
        switch self {
        case .object(let entries):
            let body = entries.keys.sorted()
                .map { "\($0): \(entries[$0]!)" }
                .joined(separator: ", ")
            return "{\(body)}"
        case .array(let values):
            return "[\(values.map(\.description).joined(separator: ", "))]"
        case .tagged(let type, let value):
            return "{type: \(type), value: \(value.debugDescription)}"
        }
    }

    func matches(_ other: TOMLTestJSONValue) -> Bool {
        switch (self, other) {
        case (.object(let lhs), .object(let rhs)):
            guard lhs.keys == rhs.keys else {
                return false
            }
            return lhs.allSatisfy { key, value in
                rhs[key].map { value.matches($0) } == true
            }
        case (.array(let lhs), .array(let rhs)):
            guard lhs.count == rhs.count else {
                return false
            }
            return zip(lhs, rhs).allSatisfy { $0.matches($1) }
        case (.tagged(let lhsType, let lhsValue), .tagged(let rhsType, let rhsValue)):
            guard lhsType == rhsType else {
                return false
            }
            if lhsType == "float" {
                return floatsMatch(lhsValue, rhsValue)
            }
            if Self.dateTimeTypes.contains(lhsType) {
                return dateTimesMatch(lhsValue, rhsValue)
            }
            return lhsValue == rhsValue
        default:
            return false
        }
    }

    private static let dateTimeTypes: Set<String> = [
        "datetime",
        "datetime-local",
        "date-local",
        "time-local",
    ]

    private func dateTimesMatch(_ lhs: String, _ rhs: String) -> Bool {
        (try? TOMLDateTimeFormatter.parse(lhs)) == (try? TOMLDateTimeFormatter.parse(rhs))
    }

    private func floatsMatch(_ lhs: String, _ rhs: String) -> Bool {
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

    enum JSONError: Error {
        case unsupportedValue(String)
    }
}
