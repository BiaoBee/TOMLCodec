//
//  TOMLDecoder.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

/// Decodes TOML documents into `Decodable` types.
///
/// TOML types are not converted into one another: an integer does not decode as a
/// `Double`. Unknown keys are ignored.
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
}
