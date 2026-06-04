//
//  TOMLKeyPathTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 01/06/2026.
//

import Testing

@testable import TOMLCodec

@Suite struct TOMLKeyPathTests {
    @Test func keyPathEncodesComponentsCanonically() {
        let keyPath = TOMLKeyPath(components: ["products", "0", "name"])

        #expect(keyPath.description == #""products"/"0"/"name""#)
        #expect(keyPath.components == ["products", "0", "name"])
    }

    @Test func keyPathPreservesEscapedComponents() {
        let keyPath = TOMLKeyPath(components: ["api/v1", "quote\"slash\\line\n"])

        #expect(keyPath.description == #""api/v1"/"quote\"slash\\line\n""#)
    }

    @Test func keyPathPreservesEmptyAndUnicodeComponents() {
        let keyPath = TOMLKeyPath(components: ["", "α😀"])

        #expect(keyPath.description == "\"\"/\"α😀\"")
        #expect(keyPath.components == ["", "α😀"])
    }

    @Test func equivalentKeyPathsHaveEqualHashes() {
        let first = TOMLKeyPath(components: ["server", "database"])
        let second = TOMLKeyPath(components: ["server", "database"])

        #expect(first == second)
        #expect(Set([first, second]).count == 1)
    }
}
