# Test Status

Status as of 2026-06-04.

## Summary

The current parser milestone is covered by focused Swift unit tests and the
third-party [`toml-lang/toml-test`](https://github.com/toml-lang/toml-test)
`v2.2.0` fixture corpus for TOML 1.1.

The latest full run passes:

- 70 Swift tests
- 9 Swift Testing suites
- 214 third-party valid TOML 1.1 fixtures accepted and compared with upstream
  tagged JSON results
- 397 third-party invalid syntax fixtures rejected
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
| Invalid semantic-composition documents | 59 | Deferred to the composition milestone |
| Total upstream TOML 1.1 fixtures | 681 | Accounted for |

## Focused Suites

The local Swift suites cover parser behavior that the document-level corpus
does not directly observe:

- `TOMLCursorTests`
- `TOMLStringParserTests`
- `TOMLValueParserTests`
- `ParserTests`
- `TOMLKeyPathTests`
- `DateTimeFormatterTests`
- `DateTimeTests`
- `TOMLCoreTests`

## Deferred Composition

`TOMLDocumentParser` currently preserves source declarations in order. It does
not compose them into a semantic object tree yet.

The 59 entries in `deferredCompositionFixtures` are upstream-invalid documents
that must be rejected during the future composition milestone. They cover:

- Duplicate keys
- Table redefinitions
- Value, table, and array-of-tables conflicts
- Invalid extension of inline tables and arrays
- Dotted-key overwrite conflicts

## Current Limits

- Fixture result comparison uses a test-only composer. Production semantic
  composition remains a future milestone.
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
