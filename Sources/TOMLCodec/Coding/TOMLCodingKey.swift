//
//  TOMLCodingKey.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

/// A key for an array index or for `super`.
struct TOMLCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int?

    init(stringValue: String) {
        self.stringValue = stringValue
        intValue = nil
    }

    init(intValue: Int) {
        stringValue = "Index \(intValue)"
        self.intValue = intValue
    }
}
