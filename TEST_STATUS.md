# Test Status

Status as of 2026-12-20.

## Summary

The current parser and semantic composer milestone is covered by focused Swift
unit tests and the third-party
[`toml-lang/toml-test`](https://github.com/toml-lang/toml-test) `v2.2.0`
fixture corpus for TOML 1.1.

The latest full run passes:

- 135 Swift tests
- 18 Swift Testing suites
- 214 third-party valid TOML 1.1 fixtures accepted and compared with upstream
  tagged JSON results
- 397 third-party invalid syntax fixtures rejected
- 59 third-party invalid semantic-composition fixtures rejected
- 11 third-party invalid encoding fixtures confirmed as deferred to a future
  `Data` decoder boundary

## Fixture Corpus

The vendored fixture snapshot lives under
`Tests/TOMLCodecTests/Fixtures/toml-test-v2.2.0`. The upstream MIT license is
preserved in that directory.

`TOMLFixtureTests` reads the upstream `tests/files-toml-1.1.0` manifest:

| Fixture group | Count | Current handling |
| --- | ---: | --- |
| Valid TOML 1.1 documents | 214 | Parsed and compared with upstream tagged JSON |
| Invalid syntax documents | 397 | Rejected by `TOMLDocumentParser` |
| Invalid encoding documents | 11 | Deferred to a future `Data` decoder boundary |
| Invalid semantic-composition documents | 59 | Rejected by `TOMLSemanticComposer` |
| Total upstream TOML 1.1 fixtures | 681 | Accounted for |

## Focused Suites

The focused local suites cover parser behavior, public API behavior, and README
examples that the document-level corpus does not directly observe:

- `TOMLCursorTests`
- `TOMLStringParserTests`
- `TOMLValueParserTests`
- `TOMLDocumentParserTests`
- `TOMLKeyPathTests`
- `DateTimeFormatterTests`
- `DateTimeTests`
- `TOMLCoreTests`
- `TOMLSemanticComposerTests`
- `TOMLRobustnessTests`
- `DateCodingTests`
- `DecoderScalarTests`
- `DecoderContainerTests`
- `DecoderSpecialTypeTests`
- `TOMLGregorianDateFormatterTests`
- `PublicAPITests`
- `ReadmeExamplesTests`

## Semantic Composition

`TOMLDocumentParser` preserves source declarations in order. The semantic
composer then materializes those declarations into the TOML object tree used by
the public `TOML.table(from:)` entry point.

The 59 entries in `deferredCompositionFixtures` are upstream-invalid documents
that are syntactically parseable but rejected during semantic composition. They
cover:

- Duplicate keys
- Table redefinitions
- Value, table, and array-of-tables conflicts
- Invalid extension of inline tables and arrays
- Dotted-key overwrite conflicts

## Current Limits

- Fixture result comparison encodes the production `TOML.table(from:)` result
  into the upstream tagged JSON shape before comparing against third-party
  expectation files.
- The parser accepts `String`. Invalid UTF-8 byte sequences must be rejected by
  a future `Data` decoder entry point before source parsing.

## Verification

Run the complete suite with:

```sh
HOME=/tmp/codex-home \
CLANG_MODULE_CACHE_PATH=/tmp/codex-clang-cache \
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift \
test --scratch-path /tmp/TOMLCodec-build
```
