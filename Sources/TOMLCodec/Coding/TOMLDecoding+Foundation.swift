//
//  TOMLDecoding+Foundation.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

import Foundation

extension TOMLDecoding {
    /// Only an offset date-time names an instant, so local dates and times are rejected.
    func decodeDate() throws -> Date {
        guard let dateTime = value as? TOMLOffsetDateTime else {
            throw typeMismatch(Date.self)
        }
        guard let date = dateTime.date else {
            throw dataCorrupted("the date-time cannot be represented as a Date")
        }
        return date
    }

    func decodeURL() throws -> URL {
        let string = try cast(String.self)
        guard let url = URL(string: string) else {
            throw dataCorrupted("\"\(string)\" is not a valid URL")
        }
        return url
    }

    func decodeData() throws -> Data {
        guard let data = Data(base64Encoded: try cast(String.self)) else {
            throw dataCorrupted("the string is not valid Base64")
        }
        return data
    }

    func decodeDecimal() throws -> Decimal {
        if let integer = value as? Int64 {
            return Decimal(integer)
        }
        guard let double = value as? Double else {
            throw typeMismatch(Decimal.self)
        }
        // The shortest text of the Double, so that 3.133 stays 3.133.
        guard double.isFinite, let decimal = Decimal(string: double.description) else {
            throw dataCorrupted("\(double) does not fit in Decimal")
        }
        return decimal
    }
}
