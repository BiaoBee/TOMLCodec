//
//  PublicAPITests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 06/06/2026.
//

import TOMLCodec
import Testing

@Suite("Public TOML API tests")
struct PublicAPITests {
    @Test("Parse public value types")
    func parsePublicValueTypes() throws {
        let table = try TOML.table(
            from: """
                title = "Example"
                count = 2
                ratio = 3.5
                active = true
                created = 2026-06-06
                starts = 07:32:00
                local = 1979-05-27T07:32:00
                instant = 1979-05-27T07:32:00Z
                tags = ["swift", "toml"]
                inline = { size = 42, color = "blue" }

                [owner]
                name = "Biao"

                [[products]]
                name = "Hammer"

                [[products]]
                name = "Nail"
                """
        )

        #expect(table["title"] as? String == "Example")
        #expect(table["count"] as? Int64 == 2)
        #expect(table["ratio"] as? Double == 3.5)
        #expect(table["active"] as? Bool == true)

        let created = try #require(table["created"] as? TOMLLocalDate)
        #expect(created.year == 2026)
        #expect(created.month == 6)
        #expect(created.day == 6)

        let starts = try #require(table["starts"] as? TOMLLocalTime)
        #expect(starts.hour == 7)
        #expect(starts.minute == 32)
        #expect(starts.second == 0)

        let local = try #require(table["local"] as? TOMLLocalDateTime)
        #expect(local.date.year == 1979)
        #expect(local.time.hour == 7)

        let instant = try #require(table["instant"] as? TOMLOffsetDateTime)
        #expect(instant.localDate.year == 1979)
        #expect(instant.localTime.hour == 7)
        #expect(instant.offsetMinutes == 0)

        let tags = try #require(table["tags"] as? TOMLArray)
        #expect(tags.count == 2)
        #expect(tags.first as? String == "swift")

        let inline = try #require(table["inline"] as? TOMLTable)
        #expect(inline["size"] as? Int64 == 42)
        #expect(inline["color"] as? String == "blue")

        let owner = try #require(table["owner"] as? TOMLTable)
        #expect(owner["name"] as? String == "Biao")

        let products = try #require(table["products"] as? TOMLArrayOfTables)
        #expect(products.count == 2)
        #expect(products[0]["name"] as? String == "Hammer")
        #expect(products[1]["name"] as? String == "Nail")
    }

    @Test("Throw TOMLError for invalid input")
    func throwTOMLErrorForInvalidInput() {
        do {
            _ = try TOML.table(from: "name =")
            Issue.record("expected parse error")
        } catch let error as TOMLError {
            #expect(error.reason == "expected value")
            #expect(error.line == 1)
            #expect(error.column == 7)
            #expect(error.description == "TOML Error: line 1, column 7: expected value")
        } catch {
            Issue.record("expected TOMLError, got \(error)")
        }

        #expect(throws: TOMLError.self) {
            _ = try TOML.table(
                from: """
                    name = "first"
                    name = "second"
                    """
            )
        }
    }
}
