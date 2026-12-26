//
//  TOMLDecoding.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation

/// Decodes one parsed TOML value.
struct TOMLDecoding: Decoder {
    let value: any TOMLValue
    let codingPath: [any CodingKey]
    let userInfo: [CodingUserInfoKey: Any]

    /// A decoder for a value found under `key` in this one.
    func child(_ value: any TOMLValue, at key: any CodingKey) throws -> TOMLDecoding {
        let path = codingPath + [key]
        guard path.count <= TOMLConstants.maximumNestingDepth else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: path, debugDescription: "decoding path is nested too deeply"))
        }
        return TOMLDecoding(value: value, codingPath: path, userInfo: userInfo)
    }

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
        // These Foundation types have their own Codable forms, which TOML does not use.
        if type == Date.self {
            return try decodeDate() as! T
        }
        if type == URL.self {
            return try decodeURL() as! T
        }
        if type == Data.self {
            return try decodeData() as! T
        }
        if type == Decimal.self {
            return try decodeDecimal() as! T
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

    func cast<T>(_ type: T.Type) throws -> T {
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
            TOMLKeyedDecoding(parent: self, table: try cast(TOMLTable.self)))
    }

    func unkeyedContainer() throws -> any UnkeyedDecodingContainer {
        TOMLUnkeyedDecoding(parent: self, values: try cast(TOMLArray.self))
    }

    func singleValueContainer() throws -> any SingleValueDecodingContainer {
        self
    }

    func typeMismatch(_ type: Any.Type) -> DecodingError {
        let expected =
            switch type {
            case is TOMLTable.Type: "table"
            case is TOMLArray.Type: "array"
            case is TOMLLocalDate.Type: "local date"
            case is TOMLLocalTime.Type: "local time"
            case is TOMLLocalDateTime.Type: "local date-time"
            case is TOMLOffsetDateTime.Type, is Date.Type: "offset date-time"
            case is Decimal.Type: "integer or float"
            default: "\(type)"
            }
        return .typeMismatch(
            type,
            .init(
                codingPath: codingPath,
                debugDescription: "expected \(expected), found \(valueKind)"
            )
        )
    }

    /// The TOML name for the kind of value being decoded.
    private var valueKind: String {
        switch value {
        case is String: "string"
        case is Int64: "integer"
        case is Double: "float"
        case is Bool: "boolean"
        case is TOMLLocalDate: "local date"
        case is TOMLLocalTime: "local time"
        case is TOMLLocalDateTime: "local date-time"
        case is TOMLOffsetDateTime: "offset date-time"
        case is TOMLTable: "table"
        case is TOMLArray: "array"
        default: "\(Swift.type(of: value))"
        }
    }

    func dataCorrupted(_ description: String) -> DecodingError {
        .dataCorrupted(.init(codingPath: codingPath, debugDescription: description))
    }
}

extension TOMLDecoding: SingleValueDecodingContainer {
    /// TOML has no null, so a present value is never nil.
    func decodeNil() -> Bool {
        false
    }
}
