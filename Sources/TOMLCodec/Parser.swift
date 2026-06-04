//
//  Parser.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

extension TOML {
    /// A readable error encountered while parsing a TOML document.
    struct ParseError: Error, Equatable, Sendable, CustomStringConvertible {
        /// A human-readable explanation of the parse failure.
        let reason: String

        /// The one-based source line where parsing failed.
        let line: Int

        /// The one-based source column where parsing failed.
        let column: Int

        /// The TOML key path related to the failure, when known.
        let path: String?

        /// Creates a parse error with its source location and optional key path.
        init(reason: String, line: Int, column: Int, path: String? = nil) {
            self.reason = reason
            self.line = line
            self.column = column
            self.path = path
        }

        /// A human-readable summary of the error and its location.
        var description: String {
            var description = "line \(line), column \(column): \(reason)"
            if let path {
                description += " (at \(path))"
            }
            return description
        }
    }
}
