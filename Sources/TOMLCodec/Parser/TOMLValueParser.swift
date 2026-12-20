//
//  TOMLValueParser.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import Foundation

struct TOMLValueParser {
    var cursor: TOMLCursor

    mutating func parseValue(
        terminatingAt terminators: Set<Unicode.Scalar> = [],
        depth: Int = 0
    ) throws -> TOMLDocument.Value {
        switch cursor.current {
        case .doubleQuote:
            return .string(try parseBasicString())
        case .singleQuote:
            return .string(try parseLiteralString())
        case .leftBracket where depth >= TOMLConstants.maximumNestingDepth,
            .leftBrace where depth >= TOMLConstants.maximumNestingDepth:
            throw error("value is nested too deeply")
        case .leftBracket:
            return try parseArray(depth: depth + 1)
        case .leftBrace:
            return try parseInlineTable(depth: depth + 1)
        default:
            return try parseBareValue(terminatingAt: terminators)
        }
    }

    private mutating func parseBasicString() throws -> String {
        var stringParser = TOMLStringParser(cursor: cursor)
        let string = try stringParser.parseBasicString()
        cursor = stringParser.cursor
        return string
    }

    private mutating func parseLiteralString() throws -> String {
        var stringParser = TOMLStringParser(cursor: cursor)
        let string = try stringParser.parseLiteralString()
        cursor = stringParser.cursor
        return string
    }

    private mutating func parseBareValue(
        terminatingAt terminators: Set<Unicode.Scalar> = []
    ) throws -> TOMLDocument.Value {
        var token = ""
        while let scalar = cursor.current, scalar != .commentMarker,
            !scalar.isTOMLNewlineCharacter, !terminators.contains(scalar)
        {
            token.unicodeScalars.append(scalar)
            cursor.advance()
        }
        token = token.trimmingCharacters(in: .tomlHorizontalWhitespace)
        guard !token.isEmpty else {
            throw error("expected value")
        }

        if token == "true" {
            return .boolean(true)
        }
        if token == "false" {
            return .boolean(false)
        }
        if token.isTOMLDateTimeCandidate {
            do {
                return parsedDateTime(try TOMLDateTimeFormatter.parse(token))
            } catch let formatError as TOMLDateTimeFormatError {
                throw error("invalid date-time: \(formatError)")
            }
        }
        switch token {
        case "inf", "+inf":
            return .float(.infinity)
        case "-inf":
            return .float(-.infinity)
        case "nan", "+nan":
            return .float(.nan)
        case "-nan":
            return .float(-.nan)
        default:
            break
        }
        if let integer = try parseInteger(token) {
            return .integer(integer)
        }
        if let float = try parseFloat(token) {
            return .float(float)
        }
        throw error("invalid bare value")
    }

    private func parsedDateTime(_ value: TOMLDateTimeFormatter.Value) -> TOMLDocument.Value {
        switch value {
        case .localDate(let value):
            return .localDate(value)
        case .localTime(let value):
            return .localTime(value)
        case .localDateTime(let value):
            return .localDateTime(value)
        case .offsetDateTime(let value):
            return .offsetDateTime(value)
        }
    }

    private mutating func parseArray(depth: Int) throws -> TOMLDocument.Value {
        cursor.advance()
        try skipCollectionTrivia()
        var values: [TOMLDocument.Value] = []
        if cursor.match(.rightBracket) {
            return .array(values)
        }
        while true {
            guard !cursor.isAtEnd else {
                throw error("unterminated array")
            }
            values.append(
                try parseValue(terminatingAt: [.comma, .rightBracket], depth: depth)
            )
            try skipCollectionTrivia()
            if cursor.match(.rightBracket) {
                return .array(values)
            }
            guard !cursor.isAtEnd else {
                throw error("unterminated array")
            }
            guard cursor.match(.comma) else {
                throw error("expected ',' or ']' after array value")
            }
            try skipCollectionTrivia()
            if cursor.match(.rightBracket) {
                return .array(values)
            }
        }
    }

    private mutating func parseInlineTable(depth: Int) throws -> TOMLDocument.Value {
        cursor.advance()
        try skipCollectionTrivia()
        var keyValues: [KeyValuePair] = []
        if cursor.match(.rightBrace) {
            return .inlineTable(keyValues)
        }
        while true {
            guard !cursor.isAtEnd else {
                throw error("unterminated inline table")
            }
            keyValues.append(try parseInlineTableKeyValue(depth: depth))
            try skipCollectionTrivia()
            if cursor.match(.rightBrace) {
                return .inlineTable(keyValues)
            }
            guard !cursor.isAtEnd else {
                throw error("unterminated inline table")
            }
            guard cursor.match(.comma) else {
                throw error("expected ',' or '}' after inline-table value")
            }
            try skipCollectionTrivia()
            if cursor.match(.rightBrace) {
                return .inlineTable(keyValues)
            }
        }
    }

    private mutating func parseInlineTableKeyValue(depth: Int) throws -> KeyValuePair {
        let position = cursor.scalarPosition
        var keyParser = TOMLKeyParser(cursor: cursor)
        let keyPath = try keyParser.parseKeyPath()
        cursor = keyParser.cursor
        guard cursor.match(.equalsSign) else {
            throw error("expected '=' after key")
        }
        cursor.skipHorizontalWhitespace()
        // Each dotted component before the last one adds another table level.
        let value = try parseValue(
            terminatingAt: [.comma, .rightBrace],
            depth: depth + keyPath.components.count - 1
        )
        return KeyValuePair(keyPath: keyPath, value: value, position: position)
    }

    private mutating func skipCollectionTrivia() throws {
        while true {
            cursor.skipHorizontalWhitespace()
            if cursor.match(.commentMarker) {
                while let scalar = cursor.current, !(try matchNewline()) {
                    guard !scalar.isForbiddenSingleLineControl else {
                        throw error("control character is not allowed in comment")
                    }
                    cursor.advance()
                }
                continue
            }
            if try matchNewline() {
                continue
            }
            return
        }
    }

    private func parseInteger(_ token: String) throws -> Int64? {
        let unsignedPrefixes: [(prefix: String, radix: Int)] = [
            ("0x", 16),
            ("0o", 8),
            ("0b", 2),
        ]
        for (prefix, radix) in unsignedPrefixes where token.hasPrefix(prefix) {
            let digits = String(token.dropFirst(2))
            guard digits.hasValidDigits(radix: radix, allowSign: false) else {
                throw error("invalid integer")
            }
            guard let value = Int64(digits.removingUnderscores, radix: radix) else {
                throw error("integer is outside the Int64 range")
            }
            return value
        }

        guard token.hasValidDigits(radix: 10, allowSign: true) else {
            return nil
        }
        let unsigned = token.droppingSign.removingUnderscores
        guard unsigned == "0" || !unsigned.hasPrefix("0") else {
            throw error("decimal integer must not contain a leading zero")
        }
        guard let value = Int64(token.removingUnderscores) else {
            throw error("integer is outside the Int64 range")
        }
        return value
    }

    private func parseFloat(_ token: String) throws -> Double? {
        guard
            token.unicodeScalars.allSatisfy({
                $0.hexadecimalDigit.map { $0 < 10 } == true
                    || $0 == .underscore
                    || $0 == .plusSign
                    || $0 == .hyphen
                    || $0 == .dot
                    || $0 == .lowercaseE
                    || $0 == .uppercaseE
            })
        else {
            return nil
        }
        let exponentParts = token.split(
            omittingEmptySubsequences: false,
            whereSeparator: { $0 == "e" || $0 == "E" }
        )
        guard exponentParts.count <= 2 else {
            return nil
        }
        let mantissa = String(exponentParts[0])
        let hasExponent = exponentParts.count == 2
        if hasExponent {
            let exponent = String(exponentParts[1])
            guard exponent.hasValidDigits(radix: 10, allowSign: true) else {
                throw error("invalid float exponent")
            }
        }

        let dotParts = mantissa.split(separator: ".", omittingEmptySubsequences: false)
        guard dotParts.count <= 2 else {
            return nil
        }
        let hasFraction = dotParts.count == 2
        guard hasFraction || hasExponent else {
            return nil
        }
        let integerPart = String(dotParts[0])
        guard integerPart.hasValidDigits(radix: 10, allowSign: true) else {
            return nil
        }
        let unsignedIntegerPart = integerPart.droppingSign.removingUnderscores
        guard unsignedIntegerPart == "0" || !unsignedIntegerPart.hasPrefix("0") else {
            throw error("float integer part must not contain a leading zero")
        }
        if hasFraction {
            guard String(dotParts[1]).hasValidDigits(radix: 10, allowSign: false) else {
                throw error("invalid float fraction")
            }
        }
        guard let value = Double(token.removingUnderscores) else {
            throw error("invalid float")
        }
        return value
    }

    private mutating func matchNewline() throws -> Bool {
        var cursor = cursor
        let matched = try matchNewline(in: &cursor)
        self.cursor = cursor
        return matched
    }

    private func matchNewline(in cursor: inout TOMLCursor) throws -> Bool {
        if cursor.matchNewline() {
            return true
        }
        guard cursor.current != .carriageReturn else {
            throw error(
                "carriage return must be followed by a line feed",
                at: cursor.scalarPosition
            )
        }
        return false
    }

    private func error(
        _ reason: String,
        at position: TOMLSourcePosition? = nil
    ) -> TOMLError {
        let position = position ?? cursor.scalarPosition
        return TOMLError(
            reason: reason,
            line: position.line,
            column: position.column
        )
    }
}

extension CharacterSet {
    fileprivate static let tomlHorizontalWhitespace = CharacterSet(charactersIn: " \t")
}

extension String {
    fileprivate var removingUnderscores: String {
        replacingOccurrences(of: "_", with: "")
    }

    fileprivate var droppingSign: String {
        if hasPrefix("+") || hasPrefix("-") {
            return String(dropFirst())
        }
        return self
    }

    fileprivate var isTOMLDateTimeCandidate: Bool {
        let characters = Array(self)
        return (characters.count >= 10 && characters[4] == "-" && characters[7] == "-")
            || (characters.count >= 5 && characters[2] == ":")
    }

    fileprivate func hasValidDigits(radix: Int, allowSign: Bool) -> Bool {
        let body = allowSign ? droppingSign : self
        guard !body.isEmpty, body.first != "_", body.last != "_" else {
            return false
        }
        var previousWasUnderscore = false
        for scalar in body.unicodeScalars {
            if scalar == .underscore {
                guard !previousWasUnderscore else {
                    return false
                }
                previousWasUnderscore = true
                continue
            }
            guard let digit = scalar.hexadecimalDigit, digit < radix else {
                return false
            }
            previousWasUnderscore = false
        }
        return !previousWasUnderscore
    }
}
