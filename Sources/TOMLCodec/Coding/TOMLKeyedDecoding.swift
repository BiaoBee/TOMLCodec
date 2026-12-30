//
//  TOMLKeyedDecoding.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

/// Decodes the entries of a TOML table.
struct TOMLKeyedDecoding<Key: CodingKey>: KeyedDecodingContainerProtocol {
    let parent: TOMLDecoding
    let table: TOMLTable

    var codingPath: [any CodingKey] {
        parent.codingPath
    }

    var allKeys: [Key] {
        table.keys.compactMap { Key(stringValue: $0) }
    }

    func contains(_ key: Key) -> Bool {
        table[key.stringValue] != nil
    }

    /// TOML has no null, so a present value is never nil.
    func decodeNil(forKey key: Key) throws -> Bool {
        _ = try decoding(forKey: key)
        return false
    }

    func decode<T: Decodable>(_ type: T.Type, forKey key: Key) throws -> T {
        try decoding(forKey: key).decode(type)
    }

    func nestedContainer<NestedKey: CodingKey>(
        keyedBy type: NestedKey.Type,
        forKey key: Key
    ) throws -> KeyedDecodingContainer<NestedKey> {
        try decoding(forKey: key).container(keyedBy: type)
    }

    func nestedUnkeyedContainer(forKey key: Key) throws -> any UnkeyedDecodingContainer {
        try decoding(forKey: key).unkeyedContainer()
    }

    func superDecoder() throws -> any Decoder {
        try decoding(forKey: TOMLCodingKey(stringValue: "super"))
    }

    func superDecoder(forKey key: Key) throws -> any Decoder {
        try decoding(forKey: key)
    }

    private func decoding(forKey key: any CodingKey) throws -> TOMLDecoding {
        guard let value = table[key.stringValue] else {
            throw DecodingError.keyNotFound(
                key,
                .init(codingPath: codingPath, debugDescription: "missing key \(key.stringValue)")
            )
        }
        return try parent.child(value, at: key)
    }
}
