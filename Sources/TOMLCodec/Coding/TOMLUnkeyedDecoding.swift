//
//  TOMLUnkeyedDecoding.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

/// Decodes the elements of a TOML array in order.
struct TOMLUnkeyedDecoding: UnkeyedDecodingContainer {
    let parent: TOMLDecoding
    let values: [any TOMLValue]
    private(set) var currentIndex = 0

    init(parent: TOMLDecoding, values: [any TOMLValue]) {
        self.parent = parent
        self.values = values
    }

    var codingPath: [any CodingKey] {
        parent.codingPath
    }

    var count: Int? {
        values.count
    }

    var isAtEnd: Bool {
        currentIndex >= values.count
    }

    /// TOML has no null, so an element is never nil.
    mutating func decodeNil() throws -> Bool {
        _ = try current()
        return false
    }

    mutating func decode<T: Decodable>(_ type: T.Type) throws -> T {
        try next { try $0.decode(type) }
    }

    mutating func nestedContainer<NestedKey: CodingKey>(
        keyedBy type: NestedKey.Type
    ) throws -> KeyedDecodingContainer<NestedKey> {
        try next { try $0.container(keyedBy: type) }
    }

    mutating func nestedUnkeyedContainer() throws -> any UnkeyedDecodingContainer {
        try next { try $0.unkeyedContainer() }
    }

    mutating func superDecoder() throws -> any Decoder {
        try next { $0 }
    }

    /// Reads the current element, and moves past it only if that succeeds.
    private mutating func next<Result>(
        _ read: (TOMLDecoding) throws -> Result
    ) throws -> Result {
        let result = try read(current())
        currentIndex += 1
        return result
    }

    private func current() throws -> TOMLDecoding {
        let key = TOMLCodingKey(intValue: currentIndex)
        guard !isAtEnd else {
            throw DecodingError.valueNotFound(
                Any.self,
                .init(codingPath: codingPath + [key], debugDescription: "no more elements")
            )
        }
        return try parent.child(values[currentIndex], at: key)
    }
}
