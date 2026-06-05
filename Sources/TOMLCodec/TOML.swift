//
//  TOML.swift
//  TOMLCodec
//
//  Created by Biao Luo on 06/06/2026.
//

/// Entry points for parsing TOML documents.
public struct TOML {
    /// Parses a TOML document into a semantic table.
    public static func table(from source: String) throws -> TOMLTable {
        var parser = TOMLDocumentParser(source)
        let document = try parser.parseDocument()
        return try TOMLSemanticComposer.compose(document)
    }
}
