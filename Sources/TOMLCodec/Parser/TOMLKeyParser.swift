//
//  TOMLKeyParser.swift
//  TOMLCodec
//
//  Created by Biao Luo on 01/06/2026.
//

/// Parses source-level TOML key paths.
struct TOMLKeyParser {
    var cursor: TOMLCursor

    /// Parses a key path such as `name` or `server.database`.
    ///
    /// Stops before the terminating `=`, `]`, or other non-key scalar.
    mutating func parseKeyPath() throws -> TOMLKeyPath {
        var components = [try parseKeyComponent()]
        cursor.skipHorizontalWhitespace()
        while cursor.match(.dot) {
            guard components.count < TOMLConstants.maximumNestingDepth else {
                throw error("key path is nested too deeply")
            }
            cursor.skipHorizontalWhitespace()
            components.append(try parseKeyComponent())
            cursor.skipHorizontalWhitespace()
        }
        return TOMLKeyPath(components: components)
    }

    private mutating func parseKeyComponent() throws -> String {
        if cursor.current == .doubleQuote || cursor.current == .singleQuote {
            return try parseQuotedKey()
        }
        return try parseBareKey()
    }

    private mutating func parseBareKey() throws -> String {
        var key = ""
        while let scalar = cursor.current, scalar.isTOMLBareKeyCharacter {
            key.unicodeScalars.append(scalar)
            cursor.advance()
        }
        guard !key.isEmpty else {
            throw error("expected bare key")
        }
        return key
    }

    private mutating func parseQuotedKey() throws -> String {
        var stringParser = TOMLStringParser(cursor: cursor)
        let key: String
        if cursor.current == .doubleQuote {
            key = try stringParser.parseBasicString(allowsMultiline: false)
        } else {
            key = try stringParser.parseLiteralString(allowsMultiline: false)
        }
        cursor = stringParser.cursor
        return key
    }

    private func error(_ reason: String) -> TOMLError {
        TOMLError(
            reason: reason,
            line: cursor.scalarPosition.line,
            column: cursor.scalarPosition.column
        )
    }
}
