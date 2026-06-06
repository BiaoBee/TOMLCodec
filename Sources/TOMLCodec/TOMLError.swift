//
//  TOMLError.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

/// A readable error encountered while parsing a TOML document.
public struct TOMLError: Error, Equatable, Sendable, CustomStringConvertible {
    /// A human-readable explanation of the parse failure.
    public let reason: String

    /// The one-based source line where parsing failed.
    public let line: Int

    /// The one-based source column where parsing failed.
    public let column: Int

    /// Creates a parse error with its source location.
    public init(reason: String, line: Int, column: Int) {
        self.reason = reason
        self.line = line
        self.column = column
    }

    /// A human-readable summary of the error and its location.
    public var description: String {
        "TOML Error: line \(line), column \(column): \(reason)"
    }
}
