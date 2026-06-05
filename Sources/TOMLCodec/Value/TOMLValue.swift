//
//  TOMLValue.swift
//  TOMLCodec
//
//  Created by Biao Luo on 04/06/2026.
//

/// A semantic TOML value.
public protocol TOMLValue {}

/// A semantic TOML array.
public typealias TOMLArray = [any TOMLValue]

/// A semantic TOML table.
public typealias TOMLTable = [String: any TOMLValue]

/// A semantic TOML array of tables.
public typealias TOMLArrayOfTables = [TOMLTable]

extension String: TOMLValue {}
extension Int64: TOMLValue {}
extension Double: TOMLValue {}
extension Bool: TOMLValue {}
extension Array: TOMLValue {}
extension Dictionary: TOMLValue where Key == String, Value == any TOMLValue {}
extension TOMLLocalDate: TOMLValue {}
extension TOMLLocalTime: TOMLValue {}
extension TOMLLocalDateTime: TOMLValue {}
extension TOMLOffsetDateTime: TOMLValue {}
