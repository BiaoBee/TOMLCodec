//
//  TOMLDocument.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

/// The ordered source structure of a parsed TOML document.
struct TOMLDocument {
    /// Key-value pairs declared before the first table section.
    var rootKeyValues: [KeyValuePair] = []

    /// Table sections in source order.
    var sections: [TableSection] = []
}

extension TOMLDocument {
    /// A parsed TOML value.
    enum Value {
        case string(String)
        case integer(Int64)
        case float(Double)
        case boolean(Bool)
        case localDate(TOML.LocalDate)
        case localTime(TOML.LocalTime)
        case localDateTime(TOML.LocalDateTime)
        case offsetDateTime(TOML.OffsetDateTime)

        /// An ordered TOML array.
        case array([Value])

        /// An ordered TOML inline table.
        case inlineTable([KeyValuePair])
    }
}

/// A table section introduced by a standard or array-of-tables header.
struct TableSection {
    /// The source syntax that introduced the section.
    enum Kind: Equatable, Sendable {
        case table
        case arrayOfTables
    }

    let kind: Kind
    let keyPath: TOMLKeyPath
    let position: TOMLSourcePosition
    let keyValues: [KeyValuePair]
}

/// A parsed key-value pair.
struct KeyValuePair {
    let keyPath: TOMLKeyPath
    let value: TOMLDocument.Value
    let position: TOMLSourcePosition
}

/// A source-level TOML key path.
///
/// Components are decoded strings only. Array indexes belong to the later
/// composition phase.
struct TOMLKeyPath: Equatable, Hashable, Sendable, CustomStringConvertible {
    let components: [String]

    /// A quoted representation suitable for parser diagnostics.
    var description: String {
        components.map(\.debugDescription).joined(separator: "/")
    }
}
