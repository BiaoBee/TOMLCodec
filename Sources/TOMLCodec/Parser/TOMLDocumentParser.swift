//
//  TOMLDocumentParser.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

/// Parses a complete TOML document into an ordered source model.
///
/// Semantic composition is intentionally separate. This parser preserves the
/// source-level key paths and table-section ordering needed by that later phase.
struct TOMLDocumentParser {
    var cursor: TOMLCursor

    init(_ source: String) {
        cursor = TOMLCursor(source)
    }

    /// Parses root assignments followed by zero or more table sections.
    mutating func parseDocument() throws -> TOMLDocument {
        var document = TOMLDocument()
        document.rootKeyValues = try parseKeyValuesUntilNextHeader()
        while !cursor.isAtEnd {
            document.sections.append(try parseTableSection())
        }
        return document
    }
}

// MARK: - Table Sections

extension TOMLDocumentParser {
    /// Parses a table header and its following assignments as one section.
    ///
    /// ```toml
    /// [server]
    /// port = 8080
    /// ```
    private mutating func parseTableSection() throws -> TableSection {
        let position = cursor.scalarPosition
        let header = try parseTableHeader()
        return TableSection(
            kind: header.kind,
            keyPath: header.keyPath,
            position: position,
            keyValues: try parseKeyValuesUntilNextHeader()
        )
    }

    /// Parses a `[table]` or `[[array.of.tables]]` header.
    private mutating func parseTableHeader() throws -> (
        kind: TableSection.Kind,
        keyPath: TOMLKeyPath
    ) {
        let kind = try parseTableHeaderKind()
        cursor.skipHorizontalWhitespace()
        let keyPath = try parseKeyPath()
        try matchTableHeaderClosingDelimiter(kind: kind, path: keyPath.description)
        try finishStatementLine(path: keyPath.description)
        return (kind, keyPath)
    }

    /// Distinguishes `[table]` from `[[array.of.tables]]` by its opening brackets.
    private mutating func parseTableHeaderKind() throws -> TableSection.Kind {
        guard cursor.match(.leftBracket) else {
            throw error("expected table header")
        }
        return cursor.match(.leftBracket) ? .arrayOfTables : .table
    }

    /// Matches `]` or `]]` according to the opening header kind.
    private mutating func matchTableHeaderClosingDelimiter(
        kind: TableSection.Kind,
        path: String
    ) throws {
        switch kind {
        case .table:
            guard cursor.match(.rightBracket) else {
                throw error("expected ']' after table header", path: path)
            }
        case .arrayOfTables:
            guard cursor.match(.rightBracket), cursor.match(.rightBracket) else {
                throw error(
                    "expected ']]' after array-of-tables header",
                    path: path
                )
            }
        }
    }
}

// MARK: - Key-Value Pairs

extension TOMLDocumentParser {
    /// Parses assignments until the next header or end of input.
    ///
    /// Parsing stops before `[[fruits]]` in:
    /// ```toml
    /// name = "apple"
    /// [[fruits]]
    /// ```
    private mutating func parseKeyValuesUntilNextHeader() throws -> [KeyValuePair] {
        var keyValues: [KeyValuePair] = []
        while true {
            try skipDocumentTrivia()
            guard !cursor.isAtEnd, !isAtTableHeader else {
                return keyValues
            }
            keyValues.append(try parseKeyValuePair())
        }
    }

    /// Whether the next document statement begins with a table header.
    private var isAtTableHeader: Bool {
        cursor.current == .leftBracket
    }

    /// Parses one assignment, such as `server.port = 8080`.
    private mutating func parseKeyValuePair() throws -> KeyValuePair {
        let position = cursor.scalarPosition
        let keyPath = try parseKeyPath()
        let path = keyPath.description
        try matchKeyValueSeparator(path: path)
        let value = try parseAssignedValue(path: path)
        try finishStatementLine(path: path)
        return KeyValuePair(keyPath: keyPath, value: value, position: position)
    }

    /// Matches the `=` between a key path and its value.
    private mutating func matchKeyValueSeparator(path: String) throws {
        guard cursor.match(.equalsSign) else {
            throw error("expected '=' after key", path: path)
        }
        cursor.skipHorizontalWhitespace()
    }

    /// Parses the value on the right-hand side of an assignment.
    private mutating func parseAssignedValue(path: String) throws -> TOMLDocument.Value {
        var valueParser = TOMLValueParser(cursor: cursor, path: path)
        let value = try valueParser.parseValue()
        cursor = valueParser.cursor
        return value
    }

    /// Parses a key path such as `name`, `server.database`, or `"site"."google.com"`.
    ///
    /// Horizontal whitespace around dots and after the final component is consumed.
    /// The terminating `=` or `]` remains for the caller to validate.
    private mutating func parseKeyPath() throws -> TOMLKeyPath {
        var keyParser = TOMLKeyParser(cursor: cursor, path: nil)
        let keyPath = try keyParser.parseKeyPath()
        cursor = keyParser.cursor
        return keyPath
    }
}

// MARK: - Statement Trivia

extension TOMLDocumentParser {
    /// Accepts only whitespace, an optional comment, and a line ending after a statement.
    private mutating func finishStatementLine(path: String?) throws {
        cursor.skipHorizontalWhitespace()
        if try skipCommentLine() || matchNewline() {
            return
        }
        guard cursor.isAtEnd else {
            throw error("expected newline or end of file", path: path)
        }
    }

    /// Skips spaces, blank lines, and comments between document statements.
    private mutating func skipDocumentTrivia() throws {
        while true {
            cursor.skipHorizontalWhitespace()
            if try skipCommentLine() || matchNewline() {
                continue
            }
            return
        }
    }

    /// Skips a comment when the cursor is positioned at `#`.
    private mutating func skipCommentLine() throws -> Bool {
        guard cursor.match(.commentMarker) else {
            return false
        }
        while let scalar = cursor.current, !(try matchNewline()) {
            guard !scalar.isForbiddenSingleLineControl else {
                throw error("control character is not allowed in comment")
            }
            cursor.advance()
        }
        return true
    }

    /// Matches LF or CRLF and rejects a standalone carriage return.
    private mutating func matchNewline() throws -> Bool {
        if cursor.matchNewline() {
            return true
        }
        guard cursor.current != "\r" else {
            throw error("carriage return must be followed by a line feed")
        }
        return false
    }
}

// MARK: - Diagnostics

extension TOMLDocumentParser {
    /// Creates a parse error at the cursor's current position.
    private func error(_ reason: String, path: String? = nil) -> TOML.ParseError {
        TOML.ParseError(
            reason: reason,
            line: cursor.scalarPosition.line,
            column: cursor.scalarPosition.column,
            path: path
        )
    }
}
