//
//  TOMLLexical.swift
//  TOMLCodec
//
//  Created by Biao Luo on 01/06/2026.
//

extension Unicode.Scalar {
    var isTOMLBareKeyCharacter: Bool {
        (value >= 65 && value <= 90)
            || (value >= 97 && value <= 122)
            || (value >= 48 && value <= 57)
            || self == .underscore
            || self == .hyphen
    }

    var isTOMLHorizontalWhitespace: Bool {
        self == .space || self == .tab
    }

    var isTOMLNewlineCharacter: Bool {
        self == .lineFeed || self == .carriageReturn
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
