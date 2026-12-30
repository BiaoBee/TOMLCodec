//
//  ReadmeExamplesTests.swift
//  TOMLCodecTests
//
//  Created by Biao Luo on 06/06/2026.
//

import Foundation
import TOMLCodec
import Testing

@Suite("README examples")
struct ReadmeExamplesTests {
    private struct Config: Decodable {
        struct Server: Decodable {
            let host: String
            let port: Int
            let timeout: Double?
        }

        let title: String
        let created: Date
        let server: Server
    }

    @Test("Decoding - nested struct with a Date")
    func decodingNestedStruct() throws {
        let source = """
            title = "Example"
            created = 2026-06-06T07:32:00Z

            [server]
            host = "127.0.0.1"
            port = 8080
            """

        let config = try TOMLDecoder().decode(Config.self, from: source)

        #expect(config.title == "Example")
        #expect(config.created == TOMLOffsetDateTime("2026-06-06T07:32:00Z")?.date)
        #expect(config.server.host == "127.0.0.1")
        #expect(config.server.port == 8080)
        #expect(config.server.timeout == nil)
    }

    @Test("Decoding - key path of a type mismatch")
    func decodingTypeMismatch() {
        #expect {
            try TOMLDecoder().decode(Config.Server.self, from: "host = 'a'\nport = '80'")
        } throws: { error in
            guard case DecodingError.typeMismatch(_, let context) = error else {
                return false
            }
            return context.codingPath.map(\.stringValue) == ["port"]
        }
    }

    @Test("Working with Tables - nested dotted keys")
    func workingWithTablesNestedDottedKeys() throws {
        let tomlString = """
            server.host = "127.0.0.1"

            [server.tls]
            enabled = true
            """

        let table = try TOML.table(from: tomlString)

        let server = try #require(table["server"] as? TOMLTable)
        let host = try #require(server["host"] as? String)
        let tls = try #require(server["tls"] as? TOMLTable)
        let tlsEnabled = try #require(tls["enabled"] as? Bool)

        #expect(host == "127.0.0.1")
        #expect(tlsEnabled == true)
    }

    @Test("Working with Tables - array of tables with nested array")
    func workingWithTablesArrayOfTablesNested() throws {
        let tomlString = """
            [[fruit]]
            name = "apple"

            [[fruit.variety]]
            name = "gala"

            [[fruit]]
            name = "banana"
            """

        let table = try TOML.table(from: tomlString)

        let fruit = try #require(table["fruit"] as? TOMLArrayOfTables)
        let firstFruitName = try #require(fruit.first?["name"] as? String)
        let varieties = try #require(fruit.first?["variety"] as? TOMLArrayOfTables)

        #expect(fruit.count == 2)
        #expect(firstFruitName == "apple")
        #expect(varieties.count == 1)
        #expect(varieties.first?["name"] as? String == "gala")
    }

    @Test("Working with Tables - inline table sealing")
    func workingWithTablesInlineTableSealing() throws {
        let tomlString = """
            profile = { name = "Tom" }
            profile.email = "tom@example.com"
            """

        #expect(throws: TOMLError.self) {
            _ = try TOML.table(from: tomlString)
        }
    }

    @Test("Date and Time Values - all types with Foundation interop")
    func dateAndTimeValuesWithFoundation() throws {
        let tomlString = """
            created = 2026-06-06
            starts = 07:32:00
            modified = 1979-05-27T07:32:00
            published = 1979-05-27T07:32:00Z
            """

        let table = try TOML.table(from: tomlString)

        // Local date
        let created = try #require(table["created"] as? TOMLLocalDate)
        #expect(created.year == 2026)
        #expect(created.month == 6)
        #expect(created.day == 6)

        // Local time
        let starts = try #require(table["starts"] as? TOMLLocalTime)
        #expect(starts.hour == 7)
        #expect(starts.minute == 32)
        #expect(starts.second == 0)

        // Local date-time
        let modified = try #require(table["modified"] as? TOMLLocalDateTime)
        #expect(modified.date.year == 1979)
        #expect(modified.time.hour == 7)

        // Offset date-time
        let published = try #require(table["published"] as? TOMLOffsetDateTime)
        #expect(published.localDate.year == 1979)
        #expect(published.localTime.hour == 7)
        #expect(published.offsetMinutes == 0)

        // Test Foundation interop
        let calendar = Calendar(identifier: .gregorian)

        let modifiedInstant = modified.date(calendar: calendar)
        #expect(modifiedInstant != nil)

        let modifiedWithOffset = modified.date(offsetMinutes: 0)
        #expect(modifiedWithOffset != nil)

        let publishedInstant = published.date
        #expect(publishedInstant != nil)
    }
}
