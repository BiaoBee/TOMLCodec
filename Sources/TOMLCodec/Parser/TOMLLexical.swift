//
//  TOMLLexical.swift
//  TOMLCodec
//
//  Created by Biao Luo on 01/06/2026.
//

extension Unicode.Scalar {
    static let leftBracket: Self = "["
    static let rightBracket: Self = "]"
    static let leftBrace: Self = "{"
    static let rightBrace: Self = "}"
    static let comma: Self = ","
    static let equalsSign: Self = "="
    static let commentMarker: Self = "#"
    static let dot: Self = "."
    static let doubleQuote: Self = "\""
    static let singleQuote: Self = "'"

    var isTOMLBareKeyCharacter: Bool {
        (value >= 65 && value <= 90)
            || (value >= 97 && value <= 122)
            || (value >= 48 && value <= 57)
            || self == "_"
            || self == "-"
    }

    var isTOMLHorizontalWhitespace: Bool {
        self == " " || self == "\t"
    }

    var isTOMLNewlineCharacter: Bool {
        self == "\n" || self == "\r"
    }

    var isForbiddenSingleLineControl: Bool {
        (value <= 8) || (value >= 10 && value <= 31) || value == 127
    }

    var isForbiddenMultilineStringControl: Bool {
        value <= 8 || value == 11 || value == 12 || (value >= 14 && value <= 31) || value == 127
    }

    var hexadecimalDigit: UInt32? {
        switch value {
        case 48...57: return value - 48
        case 65...70: return value - 65 + 10
        case 97...102: return value - 97 + 10
        default: return nil
        }
    }
}
