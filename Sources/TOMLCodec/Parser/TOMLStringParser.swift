//
//  TOMLStringParser.swift
//  TOMLCodec
//
//  Created by Biao Luo on 01/06/2026.
//

/// Parses TOML strings for values and quoted keys.
struct TOMLStringParser {
    var cursor: TOMLCursor
    let path: String?
}

// MARK: - Basic Strings

extension TOMLStringParser {
    mutating func parseBasicString(allowsMultiline: Bool = true) throws -> String {
        guard cursor.match(.doubleQuote) else {
            throw error("expected basic string")
        }
        if cursor.match(.doubleQuote) {
            return try parseEmptyOrMultilineBasicString(allowsMultiline: allowsMultiline)
        }
        return try parseBasicStringBody()
    }

    private mutating func parseEmptyOrMultilineBasicString(
        allowsMultiline: Bool
    ) throws -> String {
        guard cursor.match(.doubleQuote) else {
            return ""
        }
        guard allowsMultiline else {
            throw error("multiline quoted keys are not allowed")
        }
        return try parseMultilineBasicStringBody()
    }

    private mutating func parseBasicStringBody() throws -> String {
        var result = ""
        while let scalar = cursor.current {
            if cursor.match(.doubleQuote) {
                return result
            }
            guard !scalar.isTOMLNewlineCharacter else {
                throw error("basic string must end before newline")
            }
            if cursor.match("\\") {
                result.unicodeScalars.append(try parseEscape())
            } else {
                guard !scalar.isForbiddenSingleLineControl else {
                    throw error("control character is not allowed in basic string")
                }
                result.unicodeScalars.append(scalar)
                cursor.advance()
            }
        }
        throw error("unterminated basic string")
    }
}

// MARK: - Literal Strings

extension TOMLStringParser {
    mutating func parseLiteralString(allowsMultiline: Bool = true) throws -> String {
        guard cursor.match(.singleQuote) else {
            throw error("expected literal string")
        }
        if cursor.match(.singleQuote) {
            return try parseEmptyOrMultilineLiteralString(allowsMultiline: allowsMultiline)
        }
        return try parseLiteralStringBody()
    }

    private mutating func parseEmptyOrMultilineLiteralString(
        allowsMultiline: Bool
    ) throws -> String {
        guard cursor.match(.singleQuote) else {
            return ""
        }
        guard allowsMultiline else {
            throw error("multiline quoted keys are not allowed")
        }
        return try parseMultilineLiteralStringBody()
    }

    private mutating func parseLiteralStringBody() throws -> String {
        var result = ""
        while let scalar = cursor.current {
            if cursor.match(.singleQuote) {
                return result
            }
            guard !scalar.isTOMLNewlineCharacter else {
                throw error("literal string must end before newline")
            }
            guard !scalar.isForbiddenSingleLineControl else {
                throw error("control character is not allowed in literal string")
            }
            result.unicodeScalars.append(scalar)
            cursor.advance()
        }
        throw error("unterminated literal string")
    }
}

// MARK: - Multiline Strings

extension TOMLStringParser {
    fileprivate mutating func parseMultilineBasicStringBody() throws -> String {
        try trimInitialMultilineNewline()
        var result = ""
        while !cursor.isAtEnd {
            if try parseNextMultilineBasicStringSegment(appendingTo: &result) {
                return result
            }
        }
        throw error("unterminated multiline basic string")
    }

    fileprivate mutating func parseNextMultilineBasicStringSegment(
        appendingTo result: inout String
    ) throws -> Bool {
        if cursor.current == .doubleQuote,
            try matchClosingDelimiter(quote: .doubleQuote, appendingTo: &result)
        {
            return true
        }
        if cursor.match("\\") {
            if try skipFoldedNewline() {
                return false
            }
            result.unicodeScalars.append(try parseEscape())
            return false
        }
        if try matchNewline() {
            result.append("\n")
            return false
        }
        guard let scalar = cursor.current else {
            return false
        }
        guard !scalar.isForbiddenMultilineStringControl else {
            throw error("control character is not allowed in multiline basic string")
        }
        result.unicodeScalars.append(scalar)
        cursor.advance()
        return false
    }

    fileprivate mutating func parseMultilineLiteralStringBody() throws -> String {
        try trimInitialMultilineNewline()
        var result = ""
        while !cursor.isAtEnd {
            if try parseNextMultilineLiteralStringSegment(appendingTo: &result) {
                return result
            }
        }
        throw error("unterminated multiline literal string")
    }

    fileprivate mutating func parseNextMultilineLiteralStringSegment(
        appendingTo result: inout String
    ) throws -> Bool {
        if cursor.current == .singleQuote,
            try matchClosingDelimiter(quote: .singleQuote, appendingTo: &result)
        {
            return true
        }
        if try matchNewline() {
            result.append("\n")
            return false
        }
        guard let scalar = cursor.current else {
            return false
        }
        guard !scalar.isForbiddenMultilineStringControl else {
            throw error("control character is not allowed in multiline literal string")
        }
        result.unicodeScalars.append(scalar)
        cursor.advance()
        return false
    }

    fileprivate mutating func trimInitialMultilineNewline() throws {
        _ = try matchNewline()
    }

    fileprivate mutating func skipFoldedNewline() throws -> Bool {
        var lookahead = cursor
        lookahead.skipHorizontalWhitespace()
        guard try matchNewline(in: &lookahead) else {
            return false
        }
        while true {
            lookahead.skipHorizontalWhitespace()
            guard try matchNewline(in: &lookahead) else {
                break
            }
        }
        cursor = lookahead
        return true
    }
}

// MARK: - Escapes

extension TOMLStringParser {
    fileprivate mutating func parseEscape() throws -> Unicode.Scalar {
        guard let scalar = cursor.current else {
            throw error("unterminated escape sequence")
        }
        cursor.advance()
        switch scalar {
        case "b": return "\u{0008}"
        case "t": return "\t"
        case "n": return "\n"
        case "f": return "\u{000C}"
        case "r": return "\r"
        case "e": return "\u{001B}"
        case "\"": return "\""
        case "\\": return "\\"
        // TOML 1.1 string escapes: https://toml.io/en/v1.1.0#string
        // Supports 2-, 4-, and 8-digit Unicode forms.
        case "x": return try parseUnicodeEscape(digitCount: 2)
        case "u": return try parseUnicodeEscape(digitCount: 4)
        case "U": return try parseUnicodeEscape(digitCount: 8)
        default:
            throw error("invalid escape sequence")
        }
    }

    fileprivate mutating func parseUnicodeEscape(digitCount: Int) throws -> Unicode.Scalar {
        var value: UInt32 = 0
        for _ in 0..<digitCount {
            guard let scalar = cursor.current, let digit = scalar.hexadecimalDigit else {
                throw error("unicode escape requires \(digitCount) hexadecimal digits")
            }
            value = value * 16 + digit
            cursor.advance()
        }
        guard let scalar = Unicode.Scalar(value) else {
            throw error("unicode escape is not a valid scalar")
        }
        return scalar
    }
}

// MARK: - Helpers and Diagnostics

extension TOMLStringParser {
    fileprivate mutating func matchClosingDelimiter(
        quote: Unicode.Scalar,
        appendingTo result: inout String
    ) throws -> Bool {
        var count = 0
        while cursor.match(quote) {
            count += 1
        }
        guard count >= 3 else {
            append(quote, count: count, to: &result)
            return false
        }
        guard count <= 5 else {
            throw error("multiline string delimiter contains too many quotes")
        }
        append(quote, count: count - 3, to: &result)
        return true
    }

    fileprivate func append(_ scalar: Unicode.Scalar, count: Int, to string: inout String) {
        for _ in 0..<count {
            string.unicodeScalars.append(scalar)
        }
    }

    fileprivate mutating func matchNewline() throws -> Bool {
        var cursor = cursor
        let matched = try matchNewline(in: &cursor)
        self.cursor = cursor
        return matched
    }

    fileprivate func matchNewline(in cursor: inout TOMLCursor) throws -> Bool {
        if cursor.matchNewline() {
            return true
        }
        guard cursor.current != "\r" else {
            throw error(
                "carriage return must be followed by a line feed",
                at: cursor.scalarPosition
            )
        }
        return false
    }

    fileprivate func error(
        _ reason: String,
        at position: TOMLSourcePosition? = nil
    ) -> TOML.ParseError {
        let position = position ?? cursor.scalarPosition
        return TOML.ParseError(
            reason: reason,
            line: position.line,
            column: position.column,
            path: path
        )
    }
}
