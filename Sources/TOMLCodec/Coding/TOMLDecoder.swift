//
//  TOMLDecoder.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation

/// Decodes TOML documents into `Decodable` types.
///
/// TOML types are not converted into one another: an integer does not decode as a
/// `Double`. Unknown keys are ignored. Decoding paths are limited to 64 keys and
/// array indices.
public struct TOMLDecoder: Sendable {
    /// Values that a type's `init(from:)` can read through `Decoder.userInfo`.
    public var userInfo: [CodingUserInfoKey: any Sendable] = [:]

    /// Creates a decoder.
    public init() {}

    /// Decodes a value of the given type from a TOML document.
    ///
    /// - Throws: A `TOMLError` if the source is not valid TOML, or a `DecodingError`
    ///   if the document does not match the type.
    public func decode<T: Decodable>(_ type: T.Type, from source: String) throws -> T {
        let table = try TOML.table(from: source)
        let root = TOMLDecoding(value: table, codingPath: [], userInfo: userInfo)
        return try root.decode(type)
    }

    /// Decodes a value of the given type from the UTF-8 bytes of a TOML document.
    ///
    /// One leading byte-order mark is allowed.
    ///
    /// - Throws: A `DecodingError` if the data is not valid UTF-8 or the document does
    ///   not match the type, or a `TOMLError` if it is not valid TOML.
    public func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let source = String(decoding: data, as: UTF8.self)
        // Malformed bytes are replaced while decoding, so only valid input stays the same.
        guard source.utf8.elementsEqual(data) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: [], debugDescription: "the data is not valid UTF-8"))
        }
        return try decode(type, from: source)
    }
}
