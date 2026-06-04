//
//  TOMLCoreTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Testing

@testable import TOMLCodec

@Suite struct TOMLCoreTests {
    @Test func parseErrorIncludesReadableLocationAndPath() {
        let error = TOML.ParseError(
            reason: "duplicate key",
            line: 3,
            column: 7,
            path: #""products"/0/"name""#
        )

        #expect(error.description == #"line 3, column 7: duplicate key (at "products"/0/"name")"#)
    }
}
