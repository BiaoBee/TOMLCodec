# TOMLCodec Codable design

Dec 20, 2026 · Biao Luo

## Summary

TOMLCodec gets a Foundation-style `TOMLDecoder` in 0.2.0 and a `TOMLEncoder` in 0.3.0. The decoder is being implemented on `feature/codable`; the encoder has not started.

- **Built on the current parser.** `TOML.table(from:)` stays unchanged, and the decoder reads the table it produces.
- **Strict by default.** TOML types are not silently converted into one another.
- **No new dependencies.**

## Public API

The two types mirror `JSONDecoder` and `JSONEncoder`, so Swift users already know how to call them.

```swift
public struct TOMLDecoder: Sendable {
    public var userInfo: [CodingUserInfoKey: any Sendable] = [:]

    public init()
    public func decode<T: Decodable>(_ type: T.Type, from source: String) throws -> T
    public func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T
}

public struct TOMLEncoder: Sendable {
    public var userInfo: [CodingUserInfoKey: any Sendable] = [:]

    public init()
    public func encode<T: Encodable>(_ value: T) throws -> String
}
```

There are no key strategies in the first releases; use `CodingKeys` to map names. A strategy can be added later.

`Data` input must be valid UTF-8, which lets the 11 deferred encoding fixtures be tested. The check decodes the bytes and compares them with the result, because `String(validating:as:)` needs macOS 15.

The four date and time types also become `Codable`. Outside TOML coders, such as with `JSONEncoder`, each is one TOML string, for example `"2026-12-20"`. The existing formatter reads and writes it, so invalid values are rejected.

Each type gets a public `init?(_ string: String)`. The existing `TOMLLocalDate` initializer does not validate, so encoding an invalid date throws `EncodingError`.

## Type mapping

A value decodes only when its TOML type fits the Swift type; anything else throws.

| Swift type | Decodes from | Encodes as |
| --- | --- | --- |
| `String`, `Bool` | string, boolean | the same |
| `Int`, `UInt` and sized variants | integer that fits the type | integer; above `Int64.max` throws |
| `Double`, `Float` | float only | float, including `inf` and `nan`; `Float` keeps its own shortest form |
| `Decimal` | integer or float (float precision is limited to `Double`) | integer if whole and within `Int64`, otherwise float |
| `URL` | string | string |
| `Data` | Base64 string | Base64 string |
| `Date` | offset date-time only | offset date-time in UTC |
| `TOMLLocalDate` and the other three | the matching TOML type | the same |
| struct, class, `[String: V]` | table or inline table | table |
| `[V]` | array or array of tables | array, or array of tables for tables |

### Numbers

- `Float` takes the nearest value, and throws only if a finite number would become infinite.
- `Decimal` is read from the float’s shortest text, so `3.133` stays `3.133`. Digits beyond `Double` precision are lost.
- `Int128` and `UInt128` are not supported.

### Dates

- `Date` rejects local dates and times, because they name no instant without a time zone.
- `Date` stores seconds as a `Double`, so a round trip may not give an equal value. Tests compare with a tolerance.
- Encoding a `Date` outside years 0000 to 9999 throws.
- `Date` and the four TOML types need explicit handling in both coders.

### Encoding rules

- Keys keep the order of the `encode` calls, except that plain values are written before `[tables]`.
- Dictionary keys are sorted and never renamed. A private marker protocol on `Dictionary` tells them apart from structs. `Set` order can still differ between runs.
- A non-empty array holding only tables is written as `[[tables]]`. Other arrays are inline, with any tables in them as inline tables.
- Empty arrays are written as `[]`, and empty tables keep their header.
- Keys are quoted when they cannot be bare. Control characters in strings are escaped.
- A `nil` property or dictionary value is omitted. A `nil` inside an array throws, because TOML has no null.
- Nesting or key paths beyond 64 throw, so the output can always be parsed. This also stops cyclic class references.
- The top-level value must encode as a table.

## Errors

Callers get the standard Swift errors, with a key path such as `server.port`.

| Failure | Error |
| --- | --- |
| Invalid TOML syntax or semantics | `TOMLError`, with line and column |
| Invalid UTF-8 | `DecodingError.dataCorrupted` |
| Missing key, wrong type, number out of range | `DecodingError` |
| Value TOML cannot express | `EncodingError` |

Decoding errors carry no line number, because the parsed table drops source positions. Unknown keys are ignored, as `JSONDecoder` does.

## Sendable

`TOMLTable` is not `Sendable` today, and the new API does not depend on changing that. The decoder returns your own types.

Making `TOMLValue` require `Sendable` could break code that conforms its own types to it. It is best handled as a separate change.

## Implementation plan

Eleven steps in two releases. Each step is a small diff that builds, passes its tests and can be reviewed on its own.

### Progress (Dec 26, 2026)

Branch `feature/codable`, pushed. 143 tests pass locally, and CI passes on macOS and Ubuntu.

| Step | Status | Commit |
| --- | --- | --- |
| 1. `Codable` date and time types | done | `c1baf49` |
| 2. Structs and scalars | done | `e625198` |
| 3. Arrays, dictionaries, single values | done | `c588cd0` |
| 4. Foundation and TOML types | done | `3476921` |
| 5. `Data` input | done | `09d1488` |
| 6. Conformance and documentation | in [PR #2](https://github.com/BiaoBee/TOMLCodec/pull/2) | `be40b3a` |
| 7–11. Encoder | not started | — |
| Release 0.2.0, decoder and encoder together | after step 11 | — |

Decision (Dec 20, 2026): nothing is released until the encoder is done. This replaces the separate 0.2.0 and 0.3.0 releases described below.

Decoder paths are limited to 64 components. Deeper values throw
`DecodingError.dataCorrupted`, avoiding stack exhaustion with recursive
`Decodable` types on small thread stacks.

Differences from the plan:

- The 11 encoding fixtures are tested in `TOMLFixtureTests`, which already loads them, not in `DecoderDataTests`.
- `decodeValidFixtures` and `AnyTOMLValue` are in `TOMLFixtureTests`, so the JSON comparison stays private.

### Definition of done, for every step

- `swift format lint --recursive Sources Tests` is clean and `swift test` passes.
- CI passes on macOS and Ubuntu with Swift 6.2.
- New source files carry the standard header, and public symbols have doc comments.
- You have reviewed the diff before it is committed.

New code goes in `Sources/TOMLCodec/Coding/`. The parser and composer do not change.

### Release 0.2.0: decoder

#### Step 1. `Codable` date and time types

File: `Coding/TOMLDateCoding.swift`.

Add `init?(_ string: String)` and `Codable` to all four types, using `TOMLDateTimeFormatter`.

Acceptance criteria:

- Each type encodes to one canonical TOML string with `JSONEncoder` and decodes back to an equal value.
- `init?` returns `nil` for invalid text and for text of another date type.
- Encoding `TOMLLocalDate(year: 2026, month: 13, day: 1)` throws `EncodingError`.

Tests (`DateCodingTests`):

- `roundTripThroughJSON`: each type, including nanoseconds, a leap second, and offsets `Z` and `±23:59`.
- `rejectInvalidStrings`: `2026-02-30`, `25:00:00`, an offset date-time given to `TOMLLocalDateTime`.
- `throwWhenEncodingInvalidDate`.

#### Step 2. `TOMLDecoder` for structs and scalars

Files: `Coding/TOMLDecoder.swift`, `Coding/TOMLDecoding.swift`.

Public `TOMLDecoder` with `decode(_:from: String)`, the keyed container, `String`, `Bool`, `Double`, `Float` and every integer width.

Acceptance criteria:

- A flat and a nested struct decode. Unknown keys are ignored, and a missing optional is `nil`.
- A missing key, wrong type or out-of-range number throws `DecodingError` with the full key path.
- A type mismatch never recurses: one function handles every primitive.
- Invalid TOML throws `TOMLError`.

Tests (`DecoderScalarTests`):

- `decodeNestedStruct`.
- `rejectTypeMismatch`: parameterized over every primitive type.
- `rejectOutOfRangeIntegers`: the limits of each width, one past them, and a negative into `UInt`.
- `rejectIntegerForDouble`, `roundFloat`, `rejectFloatOverflow`.
- `reportKeyPath`: `server.port`.
- `throwTOMLErrorForSyntax`.

#### Step 3. Arrays, dictionaries and single values

Add the unkeyed and single-value containers, `superDecoder`, and `userInfo`.

Acceptance criteria:

- Arrays, nested arrays, arrays of tables, `[String: V]`, `[Int: V]`, `Set`, raw-value enums and class inheritance decode.
- An error inside an array includes the index in its key path.
- `userInfo` reaches a custom `init(from:)`.

Tests (`DecoderContainerTests`): one per item above, plus `decodeEmptyArrayAndTable` and `keepDictionaryKeys` with `some_key`.

#### Step 4. Foundation and TOML types

Handle `Date`, the four TOML types, `URL`, `Data` and `Decimal` as in the type mapping.

Acceptance criteria:

- `Date` accepts only an offset date-time.
- A TOML date type accepts only the matching TOML value, never a string.
- `Decimal` keeps `3.133` exactly.

Tests (`DecoderSpecialTypeTests`): an accepted and a rejected case for each type, plus `Date` before 1582.

#### Step 5. `Data` input

Add `decode(_:from: Data)`.

Acceptance criteria:

- Invalid UTF-8 throws `DecodingError.dataCorrupted`.
- One leading byte-order mark is accepted, and two are rejected.

Tests (`DecoderDataTests`): `decodeUTF8Data`, `acceptOneByteOrderMark`, `rejectTwoByteOrderMarks`, and the 11 encoding fixtures.

#### Step 6. Conformance, documentation and release

Acceptance criteria:

- All 214 valid fixtures decode through `TOMLDecoder` and match the expected JSON.
- README documents the decoder, and its examples run as tests.
- `TEST_STATUS.md` is current.

Tests: `decodeValidFixtures`, using a test-only `AnyTOMLValue: Decodable`. The JSON comparison in `TOMLFixtureTests` changes from private to internal so both suites share it.

### Release 0.3.0: encoder

#### Step 7. TOML writer for values

File: `Coding/TOMLWriter.swift`. An internal ordered tree and the text for scalars, keys and inline values.

Acceptance criteria:

- Every written value parses back to the same value.
- Keys are bare when allowed and quoted otherwise.

Tests (`WriterValueTests`): control characters, quotes, backslashes, Unicode, empty strings and keys, `inf`, `nan`, `-0.0`, `Int64` limits.

#### Step 8. `TOMLEncoder` and its containers

Files: `Coding/TOMLEncoder.swift`, `Coding/TOMLEncoding.swift`.

Acceptance criteria:

- Structs, arrays, enums and class inheritance encode through `encode(_:)`.
- A `nil` property is omitted. A `nil` in an array, a top-level non-table and `UInt64` above `Int64.max` throw `EncodingError` with the key path.

Tests (`EncoderTests`): one per rule, comparing exact output.

#### Step 9. Table layout

Acceptance criteria:

- Plain values come before `[tables]`, each group in `encode` order.
- A non-empty array of only tables becomes `[[tables]]`. Other arrays are inline.
- Empty arrays and empty tables survive a round trip.

Tests (`EncoderLayoutTests`): expected output for nested tables, nested arrays of tables, mixed arrays and empty containers.

#### Step 10. Special types, sorting and limits

Acceptance criteria:

- `Date`, the TOML types, `URL`, `Data` and `Decimal` encode as in the type mapping.
- Dictionary keys are sorted. Struct key order is kept.
- A `Date` outside years 0000 to 9999 throws.
- Total nesting beyond 64 throws, including a class that references itself. This is slightly stricter than the parser.

Tests: `encodeSpecialTypes`, `sortDictionaryKeys`, `rejectDateOutOfRange`, `acceptDepthAtLimit`, `rejectDepthPastLimit`, `rejectCycle`.

#### Step 11. Round trips, documentation and release

Acceptance criteria:

- Each valid fixture survives decode, encode and parse with equal values.
- README and `TEST_STATUS.md` cover the encoder.

Tests: `roundTripValidFixtures`, `roundTripStructs`.

## Decisions to confirm

The design above assumes these answers.

| Decision | Proposed | Alternative |
| --- | --- | --- |
| API shape | `TOMLDecoder` and `TOMLEncoder` types | static methods on `TOML` |
| Order of work | decoder first, then encoder | both in one release |
| Local dates into `Date` | rejected | a time-zone strategy |
| Integer into `Double` (`ratio = 1`) | rejected | accepted |
| Key strategies (snake case) | left out for now | included from the start |
