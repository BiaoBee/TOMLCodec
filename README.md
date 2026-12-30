# TOMLCodec

[![Swift 6.2+](https://img.shields.io/badge/Swift-6.2%2B-F05138.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/Platforms-Apple%20%7C%20Linux%20%7C%20Swift--supported-0A84FF.svg)](https://github.com/BiaoBee/TOMLCodec)
[![Release](https://img.shields.io/github/v/release/BiaoBee/TOMLCodec)](https://github.com/BiaoBee/TOMLCodec/releases)
[![License](https://img.shields.io/github/license/BiaoBee/TOMLCodec)](https://github.com/BiaoBee/TOMLCodec/blob/main/LICENSE)

TOMLCodec is a Swift package for parsing TOML 1.1 documents into plain Swift
semantic values, or decoding them into your own `Decodable` types. It provides a
small public API for applications and tools that need to read TOML configuration.

The parser validates TOML syntax and the semantic rules that matter when a
document is materialized into a table, including duplicate keys, table
redefinitions, inline-table sealing, value/table conflicts, and array-of-tables
composition.

## Contents

- [TOMLCodec](#tomlcodec)
  - [Contents](#contents)
  - [Features](#features)
  - [Requirements](#requirements)
  - [Installation](#installation)
  - [Quick Start](#quick-start)
  - [Decoding](#decoding)
  - [Public API](#public-api)
  - [Value Mapping](#value-mapping)
  - [Working with Tables](#working-with-tables)
  - [Date and Time Values](#date-and-time-values)
  - [Error Handling](#error-handling)
  - [TOML Coverage](#toml-coverage)
  - [References](#references)
  - [License](#license)

## Features

- Parses TOML 1.1 from `String` input.
- Decodes `Decodable` types from `String` or UTF-8 `Data` with `TOMLDecoder`.
- Returns dynamic Swift containers: dictionaries, arrays, scalars, and TOML
  date/time value types.
- Supports TOML tables, dotted keys, quoted keys, inline tables, arrays, nested
  arrays, and arrays of tables.
- Preserves TOML integer semantics by returning integers as `Int64`.
- Handles TOML date/time families separately instead of collapsing them all into
  `Date`.
- Throws readable `TOMLError` values with one-based line and column locations.
- Has no package dependencies.
- Includes conformance coverage against the vendored `toml-lang/toml-test`
  `v2.2.0` TOML 1.1 fixture manifest.

## Requirements

- Swift tools version 6.2 or newer.
- Swift language mode 6.
- Apple platforms, Linux, and other Swift-supported platforms should work as
  long as Foundation is available for date/time convenience APIs.

## Installation

Add TOMLCodec to the dependencies in `Package.swift`:

```swift
// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Example",
    dependencies: [
        .package(url: "https://github.com/BiaoBee/TOMLCodec.git", from: "0.2.0")
    ],
    targets: [
        .executableTarget(
            name: "Example",
            dependencies: ["TOMLCodec"]
        )
    ]
)
```

Then import the library:

```swift
import TOMLCodec
```

Adjust the version requirement to match the release range you use for your
project.

## Quick Start

Parse a TOML document with `TOML.table(from:)`:

```swift
import TOMLCodec

let source = """
title = "Example"
enabled = true
count = 2
created = 2026-06-06
tags = ["swift", "toml"]

[owner]
name = "Biao"

[[products]]
name = "Hammer"
sku = 738594937

[[products]]
name = "Nail"
sku = 284758393
"""

let table = try TOML.table(from: source)

let title = table["title"] as? String
let enabled = table["enabled"] as? Bool
let count = table["count"] as? Int64
let created = table["created"] as? TOMLLocalDate
let tags = table["tags"] as? TOMLArray
let owner = table["owner"] as? TOMLTable
let products = table["products"] as? TOMLArrayOfTables
```

## Decoding

`TOMLDecoder` decodes a document into your own types:

```swift
import Foundation
import TOMLCodec

struct Config: Decodable {
    struct Server: Decodable {
        let host: String
        let port: Int
        let timeout: Double?
    }

    let title: String
    let created: Date
    let server: Server
}

let source = """
title = "Example"
created = 2026-06-06T07:32:00Z

[server]
host = "127.0.0.1"
port = 8080
"""

let config = try TOMLDecoder().decode(Config.self, from: source)
```

`decode(_:from:)` also accepts `Data`, which must be valid UTF-8 and may start
with one byte-order mark.

A value decodes only when its TOML type fits the Swift type:

| Swift type | Decodes from |
| --- | --- |
| `String`, `Bool` | string, boolean |
| `Int`, `UInt`, and sized variants up to 64 bits | integer that fits the type |
| `Double`, `Float` | float only, so write `1.0` rather than `1` |
| `Decimal` | integer or float (floats have `Double` precision) |
| `URL` | string |
| `Data` | Base64 string |
| `Date` | offset date-time |
| `TOMLLocalDate` and the other three date and time types | the matching TOML type |
| struct, class, `[String: Value]` | table or inline table |
| `[Value]` | array or array of tables |

Unknown keys are ignored. Keys are not renamed, so use `CodingKeys` to map them.
`Int128` and `UInt128` are not supported. In a custom `init(from:)`, read a
`Date`, `URL`, `Data`, or `Decimal` from a container, for example with
`container.decode(Date.self)`; calling `Date(from: decoder)` skips the rules
above.

Invalid TOML throws `TOMLError`. A document that does not match the type, or data
that is not valid UTF-8, throws `DecodingError` with the key path of the value.
Decoding paths are limited to 64 components, counting both keys and array
indices; deeper paths throw `DecodingError.dataCorrupted`.

```swift
do {
    _ = try TOMLDecoder().decode(Config.Server.self, from: "host = 'a'\nport = '80'")
} catch DecodingError.typeMismatch(_, let context) {
    print(context.codingPath.map(\.stringValue)) // ["port"]
}
```

## Public API

The package intentionally exposes a compact API:

```swift
public struct TOML {
    public static func table(from source: String) throws -> TOMLTable
}

public struct TOMLDecoder: Sendable {
    public var userInfo: [CodingUserInfoKey: any Sendable]

    public init()
    public func decode<T: Decodable>(_ type: T.Type, from source: String) throws -> T
    public func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T
}

public protocol TOMLValue {}

public typealias TOMLArray = [any TOMLValue]
public typealias TOMLTable = [String: any TOMLValue]
public typealias TOMLArrayOfTables = [TOMLTable]
```

`TOML.table(from:)` parses the source text and composes it into a semantic TOML
object tree. Syntax and semantic failures throw `TOMLError`.

## Value Mapping

TOMLCodec maps TOML values to these Swift types:

| TOML value | Swift value |
| --- | --- |
| String | `String` |
| Integer | `Int64` |
| Float | `Double` |
| Boolean | `Bool` |
| Local date | `TOMLLocalDate` |
| Local time | `TOMLLocalTime` |
| Local date-time | `TOMLLocalDateTime` |
| Offset date-time | `TOMLOffsetDateTime` |
| Array | `TOMLArray` |
| Inline table | `TOMLTable` |
| Standard table | `TOMLTable` |
| Array of tables | `TOMLArrayOfTables` |

Integers are range-checked and must fit in `Int64`. TOML hexadecimal, octal,
binary, signed decimal, and underscore-grouped integer forms are accepted.

Floats are returned as `Double`, including TOML `inf`, `+inf`, `-inf`, `nan`,
`+nan`, and `-nan`.

## Working with Tables

Tables are plain Swift dictionaries:

```swift
let database = table["database"] as? TOMLTable
let ports = database?["ports"] as? TOMLArray
```

Dotted keys and table headers are composed into nested dictionaries:

```toml
server.host = "127.0.0.1"

[server.tls]
enabled = true
```

```swift
let server = table["server"] as? TOMLTable
let host = server?["host"] as? String
let tls = server?["tls"] as? TOMLTable
let tlsEnabled = tls?["enabled"] as? Bool
```

Arrays of tables are represented as arrays of table dictionaries:

```toml
[[fruit]]
name = "apple"

[[fruit.variety]]
name = "gala"

[[fruit]]
name = "banana"
```

```swift
let fruit = table["fruit"] as? TOMLArrayOfTables
let firstFruitName = fruit?.first?["name"] as? String
let varieties = fruit?.first?["variety"] as? TOMLArrayOfTables
```

Inline tables are sealed according to TOML semantics. For example, extending an
inline table later in the document is rejected:

```toml
profile = { name = "Tom" }
profile.email = "tom@example.com" # throws TOMLError
```

## Date and Time Values

TOML has several date/time value families, and TOMLCodec keeps them distinct.
Values come from parsed documents, or from TOML text such as
`TOMLLocalDate("2026-06-06")`, which returns `nil` if the text is invalid.
`TOMLLocalDate` can also be built from components, which are not validated. All
four types are `Codable`; with encoders such as `JSONEncoder`, they encode as
strings containing TOML date/time text. In TOML documents they appear as
date/time values:

```toml
created = 2026-06-06
starts = 07:32:00
modified = 1979-05-27T07:32:00
published = 1979-05-27T07:32:00Z
```

```swift
let table = try TOML.table(from: tomlString)

let created = table["created"] as? TOMLLocalDate
if let created {
    print(created.year)   // 2026
    print(created.month)  // 6
    print(created.day)    // 6
}

let starts = table["starts"] as? TOMLLocalTime
if let starts {
    print(starts.hour)    // 7
    print(starts.minute)  // 32
}

let modified = table["modified"] as? TOMLLocalDateTime
if let modified {
    print(modified.date)  // TOMLLocalDate(year: 1979, month: 5, day: 27)
    print(modified.time)  // TOMLLocalTime(hour: 7, minute: 32, second: 0, nanosecond: 0)
}

let published = table["published"] as? TOMLOffsetDateTime
if let published {
    print(published.localDate)   // TOMLLocalDate(year: 1979, month: 5, day: 27)
    print(published.localTime)   // TOMLLocalTime(hour: 7, minute: 32, second: 0, nanosecond: 0)
    print(published.offsetMinutes) // 0 (UTC)
}
```

Date and time types store parsed components. When you need Foundation interop,
they provide conversions to absolute instants:

```swift
import Foundation

let modified = table["modified"] as? TOMLLocalDateTime
if let modified {
    // Resolve using a calendar and time zone
    let calendar = Calendar(identifier: .gregorian)
    let calendarInstant = modified.date(calendar: calendar)

    // Or resolve using a fixed UTC offset
    let offsetInstant = modified.date(offsetMinutes: 0)
}

let published = table["published"] as? TOMLOffsetDateTime
if let published {
    // Access the resolved absolute instant
    let instant = published.date
}
```

The parser validates date/time text before constructing parsed values.

`TOMLOffsetDateTime.date` and `date(offsetMinutes:)` apply Gregorian rules to
every year, as TOML requires. `date(calendar:)` follows the calendar you pass in;
Foundation's Gregorian calendar uses Julian rules before October 1582.

## Error Handling

Parsing and semantic-composition failures throw `TOMLError`:

```swift
do {
    _ = try TOML.table(from: "name =")
} catch let error as TOMLError {
    print(error.reason)      // "expected value"
    print(error.line)        // 1
    print(error.column)      // 7
    print(error.description) // "TOML Error: line 1, column 7: expected value"
}
```

`line` and `column` are one-based positions in the input source.

Common rejected documents include:

- Syntax errors such as unterminated strings, malformed arrays, and invalid
  table headers.
- Invalid scalar forms such as leading-zero decimal integers, out-of-range
  integers, invalid float exponents, and invalid date/time values.
- Duplicate keys.
- Table redefinitions.
- Attempts to treat an existing scalar as a table.
- Attempts to extend an inline table after it has been defined.
- Array-of-tables conflicts.
- A key or table header with more than 64 parts.
- A value nested more than 64 levels deep, counting arrays, inline tables, and
  dotted keys inside inline tables.

## TOML Coverage

TOMLCodec targets TOML 1.1. The test suite includes both focused unit tests and
the vendored `toml-lang/toml-test` `v2.2.0` TOML 1.1 fixture manifest.

The fixture coverage includes:

- Valid TOML 1.1 documents parsed and compared with upstream tagged JSON
  expectations.
- Invalid syntax fixtures rejected by the source parser.
- Invalid semantic-composition fixtures rejected while materializing the final
  table.
- Invalid byte-encoding fixtures rejected by `TOMLDecoder` from `Data`.
- Valid documents decoded again through `TOMLDecoder` and compared with the same
  expectations.

## References

- [TOML 1.1 specification](https://toml.io/en/v1.1.0)
- [`toml-lang/toml-test`](https://github.com/toml-lang/toml-test)
- [Swift Package Manager](https://www.swift.org/package-manager/)
- [Swift.org](https://www.swift.org)

## License

TOMLCodec is released under the MIT License. See [LICENSE](LICENSE) for details.
