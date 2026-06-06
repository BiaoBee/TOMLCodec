//
//  TOMLCoreTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Testing

@testable import TOMLCodec

@Suite("Core TOML tests")
struct TOMLCoreTests {
    @Test("Describe error location")
    func describeErrorLocation() {
        let error = TOMLError(
            reason: "duplicate key",
            line: 3,
            column: 7
        )

        #expect(error.description == "TOML Error: line 3, column 7: duplicate key")
    }
}
