//
//  TOMLRobustnessTests.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation
import Testing

@testable import TOMLCodec

@Suite("TOML robustness tests")
struct TOMLRobustnessTests {
    @Test("Reject a header that redefines a table extended by a dotted key")
    func rejectHeaderAfterDottedKey() {
        let source = "[a.b.c]\n[a]\nb.d = 1\n[a.b]\ne = 2"
        #expect(throws: TOMLError(reason: "table is already defined", line: 4, column: 1)) {
            try TOML.table(from: source)
        }
    }

    private static let limit = TOMLConstants.maximumNestingDepth

    private static func arrays(_ depth: Int, around value: String = "1") -> String {
        "a = " + String(repeating: "[", count: depth) + value
            + String(repeating: "]", count: depth)
    }

    private static func inlineTables(_ depth: Int, around value: String = "1") -> String {
        String(repeating: "{a=", count: depth) + value + String(repeating: "}", count: depth)
    }

    private static func keyPath(_ parts: Int) -> String {
        Array(repeating: "k", count: parts).joined(separator: ".")
    }

    @Test("Accept nesting at the depth limit")
    func acceptNestingAtLimit() throws {
        _ = try TOML.table(from: Self.arrays(Self.limit))
        _ = try TOML.table(from: "a = " + Self.inlineTables(Self.limit))
        _ = try TOML.table(from: "\(Self.keyPath(Self.limit)) = 1")
        _ = try TOML.table(from: "[\(Self.keyPath(Self.limit))]")
    }

    @Test(
        "Reject nesting one level past the depth limit",
        arguments: [
            arrays(limit + 1),
            "a = " + inlineTables(limit + 1),
            "\(keyPath(limit + 1)) = 1",
            "[\(keyPath(limit + 1))]",
        ])
    func rejectNestingPastLimit(source: String) {
        #expect(throws: TOMLError.self) {
            try TOML.table(from: source)
        }
    }

    @Test("Parse the deepest accepted document on a small thread stack")
    func parseDeepestDocumentOnSmallStack() async {
        // A header, a dotted key, and inline tables each at the limit. The innermost
        // dotted key adds the most that can pass the value depth check.
        let key = Self.keyPath(Self.limit)
        let innermost = "{\(key) = 1}"
        let value = Self.inlineTables(Self.limit - 1, around: innermost)
        let source = "[\(key)]\n\(key) = \(value)"

        let parsed = await withCheckedContinuation { continuation in
            let thread = Thread {
                continuation.resume(returning: (try? TOML.table(from: source)) != nil)
            }
            thread.stackSize = 512 * 1024
            thread.start()
        }

        #expect(parsed)
    }

    private struct RecursiveValue: Decodable {
        private struct Key: CodingKey {
            let stringValue: String
            let intValue: Int? = nil

            init?(stringValue: String) {
                self.stringValue = stringValue
            }

            init?(intValue: Int) {
                return nil
            }
        }

        init(from decoder: any Decoder) throws {
            if (try? decoder.singleValueContainer().decode(Int.self)) != nil {
                return
            }
            if var array = try? decoder.unkeyedContainer() {
                while !array.isAtEnd {
                    _ = try array.decode(Self.self)
                }
            } else {
                let table = try decoder.container(keyedBy: Key.self)
                for key in table.allKeys {
                    _ = try table.decode(Self.self, forKey: key)
                }
            }
        }
    }

    private struct RecursiveAnyValue: Decodable {
        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            let scalarTypes: [any Decodable.Type] = [
                TOMLLocalDate.self, TOMLLocalTime.self, TOMLLocalDateTime.self,
                TOMLOffsetDateTime.self, Bool.self, Int64.self, Double.self, String.self,
            ]
            for type in scalarTypes {
                if (try? container.decode(type)) != nil {
                    return
                }
            }
            if (try? container.decode([Self].self)) == nil {
                _ = try container.decode([String: Self].self)
            }
        }
    }

    @Test("Limit decoding paths including keys and array indices")
    func limitDecodingPath() throws {
        let accepted = Self.arrays(Self.limit - 1)
        _ = try TOMLDecoder().decode([String: RecursiveValue].self, from: accepted)

        let rejected = Self.arrays(Self.limit)
        #expect {
            _ = try TOMLDecoder().decode([String: RecursiveValue].self, from: rejected)
        } throws: { error in
            guard case DecodingError.dataCorrupted(let context) = error else { return false }
            return context.codingPath.count == Self.limit + 1
        }
    }

    @Test("Reject deeply nested decoding on a small thread stack")
    func rejectDeepDecodingOnSmallStack() async {
        let key = Self.keyPath(Self.limit)
        let value = Self.inlineTables(Self.limit - 1, around: "{\(key) = 1}")
        let source = "[\(key)]\n\(key) = \(value)"
        let accepted = Self.arrays(Self.limit - 1)

        let rejected = await withCheckedContinuation { continuation in
            let thread = Thread {
                do {
                    _ = try TOMLDecoder().decode([String: RecursiveValue].self, from: accepted)
                    _ = try TOMLDecoder().decode([String: RecursiveAnyValue].self, from: accepted)
                    _ = try TOMLDecoder().decode([String: RecursiveAnyValue].self, from: source)
                    continuation.resume(returning: false)
                } catch DecodingError.dataCorrupted(let context) {
                    continuation.resume(returning: context.codingPath.count == Self.limit + 1)
                } catch {
                    continuation.resume(returning: false)
                }
            }
            thread.stackSize = 512 * 1024
            thread.start()
        }

        #expect(rejected)
    }

    @Test("Skip a leading byte-order mark")
    func skipLeadingByteOrderMark() throws {
        let table = try TOML.table(from: "\u{FEFF}a = 1")

        #expect(table["a"] as? Int64 == 1)
        #expect(throws: TOMLError(reason: "expected value", line: 1, column: 4)) {
            try TOML.table(from: "\u{FEFF}a =")
        }
    }

    @Test(
        "Reject a byte-order mark after the start",
        arguments: ["\u{FEFF}\u{FEFF}a = 1", "a = 1\n\u{FEFF}b = 2"])
    func rejectMisplacedByteOrderMark(source: String) {
        #expect(throws: TOMLError.self) {
            try TOML.table(from: source)
        }
    }

    @Test("Keep every element of a large array of tables in order")
    func composeLargeArrayOfTables() throws {
        let source = (0..<20_000).map { "[[a]]\nx = \($0)" }.joined(separator: "\n")

        let tables = try #require(try TOML.table(from: source)["a"] as? TOMLArrayOfTables)

        #expect(tables.compactMap { $0["x"] as? Int64 } == Array(0..<20_000))
    }

    /// A named input, so that test logs show the name instead of the long source.
    struct Input: CustomTestStringConvertible, Sendable {
        let testDescription: String
        let source: String
    }

    private static let excessiveSources: [Input] = {
        let longKey: [String] = Array(repeating: "k", count: 100_000)
        let arrays: String = "a = " + String(repeating: "[", count: 100_000)
        let inlineTables: String = "a = " + String(repeating: "{a=", count: 100_000)
        let dottedInlineTables: String = "a = " + String(repeating: "{b.c=", count: 100) + "1"
        let dottedKey: String =
            longKey.prefix(TOMLConstants.maximumNestingDepth + 1).joined(separator: ".") + " = 1"
        let header: String = "[" + longKey.joined(separator: ".") + "]"
        return [
            Input(testDescription: "arrays", source: arrays),
            Input(testDescription: "inline tables", source: inlineTables),
            Input(testDescription: "dotted keys in inline tables", source: dottedInlineTables),
            Input(testDescription: "dotted key", source: dottedKey),
            Input(testDescription: "table header", source: header),
        ]
    }()

    @Test("Reject nesting beyond the depth limit", arguments: excessiveSources)
    func rejectExcessiveNesting(input: Input) {
        #expect(throws: TOMLError.self) {
            try TOML.table(from: input.source)
        }
    }
}
