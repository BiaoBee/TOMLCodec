//
//  TOMLCursorTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 31/05/2026.
//

import Testing

@testable import TOMLCodec

@Suite("TOML cursor tests")
struct TOMLCursorTests {
    @Test("Advance through Unicode scalars")
    func advanceThroughUnicodeScalars() {
        var cursor = TOMLCursor("aβ")

        #expect(cursor.current == "a")
        #expect(cursor.scalarPosition == TOMLSourcePosition(line: 1, column: 1))
        cursor.advance()
        #expect(cursor.current == "β")
        #expect(cursor.scalarPosition == TOMLSourcePosition(line: 1, column: 2))
        cursor.advance()
        #expect(cursor.isAtEnd)
        #expect(cursor.current == nil)
    }

    @Test("Consume LF and CRLF newlines")
    func consumeLFAndCRLFNewlines() {
        var cursor = TOMLCursor("\n\r\nx")

        let matchedLF = cursor.matchNewline()
        #expect(matchedLF)
        #expect(cursor.scalarPosition == TOMLSourcePosition(line: 2, column: 1))
        let matchedCRLF = cursor.matchNewline()
        #expect(matchedCRLF)
        #expect(cursor.scalarPosition == TOMLSourcePosition(line: 3, column: 1))
        #expect(cursor.current == "x")
    }

    @Test("Leave standalone carriage return unmatched")
    func leaveStandaloneCarriageReturnUnmatched() {
        var cursor = TOMLCursor("\r")

        let matched = cursor.matchNewline()
        #expect(!matched)
        #expect(cursor.current == "\r")
        #expect(cursor.scalarPosition == TOMLSourcePosition(line: 1, column: 1))
    }
}
