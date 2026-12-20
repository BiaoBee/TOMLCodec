//
//  DecoderScalarTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 20/12/2026.
//

import TOMLCodec
import Testing

@Suite("TOML decoder scalar tests")
struct DecoderScalarTests {
    private struct Server: Decodable, Equatable {
        let host: String
        let port: UInt16
        let secure: Bool
        let ratio: Double
        let note: String?
    }

    private struct Config: Decodable, Equatable {
        let title: String
        let server: Server
    }

    private struct Box<Value: Decodable>: Decodable {
        let value: Value
    }

    @Test("Decode a nested struct, ignoring unknown keys")
    func decodeNestedStruct() throws {
        let source = """
            title = "demo"
            unknown = 1

            [server]
            host = "localhost"
            port = 8080
            secure = true
            ratio = 0.5
            """

        let config = try TOMLDecoder().decode(Config.self, from: source)

        #expect(
            config
                == Config(
                    title: "demo",
                    server: Server(
                        host: "localhost", port: 8080, secure: true, ratio: 0.5, note: nil)))
    }

    @Test("Reject a type mismatch for every primitive")
    func rejectTypeMismatch() {
        expectTypeMismatch(String.self, from: "1")
        expectTypeMismatch(Bool.self, from: "1")
        expectTypeMismatch(Double.self, from: "'1.0'")
        expectTypeMismatch(Float.self, from: "'1.0'")
        expectTypeMismatch(Int.self, from: "1.0")
        expectTypeMismatch(Int8.self, from: "'1'")
        expectTypeMismatch(Int16.self, from: "true")
        expectTypeMismatch(Int32.self, from: "1.0")
        expectTypeMismatch(Int64.self, from: "1.0")
        expectTypeMismatch(UInt.self, from: "1.0")
        expectTypeMismatch(UInt8.self, from: "1.0")
        expectTypeMismatch(UInt16.self, from: "1.0")
        expectTypeMismatch(UInt32.self, from: "1.0")
        expectTypeMismatch(UInt64.self, from: "1.0")
    }

    @Test("Decode the limits of each integer width and reject one past them")
    func rejectOutOfRangeIntegers() throws {
        try expectLimits(Int8.self)
        try expectLimits(Int16.self)
        try expectLimits(Int32.self)
        try expectLimits(UInt8.self)
        try expectLimits(UInt16.self)
        try expectLimits(UInt32.self)
        #expect(try decode(Int64.self, from: "\(Int64.min)") == .min)
        #expect(try decode(UInt64.self, from: "\(Int64.max)") == UInt64(Int64.max))
        #expect(throws: DecodingError.self) {
            try decode(UInt.self, from: "-1")
        }
    }

    @Test("Reject an integer for a Double")
    func rejectIntegerForDouble() {
        expectTypeMismatch(Double.self, from: "1")
    }

    @Test("Round to Float, and reject a value too large for it")
    func decodeFloat() throws {
        #expect(try decode(Float.self, from: "0.1") == 0.1)
        #expect(try decode(Float.self, from: "inf") == .infinity)
        #expect(throws: DecodingError.self) {
            try decode(Float.self, from: "1e40")
        }
    }

    @Test("Report the full key path")
    func reportKeyPath() {
        let source = "title = 'x'\n[server]\nhost = 'h'\nport = 70000\nsecure = true\nratio = 1.0"

        #expect {
            try TOMLDecoder().decode(Config.self, from: source)
        } throws: { error in
            guard case DecodingError.dataCorrupted(let context) = error else {
                return false
            }
            return context.codingPath.map(\.stringValue) == ["server", "port"]
        }
    }

    @Test("Report a missing key")
    func reportMissingKey() {
        #expect {
            try TOMLDecoder().decode(Config.self, from: "title = 'x'")
        } throws: { error in
            guard case DecodingError.keyNotFound(let key, _) = error else {
                return false
            }
            return key.stringValue == "server"
        }
    }

    private struct Flattened: Decodable {
        let port: Int

        enum RootKeys: String, CodingKey { case server }
        enum ServerKeys: String, CodingKey { case port }

        init(from decoder: any Decoder) throws {
            let root = try decoder.container(keyedBy: RootKeys.self)
            let server = try root.nestedContainer(keyedBy: ServerKeys.self, forKey: .server)
            port = try server.decode(Int.self, forKey: .port)
        }
    }

    @Test("Decode a present optional, and reject one of the wrong type")
    func decodeOptional() throws {
        let server = "host = 'h'\nport = 1\nsecure = true\nratio = 1.0"

        let decoded = try TOMLDecoder().decode(Server.self, from: "\(server)\nnote = 'n'")

        #expect(decoded.note == "n")
        expectPath(["note"]) {
            try TOMLDecoder().decode(Server.self, from: "\(server)\nnote = 1")
        }
    }

    @Test("Decode through a nested container")
    func decodeNestedContainer() throws {
        let decoded = try TOMLDecoder().decode(Flattened.self, from: "[server]\nport = 80")

        #expect(decoded.port == 80)
        expectPath(["server", "port"]) {
            try TOMLDecoder().decode(Flattened.self, from: "[server]\nport = 'x'")
        }
    }

    @Test("Report where a nested key is missing")
    func reportNestedMissingKey() {
        #expect {
            try TOMLDecoder().decode(Config.self, from: "title = 'x'\n[server]\nhost = 'h'")
        } throws: { error in
            guard case DecodingError.keyNotFound(let key, let context) = error else {
                return false
            }
            return key.stringValue == "port" && context.codingPath.map(\.stringValue) == ["server"]
        }
    }

    @Test("Reject 128-bit integers on every path")
    func rejectWideIntegers() {
        guard #available(macOS 15, iOS 18, tvOS 18, watchOS 11, visionOS 2, *) else {
            return
        }
        struct Wide: Decodable {
            let value: Int128
        }

        #expect(throws: DecodingError.self) {
            try TOMLDecoder().decode(Wide.self, from: "value = 1")
        }
        #expect(throws: DecodingError.self) {
            try decode(Int128.self, from: "1")
        }
        #expect {
            try decode(UInt128.self, from: "1")
        } throws: { error in
            guard case DecodingError.dataCorrupted(let context) = error else {
                return false
            }
            return context.debugDescription == "UInt128 is not supported"
                && context.codingPath.map(\.stringValue) == ["value"]
        }
    }

    @Test("Throw TOMLError for invalid TOML")
    func throwTOMLErrorForSyntax() {
        #expect(throws: TOMLError.self) {
            try TOMLDecoder().decode(Config.self, from: "title =")
        }
    }

    private func decode<Value: Decodable>(_ type: Value.Type, from text: String) throws -> Value {
        try TOMLDecoder().decode(Box<Value>.self, from: "value = \(text)").value
    }

    private func expectTypeMismatch<Value: Decodable>(_ type: Value.Type, from text: String) {
        #expect("\(type) from \(text)") {
            try decode(type, from: text)
        } throws: { error in
            if case DecodingError.typeMismatch = error {
                return true
            }
            return false
        }
    }

    private func expectPath(_ path: [String], _ body: () throws -> some Any) {
        #expect {
            _ = try body()
        } throws: { error in
            guard case DecodingError.typeMismatch(_, let context) = error else {
                return false
            }
            return context.codingPath.map(\.stringValue) == path
        }
    }

    private func expectLimits<Value: FixedWidthInteger & Decodable>(_ type: Value.Type) throws {
        #expect(try decode(type, from: "\(type.min)") == type.min)
        #expect(try decode(type, from: "\(type.max)") == type.max)
        for value in [Int64(type.min) - 1, Int64(type.max) + 1] {
            #expect(throws: DecodingError.self) {
                try decode(type, from: "\(value)")
            }
        }
    }
}
