//
//  DecoderDataTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation
import TOMLCodec
import Testing

@Suite("TOML decoder data input tests")
struct DecoderDataTests {
    private static let byteOrderMark: [UInt8] = [0xEF, 0xBB, 0xBF]
    private static let document = Array("value = 'héllo'".utf8)

    @Test("Decode UTF-8 data")
    func decodeUTF8Data() throws {
        #expect(try decode(Self.document) == "héllo")
    }

    @Test("Accept one leading byte-order mark")
    func acceptOneByteOrderMark() throws {
        #expect(try decode(Self.byteOrderMark + Self.document) == "héllo")
    }

    @Test("Reject two leading byte-order marks")
    func rejectTwoByteOrderMarks() {
        #expect(throws: TOMLError.self) {
            try decode(Self.byteOrderMark + Self.byteOrderMark + Self.document)
        }
    }

    private func decode(_ bytes: [UInt8]) throws -> String {
        try TOMLDecoder().decode(DecoderTestSupport.Box<String>.self, from: Data(bytes)).value
    }
}
