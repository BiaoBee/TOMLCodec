//
//  DecoderTestSupport.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 20/12/2026.
//

import TOMLCodec
import Testing

/// Helpers shared by the decoder test suites.
enum DecoderTestSupport {
    /// Holds a decoded value, because a TOML document is always a table.
    struct Box<Value: Decodable>: Decodable {
        let value: Value
    }

    /// Decodes TOML value text, such as `[1, 2]`, as the given type.
    static func decode<Value: Decodable>(_ type: Value.Type, from text: String) throws -> Value {
        try TOMLDecoder().decode(Box<Value>.self, from: "value = \(text)").value
    }

    /// Expects a type mismatch, and checks its key path if one is given.
    static func expectTypeMismatch(
        path: [String]? = nil,
        sourceLocation: SourceLocation = #_sourceLocation,
        _ body: () throws -> some Any
    ) {
        #expect(sourceLocation: sourceLocation) {
            _ = try body()
        } throws: { error in
            guard case DecodingError.typeMismatch(_, let context) = error else {
                return false
            }
            return path == nil || context.codingPath.map(\.stringValue) == path
        }
    }
}
