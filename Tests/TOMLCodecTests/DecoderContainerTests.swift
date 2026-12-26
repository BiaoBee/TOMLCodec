//
//  DecoderContainerTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 20/12/2026.
//

import TOMLCodec
import Testing

@Suite("TOML decoder container tests")
struct DecoderContainerTests {
    private struct Item: Decodable, Equatable {
        let name: String
    }

    private enum Color: String, Decodable {
        case red, blue
    }

    private class Base: Decodable {
        let id: Int
    }

    private final class Child: Base {
        let name: String

        enum CodingKeys: String, CodingKey { case name }

        required init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            try super.init(from: container.superDecoder())
        }
    }

    private struct Greeting: Decodable {
        static let key = CodingUserInfoKey(rawValue: "greeting")!
        let text: String

        init(from decoder: any Decoder) throws {
            let name = try decoder.singleValueContainer().decode(String.self)
            text = "\(decoder.userInfo[Self.key] as? String ?? "") \(name)"
        }
    }

    @Test("Decode arrays, nested arrays and sets")
    func decodeArrays() throws {
        #expect(try DecoderTestSupport.decode([Int].self, from: "[1, 2]") == [1, 2])
        #expect(
            try DecoderTestSupport.decode([[String]].self, from: "[['a'], ['b', 'c']]") == [
                ["a"], ["b", "c"],
            ])
        #expect(try DecoderTestSupport.decode(Set<Int>.self, from: "[2, 1, 2]") == [1, 2])
    }

    @Test("Decode arrays of tables and inline tables")
    func decodeArrayOfTables() throws {
        let expected = [Item(name: "a"), Item(name: "b")]

        let tables = try TOMLDecoder().decode(
            DecoderTestSupport.Box<[Item]>.self,
            from: "[[value]]\nname = 'a'\n[[value]]\nname = 'b'")

        #expect(tables.value == expected)
        #expect(
            try DecoderTestSupport.decode([Item].self, from: "[{name = 'a'}, {name = 'b'}]")
                == expected)
    }

    @Test("Decode empty arrays and tables")
    func decodeEmptyArrayAndTable() throws {
        #expect(try DecoderTestSupport.decode([Int].self, from: "[]").isEmpty)
        #expect(try DecoderTestSupport.decode([String: Int].self, from: "{}").isEmpty)
    }

    @Test("Decode dictionaries, keeping their keys")
    func keepDictionaryKeys() throws {
        #expect(
            try DecoderTestSupport.decode([String: Int].self, from: "{some_key = 1}") == [
                "some_key": 1
            ])
        #expect(try DecoderTestSupport.decode([Int: String].self, from: "{1 = 'a'}") == [1: "a"])
    }

    @Test("Decode raw-value enums and optionals")
    func decodeSingleValues() throws {
        #expect(
            try DecoderTestSupport.decode([Color].self, from: "['red', 'blue']") == [.red, .blue])
        #expect(try DecoderTestSupport.decode(String?.self, from: "'a'") == "a")
        #expect(try DecoderTestSupport.decode([Int?].self, from: "[1]") == [1])
        #expect(throws: DecodingError.self) {
            try DecoderTestSupport.decode(Color.self, from: "'green'")
        }
    }

    @Test("Decode a superclass through superDecoder")
    func decodeInheritance() throws {
        let child = try DecoderTestSupport.decode(
            Child.self, from: "{name = 'a', super = {id = 7}}")

        #expect(child.name == "a")
        #expect(child.id == 7)
    }

    @Test("Pass userInfo to nested decoders")
    func passUserInfo() throws {
        var decoder = TOMLDecoder()
        decoder.userInfo[Greeting.key] = "hello"

        let box = try decoder.decode(DecoderTestSupport.Box<[Greeting]>.self, from: "value = ['a']")

        #expect(box.value.map(\.text) == ["hello a"])
    }

    @Test("Include array indexes in the key path")
    func reportIndexInKeyPath() {
        DecoderTestSupport.expectTypeMismatch(path: ["value", "Index 1", "name"]) {
            try DecoderTestSupport.decode([Item].self, from: "[{name = 'a'}, {name = 2}]")
        }
    }

    @Test("Reject a value that is not an array")
    func rejectNonArray() {
        #expect(throws: DecodingError.self) {
            try DecoderTestSupport.decode([Int].self, from: "1")
        }
    }
}
