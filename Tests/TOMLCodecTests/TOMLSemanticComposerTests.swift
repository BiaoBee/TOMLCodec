//
//  TOMLSemanticComposerTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 04/06/2026.
//

import Testing

@testable import TOMLCodec

@Suite("TOML semantic composer tests")
struct TOMLSemanticComposerTests {
    @Test("Compose root tables and arrays of tables")
    func composeRootTablesAndArraysOfTables() throws {
        let document = try compose(
            """
            title = "example"

            [[fruits]]
            name = "apple"

            [[fruits.varieties]]
            name = "red"

            [[fruits]]
            name = "banana"

            [servers."api.internal"]
            port = 443
            """
        )

        #expect(document["title"] as? String == "example")

        let servers = try #require(table(document["servers"]))
        let api = try #require(table(servers["api.internal"]))
        #expect(api["port"] as? Int64 == 443)

        let fruits = try #require(arrayOfTables(document["fruits"]))
        #expect(fruits.count == 2)
        #expect(fruits[0]["name"] as? String == "apple")
        let varieties = try #require(arrayOfTables(fruits[0]["varieties"]))
        #expect(varieties.count == 1)
        #expect(varieties[0]["name"] as? String == "red")
        #expect(fruits[1]["name"] as? String == "banana")
    }

    @Test("Compose explicit declarations of implicit parent tables")
    func composeExplicitDeclarationsOfImplicitParentTables() throws {
        let document = try compose(
            """
            [a.b.c]
            answer = 42

            [a]
            better = 43
            """
        )

        let a = try #require(table(document["a"]))
        #expect(a["better"] as? Int64 == 43)
        let b = try #require(table(a["b"]))
        let c = try #require(table(b["c"]))
        #expect(c["answer"] as? Int64 == 42)
    }

    @Test("Compose dotted keys under dotted parents")
    func composeDottedKeysUnderDottedParents() throws {
        let document = try compose(
            """
            owner.name = "Tom"
            owner.email = "tom@example.com"
            """
        )

        let owner = try #require(table(document["owner"]))
        #expect(owner["name"] as? String == "Tom")
        #expect(owner["email"] as? String == "tom@example.com")
    }

    @Test("Compose inline dotted keys in one inline table")
    func composeInlineDottedKeysInOneInlineTable() throws {
        let document = try compose(
            """
            profile = { owner.name = "Tom", owner.email = "tom@example.com" }
            """
        )

        let profile = try #require(table(document["profile"]))
        let owner = try #require(table(profile["owner"]))
        #expect(owner["name"] as? String == "Tom")
        #expect(owner["email"] as? String == "tom@example.com")
    }

    @Test("Append nested arrays of tables to latest parent")
    func appendNestedArraysOfTablesToLatestParent() throws {
        let document = try compose(
            """
            [[fruits]]
            name = "apple"

            [[fruits.varieties]]
            name = "gala"

            [[fruits]]
            name = "banana"

            [[fruits.varieties]]
            name = "cavendish"
            """
        )

        let fruits = try #require(arrayOfTables(document["fruits"]))
        #expect(fruits.count == 2)

        let appleVarieties = try #require(arrayOfTables(fruits[0]["varieties"]))
        #expect(appleVarieties.count == 1)
        #expect(appleVarieties[0]["name"] as? String == "gala")

        let bananaVarieties = try #require(arrayOfTables(fruits[1]["varieties"]))
        #expect(bananaVarieties.count == 1)
        #expect(bananaVarieties[0]["name"] as? String == "cavendish")
    }

    @Test(
        "Reject semantic conflicts",
        arguments: [
            (
                """
                name = "first"
                name = "second"
                """,
                "duplicate key"
            ),
            (
                """
                owner.name = "Tom"
                owner.name = "Thomas"
                """,
                "duplicate key"
            ),
            (
                """
                a = 1
                a.b = 2
                """,
                "key path conflicts with existing value"
            ),
            (
                """
                a = 1

                [a]
                b = 2
                """,
                "table conflicts with existing value"
            ),
            (
                """
                [server]
                port = 8080

                [server]
                port = 9090
                """,
                "table is already defined"
            ),
            (
                """
                a.b.c = 1

                [a.b]
                d = 2
                """,
                "table is already defined"
            ),
            (
                """
                a = { b = 1, b = 2 }
                """,
                "duplicate key"
            ),
            (
                """
                a = { b.c = 1, b.c = 2 }
                """,
                "duplicate key"
            ),
            (
                """
                a = { b = 1, b.c = 2 }
                """,
                "key path conflicts with existing value"
            ),
            (
                """
                a = { b = 1 }
                a.c = 2
                """,
                "inline table cannot be extended"
            ),
            (
                """
                a = { b.c = 1 }
                a.b.d = 2
                """,
                "inline table cannot be extended"
            ),
            (
                """
                [a.b]
                c = 1

                [a]
                b.d = 2
                """,
                "dotted key cannot extend an explicitly defined table"
            ),
            (
                """
                [a]
                b = 1

                [[a]]
                c = 2
                """,
                "array of tables conflicts with existing value"
            ),
            (
                """
                [[a]]
                b = 1

                [a]
                c = 2
                """,
                "table conflicts with existing value"
            ),
            (
                """
                [[albums.songs]]
                name = "Glory Days"

                [[albums]]
                name = "Born in the USA"
                """,
                "array of tables conflicts with existing value"
            ),
        ])
    func rejectSemanticConflicts(source: String, reason: String) throws {
        #expect {
            try compose(source)
        } throws: { error in
            (error as? TOMLError)?.reason == reason
        }
    }

    private func compose(_ source: String) throws -> [String: any TOMLValue] {
        var parser = TOMLDocumentParser(source)
        return try TOMLSemanticComposer.compose(parser.parseDocument())
    }

    private func table(_ value: (any TOMLValue)?) -> [String: any TOMLValue]? {
        value as? TOMLTable
    }

    private func arrayOfTables(_ value: (any TOMLValue)?) -> [[String: any TOMLValue]]? {
        value as? TOMLArrayOfTables
    }
}
