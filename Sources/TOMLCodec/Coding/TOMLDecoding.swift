//
//  TOMLDecoding.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

/// Decodes one parsed TOML value.
struct TOMLDecoding: Decoder {
    let value: any TOMLValue
    let codingPath: [any CodingKey]
    let userInfo: [CodingUserInfoKey: Any] = [:]

    /// Decodes this value as `type`.
    ///
    /// Every decode goes through here. Scalars must be handled here, because their
    /// own `init(from:)` would ask for this method again and never return.
    func decode<T: Decodable>(_ type: T.Type) throws -> T {
        if type == String.self || type == Bool.self || type == Double.self {
            return try cast(type)
        }
        if type == Float.self {
            return try decodeFloat() as! T
        }
        if let integerType = type as? any FixedWidthInteger.Type {
            // TOML integers are 64-bit, so wider types are not supported.
            guard integerType.bitWidth <= 64 else {
                throw dataCorrupted("\(type) is not supported")
            }
            return try decodeInteger(integerType) as! T
        }
        return try T(from: self)
    }

    private func cast<T>(_ type: T.Type) throws -> T {
        guard let result = value as? T else {
            throw typeMismatch(type)
        }
        return result
    }

    private func decodeFloat() throws -> Float {
        let double = try cast(Double.self)
        let float = Float(double)
        guard float.isFinite || !double.isFinite else {
            throw dataCorrupted("\(double) does not fit in Float")
        }
        return float
    }

    private func decodeInteger<Integer: FixedWidthInteger>(_ type: Integer.Type) throws -> Integer {
        guard let integer = value as? Int64 else {
            throw typeMismatch(type)
        }
        guard let result = Integer(exactly: integer) else {
            throw dataCorrupted("\(integer) does not fit in \(type)")
        }
        return result
    }

    func container<Key: CodingKey>(keyedBy type: Key.Type) throws -> KeyedDecodingContainer<Key> {
        KeyedDecodingContainer(
            TOMLKeyedDecoding(table: try cast(TOMLTable.self), codingPath: codingPath))
    }

    func unkeyedContainer() throws -> any UnkeyedDecodingContainer {
        throw dataCorrupted("arrays are not supported yet")
    }

    func singleValueContainer() throws -> any SingleValueDecodingContainer {
        throw dataCorrupted("single values are not supported yet")
    }

    private func typeMismatch(_ type: Any.Type) -> DecodingError {
        .typeMismatch(
            type,
            .init(
                codingPath: codingPath,
                debugDescription: "expected \(type), found \(Swift.type(of: value))"
            )
        )
    }

    private func dataCorrupted(_ description: String) -> DecodingError {
        .dataCorrupted(.init(codingPath: codingPath, debugDescription: description))
    }
}

/// Decodes the entries of a TOML table.
private struct TOMLKeyedDecoding<Key: CodingKey>: KeyedDecodingContainerProtocol {
    let table: TOMLTable
    let codingPath: [any CodingKey]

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
        throw unsupportedSuperDecoder()
    }

    func superDecoder(forKey key: Key) throws -> any Decoder {
        throw unsupportedSuperDecoder()
    }

    private func decoding(forKey key: Key) throws -> TOMLDecoding {
        guard let value = table[key.stringValue] else {
            throw DecodingError.keyNotFound(
                key,
                .init(codingPath: codingPath, debugDescription: "missing key \(key.stringValue)")
            )
        }
        return TOMLDecoding(value: value, codingPath: codingPath + [key])
    }

    private func unsupportedSuperDecoder() -> DecodingError {
        .dataCorrupted(
            .init(codingPath: codingPath, debugDescription: "superDecoder is not supported yet"))
    }
}
