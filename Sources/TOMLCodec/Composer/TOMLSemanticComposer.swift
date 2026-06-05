//
//  TOMLSemanticComposer.swift
//  TOMLCodec
//
//  Created by Biao Luo on 04/06/2026.
//

/// Composes a parsed source document into a semantic TOML tree.
struct TOMLSemanticComposer {
    static func compose(_ document: TOMLDocument) throws -> [String: any TOMLValue] {
        let composer = TOMLSemanticComposer()
        return try composer.compose(document)
    }

    private func compose(_ document: TOMLDocument) throws -> [String: any TOMLValue] {
        let root = TOMLSemanticTable(state: .implicit)
        for keyValue in document.rootKeyValues {
            try root.setValue(
                try node(for: keyValue.value, position: keyValue.position),
                atKeyPath: keyValue.keyPath.components,
                position: keyValue.position
            )
        }
        for section in document.sections {
            let table: TOMLSemanticTable
            switch section.kind {
            case .table:
                table = try root.defineTable(
                    atHeader: section.keyPath.components,
                    position: section.position
                )
            case .arrayOfTables:
                table = try root.appendTable(
                    atHeader: section.keyPath.components,
                    position: section.position
                )
            }
            for keyValue in section.keyValues {
                try table.setValue(
                    try node(for: keyValue.value, position: keyValue.position),
                    atKeyPath: keyValue.keyPath.components,
                    position: keyValue.position
                )
            }
        }
        return try root.materializedTable()
    }

}
