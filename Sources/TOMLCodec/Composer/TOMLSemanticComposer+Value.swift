//
//  TOMLSemanticComposer+Value.swift
//  TOMLCodec
//
//  Created by Biao Luo on 04/06/2026.
//

extension TOMLSemanticComposer {
    func node(
        for value: TOMLDocument.Value,
        position: TOMLSourcePosition
    ) throws -> TOMLSemanticNode {
        switch value {
        case .inlineTable(let keyValues):
            let table = TOMLSemanticTable(state: .inline)
            for keyValue in keyValues {
                try table.setInlineTableValue(
                    try self.node(for: keyValue.value, position: keyValue.position),
                    atKeyPath: keyValue.keyPath.components,
                    position: keyValue.position
                )
            }
            return .table(table)
        default:
            return .value(try semanticValue(for: value, position: position))
        }
    }

    private func semanticValue(
        for value: TOMLDocument.Value,
        position: TOMLSourcePosition
    ) throws -> any TOMLValue {
        switch value {
        case .string(let value):
            return value
        case .integer(let value):
            return value
        case .float(let value):
            return value
        case .boolean(let value):
            return value
        case .localDate(let value):
            return value
        case .localTime(let value):
            return value
        case .localDateTime(let value):
            return value
        case .offsetDateTime(let value):
            return value
        case .array(let values):
            return try values.map { try semanticValue(for: $0, position: position) } as TOMLArray
        case .inlineTable:
            return try node(for: value, position: position).materializedValue()
        }
    }
}
