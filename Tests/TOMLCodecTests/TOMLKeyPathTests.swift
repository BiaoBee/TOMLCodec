//
//  TOMLKeyPathTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 01/06/2026.
//

import Testing

@testable import TOMLCodec

@Suite("TOML key path tests")
struct TOMLKeyPathTests {
    @Test("Encode key path components")
    func encodeKeyPathComponents() {
        let keyPath = TOMLKeyPath(components: ["products", "0", "name"])

        #expect(keyPath.description == #""products"/"0"/"name""#)
        #expect(keyPath.components == ["products", "0", "name"])
    }

    @Test("Encode escaped key path components")
    func encodeEscapedKeyPathComponents() {
        let keyPath = TOMLKeyPath(components: ["api/v1", "quote\"slash\\line\n"])

        #expect(keyPath.description == #""api/v1"/"quote\"slash\\line\n""#)
    }

    @Test("Encode empty and Unicode key path components")
    func encodeEmptyAndUnicodeKeyPathComponents() {
        let keyPath = TOMLKeyPath(components: ["", "α😀"])

        #expect(keyPath.description == "\"\"/\"α😀\"")
        #expect(keyPath.components == ["", "α😀"])
    }

    @Test("Hash equivalent key paths equally")
    func hashEquivalentKeyPathsEqually() {
        let first = TOMLKeyPath(components: ["server", "database"])
        let second = TOMLKeyPath(components: ["server", "database"])

        #expect(first == second)
        #expect(Set([first, second]).count == 1)
    }
}
