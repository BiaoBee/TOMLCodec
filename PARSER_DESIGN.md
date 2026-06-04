# TOML Parser Design

## Summary

Build an internal, recursive-descent TOML 1.1 parser that traverses a `String`
with a cursor and produces an ordered source model. Keep semantic composition
into a native Swift object tree as a later milestone. Do not introduce a
tokenizer or formatting-preserving syntax tree.

Target the released [TOML 1.1 specification](https://toml.io/en/v1.1.0).

## Internal Model

Keep the `TOML` namespace and date/time containers internal during this
milestone. Defer all public API design until the composition milestone.

Add distinct TOML date/time values so local values are not collapsed into
`Foundation.Date`. Raw component construction remains internal because
validation belongs to the parser:

```swift
extension TOML {
    struct LocalDate {
        let year: Int
        let month: Int
        let day: Int
        var dateComponents: DateComponents { get }

        init(_ date: Date, calendar: Calendar)
    }

    struct LocalTime {
        let hour: Int
        let minute: Int
        let second: Int
        let nanosecond: Int
        var dateComponents: DateComponents { get }

        init(_ date: Date, calendar: Calendar)
    }

    struct LocalDateTime {
        let date: LocalDate
        let time: LocalTime
        var dateComponents: DateComponents { get }

        init(_ date: Date, calendar: Calendar)
        func date(calendar: Calendar) -> Date?
        func date(offsetMinutes: Int) -> Date?
    }

    struct OffsetDateTime {
        let localDate: LocalDate
        let localTime: LocalTime
        let offsetMinutes: Int
        var date: Date? { get }

        init?(_ date: Date, offsetMinutes: Int)
    }
}
```

Store fractional seconds as nanoseconds and truncate additional digits rather
than rounding. For offset date-times, also expose the computed absolute instant
as `Date?`. Local forms expose computed `DateComponents` values for Foundation
interoperability. The date-time types are semantic containers and do not
perform validation. Parser internals reject invalid calendar dates, times
outside the RFC 3339 ranges, nanoseconds outside `0...999_999_999`, and offsets
outside `-1439...1439` minutes before constructing these values. Convenience
initializers support Foundation `Date` interoperability. Local values interpret
the instant with a caller-supplied `Calendar`; offset date-times use a fixed
minute offset. A local date-time can also be resolved to an optional `Date`
using either a caller-supplied calendar or a fixed minute offset.

Add an internal `TOML.DateTimeFormatter` that parses complete TOML 1.1
date-time literals into the four semantic types and renders those values as
canonical TOML text. Parsing accepts TOML spelling variants such as omitted
seconds, a space in place of `T`, and fractional precision beyond nanoseconds.
Formatting validates raw component values, emits explicit seconds, uses `T`,
trims fractional trailing zeroes, and emits `Z` for UTC. Render stored
components with a `DateFormatter` configured with a Gregorian UTC calendar and
POSIX locale. Handle fractional nanoseconds and offsets explicitly, and render
year zero as Foundation's `1 BC` representation with the Unicode extended-year
pattern `uuuu`. Preserve RFC 3339 leap-second values lexically with a
`DateFormatter` literal-second pattern because Foundation `Date` normalizes
them. The document parser delegates date-time literal recognition to this
helper.

Keep readable diagnostics internal:

```swift
extension TOML {
    struct ParseError: Error {
        let reason: String
        let line: Int
        let column: Int
        let path: String?
    }
}
```

Render known paths as strings such as `products.0.name`. Quote complex keys
when necessary to avoid ambiguity, for example `servers."api.internal".port`.

## Parser Internals

Create an internal `TOMLCursor` over Unicode scalars. It owns the source index,
lookahead, line, and column tracking. It handles CRLF and LF newlines
consistently.

Parse into a compact internal document model:

```swift
struct TOMLDocument {
    var rootKeyValues: [KeyValuePair]
    var sections: [TableSection]
}

struct TableSection {
    enum Kind {
        case table
        case arrayOfTables
    }

    let kind: Kind
    let keyPath: TOMLKeyPath
    let position: TOMLSourcePosition
    let keyValues: [KeyValuePair]
}

struct KeyValuePair {
    let keyPath: TOMLKeyPath
    let value: TOMLDocument.Value
    let position: TOMLSourcePosition
}

extension TOMLDocument {
    enum Value {
        case string(String)
        case integer(Int64)
        case float(Double)
        case boolean(Bool)
        case localDate(TOML.LocalDate)
        case localTime(TOML.LocalTime)
        case localDateTime(TOML.LocalDateTime)
        case offsetDateTime(TOML.OffsetDateTime)
        case array([Value])
        case inlineTable([KeyValuePair])
    }
}

struct TOMLKeyPath {
    let components: [String]
}
```

Preserve source structure without resolving semantic document paths:

- Before any header, append key-value pairs to `rootKeyValues`.
- For `[server.database]`, append a `.table` section with source key path
  `["server", "database"]`.
- For `[[products]]`, append an `.arrayOfTables` section with source key path
  `["products"]`.
- Parse each table section as one unit: its header followed by assignments until
  the next header or end of input.
- Represent parsed scalar values explicitly without committing to a semantic
  value protocol.
- Keep array and inline-table values recursive and ordered.
- Preserve duplicate declarations for validation during later composition.

Organize recursive parsing around:

```swift
parseDocument()
parseTableSection()
parseKeyValuePair()
parseKeyPath()
parseValue()
parseArray()
parseInlineTable()
parseBareValue()
```

Use a dedicated `TOMLStringParser` for basic and literal strings, including
multiline bodies and escapes. Both value parsing and quoted-key parsing reuse
this string parser.

Support the full TOML 1.1 surface:

- Bare, quoted, and dotted keys
- Basic, literal, multiline basic, and multiline literal strings
- Escapes, multiline trimming, and line-ending backslash folding
- Decimal, hexadecimal, octal, and binary integers with overflow checks
- Floats, exponents, infinities, NaN, and numeric underscore validation
- Booleans
- Four date/time forms
- Mixed and nested arrays
- Multiline inline tables with trailing commas
- Standard table and array-of-tables headers
- Comments, whitespace, and control-character validation

Parsing validates lexical and grammatical correctness only. Duplicate keys,
table redefinitions, implicit parents, inline-table sealing, arrays-of-tables
index resolution, and array/table conflicts belong to the later composition
milestone.

## Test Plan

Add focused Swift Testing coverage for:

- Cursor traversal, lookahead, CRLF handling, and error locations
- Every primitive form, numeric boundary, and invalid numeric syntax
- All string styles, escapes, multiline behavior, and invalid controls
- Bare, quoted, dotted, and empty quoted keys
- Mixed arrays, nested arrays, inline tables, and trailing commas
- Ordered root values, dotted keys, standard sections, and arrays of tables
- Source locations for root values and table sections
- Preservation of duplicate declarations for later semantic validation
- Diagnostic messages with line, column, and source key paths

Use examples and invalid cases derived from the official TOML 1.1
specification. Keep Codable bridging and TOML serialization out of this parser
milestone.

## Assumptions

- The parser accepts `String` only. UTF-8 `Data` validation belongs at a later
  decoder boundary.
- Parsing returns an internal ordered source model. Comments, whitespace, and
  original lexical spelling are intentionally not preserved.
- Semantic composition and public API design belong to a later milestone.
- Re-encoding may use canonical formatting later; preserving the original
  lexical spelling is out of scope.
