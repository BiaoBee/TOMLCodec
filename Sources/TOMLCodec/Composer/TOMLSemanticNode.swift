//
//  TOMLSemanticNode.swift
//  TOMLCodec
//
//  Created by Biao Luo on 04/06/2026.
//

/// Describes the semantic definition state of a TOML table.
enum TableState {
    /// A table created only as the parent of a table header, such as `a` in `[a.b]`.
    ///
    /// It may later be promoted to `explicit` by its own table header.
    case implicit

    /// A table introduced directly by `[table]` or as one element of `[[array-of-tables]]`.
    ///
    /// It rejects later table-header redefinition and document-scope dotted-key extension.
    case explicit

    /// A table created as an intermediate parent of a document-scope dotted key, such as `a`
    /// in `a.b = 1`.
    ///
    /// It may be extended by later document dotted keys, but may not be redefined by a table
    /// header.
    case dotted

    /// A table created by an inline table value, such as `a` in `a = { b = 1 }`.
    ///
    /// It is sealed once the inline table expression is complete.
    case inline

    /// A table created as an intermediate parent of a dotted key inside an inline table, such
    /// as `b` in `a = { b.c = 1 }`.
    ///
    /// It may be extended only while composing that inline table.
    case inlineDotted
}

extension TableState {
    /// Whether an existing table in this state may be explicitly defined by a table header.
    var canBeExplicitlyDefined: Bool {
        self == .implicit
    }

    /// Whether a table in this state may be reused while expanding a dotted key.
    func canBeExtendedByDottedKey(isInlineTable: Bool) -> Bool {
        switch self {
        case .implicit, .dotted:
            return true
        case .inlineDotted:
            return isInlineTable
        case .explicit, .inline:
            return false
        }
    }

    /// Whether this state belongs to an inline table expression.
    var isInlineScoped: Bool {
        switch self {
        case .inline, .inlineDotted:
            return true
        case .implicit, .explicit, .dotted:
            return false
        }
    }
}

/// A temporary semantic TOML table used while composing parser output.
final class TOMLSemanticTable {
    /// Child values keyed by their decoded TOML key component.
    var entries: [String: TOMLSemanticNode]

    /// The table definition state used to enforce TOML redefinition rules.
    var state: TableState

    /// Creates a semantic table with its definition state and entries.
    init(entries: [String: TOMLSemanticNode] = [:], state: TableState) {
        self.entries = entries
        self.state = state
    }

    /// Materializes this table into a final TOML table.
    func materializedTable() throws -> [String: any TOMLValue] {
        try entries.mapValues { try $0.materializedValue() }
    }

    /// Defines a table header at the given path and returns the table that receives its values.
    func defineTable(
        atHeader path: [String],
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        let parent = try resolveHeaderParentTable(
            inHeaderPath: Array(path.dropLast()),
            position: position
        )
        return try parent.defineTable(
            forKey: try lastComponent(path, position: position),
            position: position
        )
    }

    /// Appends an array-of-tables element at the given path and returns the new element table.
    func appendTable(
        atHeader path: [String],
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        let parent = try resolveHeaderParentTable(
            inHeaderPath: Array(path.dropLast()),
            position: position
        )
        return try parent.appendTable(
            forKey: try lastComponent(path, position: position),
            position: position
        )
    }

    /// Sets a value at a key path, creating dotted-key parent tables as needed.
    func setValue(
        _ value: TOMLSemanticNode,
        atKeyPath path: [String],
        position: TOMLSourcePosition
    ) throws {
        try setValue(
            value,
            atKeyPath: path,
            isInlineTable: false,
            position: position
        )
    }

    /// Sets a value inside an inline table, creating sealed dotted-key parent tables as needed.
    func setInlineTableValue(
        _ value: TOMLSemanticNode,
        atKeyPath path: [String],
        position: TOMLSourcePosition
    ) throws {
        try setValue(
            value,
            atKeyPath: path,
            isInlineTable: true,
            position: position
        )
    }

    /// Sets a value at a key path with the caller's inline-table state.
    private func setValue(
        _ value: TOMLSemanticNode,
        atKeyPath path: [String],
        isInlineTable: Bool,
        position: TOMLSourcePosition
    ) throws {
        let parent = try resolveDottedKeyParentTable(
            inKeyPath: Array(path.dropLast()),
            isInlineTable: isInlineTable,
            position: position
        )
        try parent.setValue(
            value,
            forKey: try lastComponent(path, position: position),
            position: position
        )
    }

    /// Walks the parent path for a table header, creating only implicit parent tables.
    private func resolveHeaderParentTable(
        inHeaderPath path: [String],
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        var current = self
        for component in path {
            current = try current.resolveHeaderParentTable(
                forKey: component,
                position: position
            )
        }
        return current
    }

    /// Walks the parent path for a dotted key, preserving dotted-key state on new tables.
    private func resolveDottedKeyParentTable(
        inKeyPath path: [String],
        isInlineTable: Bool,
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        var current = self
        for component in path {
            current = try current.resolveDottedKeyParentTable(
                forKey: component,
                isInlineTable: isInlineTable,
                position: position
            )
        }
        return current
    }

    /// Finds or creates an intermediate parent table for a table header.
    private func resolveHeaderParentTable(
        forKey key: String,
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        guard !state.isInlineScoped else {
            throw compositionError(
                "inline table cannot be extended", position: position)
        }
        if let child = entries[key] {
            switch child {
            case .table(let table):
                return table
            case .arrayOfTables(let array):
                guard let table = array.tables.last else {
                    throw compositionError(
                        "empty array of tables", position: position)
                }
                return table
            case .value:
                throw compositionError(
                    "table conflicts with existing value",
                    position: position
                )
            }
        }
        let table = TOMLSemanticTable(state: .implicit)
        entries[key] = .table(table)
        return table
    }

    /// Defines a direct child table for a table header.
    private func defineTable(
        forKey key: String,
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        guard !state.isInlineScoped else {
            throw compositionError(
                "inline table cannot be extended", position: position)
        }
        if let child = entries[key] {
            switch child {
            case .table(let table):
                guard table.state.canBeExplicitlyDefined else {
                    throw compositionError(
                        "table is already defined", position: position)
                }
                table.state = .explicit
                return table
            case .arrayOfTables, .value:
                throw compositionError(
                    "table conflicts with existing value",
                    position: position
                )
            }
        }
        let table = TOMLSemanticTable(state: .explicit)
        entries[key] = .table(table)
        return table
    }

    /// Finds or creates an intermediate parent table for a dotted key.
    private func resolveDottedKeyParentTable(
        forKey key: String,
        isInlineTable: Bool,
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        guard !state.isInlineScoped || isInlineTable else {
            throw compositionError(
                "inline table cannot be extended", position: position)
        }
        if let child = entries[key] {
            return try child.resolveDottedKeyTable(
                isInlineTable: isInlineTable, position: position)
        }
        let table = TOMLSemanticTable(state: isInlineTable ? .inlineDotted : .dotted)
        entries[key] = .table(table)
        return table
    }

    /// Appends a direct child array-of-tables element.
    private func appendTable(
        forKey key: String,
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        let table = TOMLSemanticTable(state: .explicit)
        if let child = entries[key] {
            try child.append(table, position: position)
        } else {
            entries[key] = .arrayOfTables(TOMLSemanticTableArray(first: table))
        }
        return table
    }

    /// Stores a direct child value and rejects duplicate keys.
    private func setValue(
        _ value: TOMLSemanticNode,
        forKey key: String,
        position: TOMLSourcePosition
    ) throws {
        guard entries[key] == nil else {
            throw compositionError("duplicate key", position: position)
        }
        entries[key] = value
    }

    /// Returns the final key component for a non-empty path.
    private func lastComponent(
        _ path: [String],
        position: TOMLSourcePosition
    ) throws -> String {
        guard let component = path.last else {
            throw compositionError("empty key path", position: position)
        }
        return component
    }
}

/// The elements of an array of tables while it is being composed.
///
/// A reference type, so that appending an element does not copy the earlier ones.
final class TOMLSemanticTableArray {
    private(set) var tables: [TOMLSemanticTable]

    init(first table: TOMLSemanticTable) {
        tables = [table]
    }

    func append(_ table: TOMLSemanticTable) {
        tables.append(table)
    }
}

/// A temporary semantic tree node used while composing parser output into final TOML values.
///
/// The final public result is plain Swift containers and scalar values. This node keeps only
/// semantic shape; table-specific mutation and validation lives on `TOMLSemanticTable`.
enum TOMLSemanticNode {
    case table(TOMLSemanticTable)
    case arrayOfTables(TOMLSemanticTableArray)
    case value(any TOMLValue)

    /// Materializes this node into its final public TOML value.
    func materializedValue() throws -> any TOMLValue {
        switch self {
        case .table(let table):
            return try table.materializedTable() as TOMLTable
        case .arrayOfTables(let array):
            return try array.tables.map { try $0.materializedTable() } as TOMLArrayOfTables
        case .value(let value):
            return value
        }
    }

    /// Materializes this node as a final TOML table.
    func materializedTable() throws -> [String: any TOMLValue] {
        switch self {
        case .table(let table):
            return try table.materializedTable()
        case .arrayOfTables, .value:
            throw compositionError("expected table")
        }
    }

    /// Appends a new table to an existing array-of-tables node.
    func append(
        _ table: TOMLSemanticTable,
        position: TOMLSourcePosition
    ) throws {
        switch self {
        case .arrayOfTables(let array):
            array.append(table)
        case .table, .value:
            throw compositionError(
                "array of tables conflicts with existing value",
                position: position
            )
        }
    }

    /// Returns this table only when dotted keys are allowed to extend its state.
    ///
    /// Extending an implicit table defines it, so it becomes `dotted` and a later
    /// header cannot redefine it.
    func resolveDottedKeyTable(
        isInlineTable: Bool,
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticTable {
        switch self {
        case .table(let table):
            guard table.state.canBeExtendedByDottedKey(isInlineTable: isInlineTable) else {
                if table.state.isInlineScoped {
                    throw compositionError(
                        "inline table cannot be extended",
                        position: position
                    )
                }
                throw compositionError(
                    "dotted key cannot extend an explicitly defined table",
                    position: position
                )
            }
            if table.state == .implicit {
                table.state = .dotted
            }
            return table
        case .arrayOfTables, .value:
            throw compositionError(
                "key path conflicts with existing value",
                position: position
            )
        }
    }
}

/// Builds a parse error at the semantic source position.
private func compositionError(
    _ reason: String,
    position: TOMLSourcePosition = TOMLSourcePosition(line: 1, column: 1)
) -> TOMLError {
    TOMLError(
        reason: reason,
        line: position.line,
        column: position.column
    )
}
