//
//  Parser.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

/// A readable error encountered while parsing a TOML document.
struct TMOLError: Error, Equatable, Sendable, CustomStringConvertible {
    /// A human-readable explanation of the parse failure.
    let reason: String

    /// The one-based source line where parsing failed.
    let line: Int

    /// The one-based source column where parsing failed.
    let column: Int

    /// Creates a parse error with its source location.
    init(reason: String, line: Int, column: Int) {
        self.reason = reason
        self.line = line
        self.column = column
    }

    /// A human-readable summary of the error and its location.
    var description: String {
        "line \(line), column \(column): \(reason)"
    }
}
