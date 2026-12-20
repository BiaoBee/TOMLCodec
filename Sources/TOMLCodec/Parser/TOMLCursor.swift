//
//  TOMLCursor.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

struct TOMLSourcePosition: Equatable, Sendable {
    let line: Int
    let column: Int
}

struct TOMLCursor {
    private let scalars: [Unicode.Scalar]
    private(set) var scalarOffset = 0
    private(set) var scalarPosition = TOMLSourcePosition(line: 1, column: 1)

    init(_ source: String) {
        scalars = Array(source.unicodeScalars)
        // A byte-order mark is allowed only at the very start of a document.
        if scalars.first == .byteOrderMark {
            scalarOffset = 1
        }
    }

    var current: Unicode.Scalar? {
        guard scalars.indices.contains(scalarOffset) else {
            return nil
        }
        return scalars[scalarOffset]
    }

    var isAtEnd: Bool {
        current == nil
    }

    mutating func advance() {
        guard !isAtEnd else {
            return
        }
        scalarOffset += 1
        scalarPosition = TOMLSourcePosition(
            line: scalarPosition.line,
            column: scalarPosition.column + 1
        )
    }

    mutating func match(_ scalar: Unicode.Scalar) -> Bool {
        guard current == scalar else {
            return false
        }
        advance()
        return true
    }

    mutating func skipHorizontalWhitespace() {
        while current?.isTOMLHorizontalWhitespace == true {
            advance()
        }
    }

    mutating func matchNewline() -> Bool {
        if match(.lineFeed) {
            scalarPosition = TOMLSourcePosition(line: scalarPosition.line + 1, column: 1)
            return true
        }
        guard current == .carriageReturn, scalars.indices.contains(scalarOffset + 1),
            scalars[scalarOffset + 1] == .lineFeed
        else {
            return false
        }
        advance()
        advance()
        scalarPosition = TOMLSourcePosition(line: scalarPosition.line + 1, column: 1)
        return true
    }
}
