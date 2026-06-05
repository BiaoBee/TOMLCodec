//
//  TOMLCoreTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Testing

@testable import TOMLCodec

@Suite struct TOMLCoreTests {
    @Test func parseErrorIncludesReadableLocation() {
        let error = TMOLError(
            reason: "duplicate key",
            line: 3,
            column: 7
        )

        #expect(error.description == "line 3, column 7: duplicate key")
    }
}
