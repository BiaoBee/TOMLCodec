//
//  TOMLConstants.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation

/// Limits and settings shared across the library.
enum TOMLConstants {
    /// The deepest permitted nesting of arrays, inline tables, and key paths.
    ///
    /// Keeps hostile documents from exhausting the stack.
    static let maximumNestingDepth = 64

    /// The offsets TOML can express, from -23:59 to +23:59.
    static let validOffsetMinutes = -1439...1439

    /// The largest distance from 1970, in seconds, that is converted to a calendar date.
    static let maximumEpochSeconds = 1e15

    /// Early enough that date formatters apply Gregorian rules to every TOML year.
    static let gregorianStartDate = Date(timeIntervalSince1970: -1e12)

    /// The locale that keeps date text independent of user settings.
    static let dateLocaleIdentifier = "en_US_POSIX"
}

/// Characters with a meaning in TOML syntax.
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
    static let backslash: Self = "\\"
    static let underscore: Self = "_"
    static let hyphen: Self = "-"
    static let plusSign: Self = "+"
    static let lowercaseE: Self = "e"
    static let uppercaseE: Self = "E"
    static let space: Self = " "
    static let tab: Self = "\t"
    static let lineFeed: Self = "\n"
    static let carriageReturn: Self = "\r"
    static let byteOrderMark: Self = "\u{FEFF}"
}
