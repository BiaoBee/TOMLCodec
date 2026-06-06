# Test Fixtures

`toml-test-v2.2.0` is a vendored snapshot of the
[`toml-lang/toml-test`](https://github.com/toml-lang/toml-test) `v2.2.0`
release.

The parser tests use the upstream `tests/files-toml-1.1.0` manifest so that
only fixtures applicable to TOML 1.1 are exercised. The upstream MIT license
is preserved at `toml-test-v2.2.0/LICENSE`.

Valid fixtures are composed through the production semantic layer, encoded into
the upstream tagged JSON shape, and compared with the upstream result files.

`TOMLDocumentParser` is a source parser, so invalid fixtures that require
duplicate-key, table-redefinition, or overwrite detection are checked by the
semantic composer.
Invalid byte fixtures that cannot be decoded as UTF-8 are also listed
explicitly for a future `Data` decoder boundary.
