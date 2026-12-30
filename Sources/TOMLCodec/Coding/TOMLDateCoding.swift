//
//  TOMLDateCoding.swift
//  TOMLCodec
//
//  Created by Biao Luo on 20/12/2026.
//

// Each TOML date and time type is coded as one TOML string, such as "2026-12-20".

/// A date or time type that is written as TOML text.
private protocol TOMLDateText {
    init?(_ string: String)

    var dateTimeValue: TOMLDateTimeFormatter.Value { get }
}

/// Codes a date or time value as a single string.
private enum TOMLDateCoding {
    static func decode<T: TOMLDateText>(from decoder: any Decoder) throws -> T {
        // A TOML document holds dates as dates, not as strings.
        if let decoder = decoder as? TOMLDecoding {
            return try decoder.cast(T.self)
        }
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        guard let value = T(string) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "\"\(string)\" is not a valid \(T.self)"
            )
        }
        return value
    }

    static func encode(_ value: some TOMLDateText, to encoder: any Encoder) throws {
        let string: String
        do {
            string = try text(of: value.dateTimeValue)
        } catch {
            throw EncodingError.invalidValue(
                value,
                .init(codingPath: encoder.codingPath, debugDescription: "\(error)")
            )
        }
        var container = encoder.singleValueContainer()
        try container.encode(string)
    }

    private static func text(of value: TOMLDateTimeFormatter.Value) throws -> String {
        switch value {
        case .localDate(let value):
            try TOMLDateTimeFormatter.format(value)
        case .localTime(let value):
            try TOMLDateTimeFormatter.format(value)
        case .localDateTime(let value):
            try TOMLDateTimeFormatter.format(value)
        case .offsetDateTime(let value):
            try TOMLDateTimeFormatter.format(value)
        }
    }
}

extension TOMLLocalDate: Codable, TOMLDateText {
    fileprivate var dateTimeValue: TOMLDateTimeFormatter.Value { .localDate(self) }

    /// Creates a local date from TOML text, or `nil` if the text is not a valid local date.
    public init?(_ string: String) {
        guard case .localDate(let value) = try? TOMLDateTimeFormatter.parse(string) else {
            return nil
        }
        self = value
    }

    public init(from decoder: any Decoder) throws {
        self = try TOMLDateCoding.decode(from: decoder)
    }

    public func encode(to encoder: any Encoder) throws {
        try TOMLDateCoding.encode(self, to: encoder)
    }
}

extension TOMLLocalTime: Codable, TOMLDateText {
    fileprivate var dateTimeValue: TOMLDateTimeFormatter.Value { .localTime(self) }

    /// Creates a local time from TOML text, or `nil` if the text is not a valid local time.
    public init?(_ string: String) {
        guard case .localTime(let value) = try? TOMLDateTimeFormatter.parse(string) else {
            return nil
        }
        self = value
    }

    public init(from decoder: any Decoder) throws {
        self = try TOMLDateCoding.decode(from: decoder)
    }

    public func encode(to encoder: any Encoder) throws {
        try TOMLDateCoding.encode(self, to: encoder)
    }
}

extension TOMLLocalDateTime: Codable, TOMLDateText {
    fileprivate var dateTimeValue: TOMLDateTimeFormatter.Value { .localDateTime(self) }

    /// Creates a local date-time from TOML text, or `nil` if the text is not a valid
    /// local date-time.
    public init?(_ string: String) {
        guard case .localDateTime(let value) = try? TOMLDateTimeFormatter.parse(string) else {
            return nil
        }
        self = value
    }

    public init(from decoder: any Decoder) throws {
        self = try TOMLDateCoding.decode(from: decoder)
    }

    public func encode(to encoder: any Encoder) throws {
        try TOMLDateCoding.encode(self, to: encoder)
    }
}

extension TOMLOffsetDateTime: Codable, TOMLDateText {
    fileprivate var dateTimeValue: TOMLDateTimeFormatter.Value { .offsetDateTime(self) }

    /// Creates an offset date-time from TOML text, or `nil` if the text is not a valid
    /// offset date-time.
    public init?(_ string: String) {
        guard case .offsetDateTime(let value) = try? TOMLDateTimeFormatter.parse(string) else {
            return nil
        }
        self = value
    }

    public init(from decoder: any Decoder) throws {
        self = try TOMLDateCoding.decode(from: decoder)
    }

    public func encode(to encoder: any Encoder) throws {
        try TOMLDateCoding.encode(self, to: encoder)
    }
}
