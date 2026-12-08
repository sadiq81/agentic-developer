import XCTest
@testable import Configuration

private func make(_ values: [String: String]) -> AppConfiguration {
    AppConfiguration(source: DictionaryConfigurationSource(values))
}

final class AppConfigurationTests: XCTestCase {

    func testStringIsTrimmed() {
        let config = make(["KEY": "  value \n"])
        XCTAssertEqual(config.string("KEY"), "value")
    }

    /// xcconfig escapes `/` as `\/`.
    func testBackslashesAreRemoved() {
        let config = make(["URL": #"https:\/\/example.com\/api"#])
        XCTAssertEqual(config.string("URL"), "https://example.com/api")
        XCTAssertEqual(config.url("URL"), URL(string: "https://example.com/api"))
    }

    func testMissingKeyIsNil() {
        let config = make([:])
        XCTAssertNil(config.string("ABSENT"))
        XCTAssertNil(config.url("ABSENT"))
        XCTAssertNil(config.bool("ABSENT"))
        XCTAssertNil(config.integer("ABSENT"))
    }

    func testBoolAcceptsCommonSpellings() {
        let config = make(["A": "1", "B": "TRUE", "C": "yes",
                           "D": "0", "E": "False", "F": "no",
                           "G": "maybe"])
        XCTAssertEqual(config.bool("A"), true)
        XCTAssertEqual(config.bool("B"), true)
        XCTAssertEqual(config.bool("C"), true)
        XCTAssertEqual(config.bool("D"), false)
        XCTAssertEqual(config.bool("E"), false)
        XCTAssertEqual(config.bool("F"), false)
        XCTAssertNil(config.bool("G"))
    }

    func testInteger() {
        let config = make(["PORT": "8080", "BAD": "80x"])
        XCTAssertEqual(config.integer("PORT"), 8080)
        XCTAssertNil(config.integer("BAD"))
    }

    func testValidateListsEveryMissingKey() {
        let config = make(["PRESENT": "x", "EMPTY": "   "])

        XCTAssertNoThrow(try config.validate(requiring: ["PRESENT"]))

        do {
            try config.validate(requiring: ["PRESENT", "EMPTY", "ABSENT"])
            XCTFail("expected failure")
        } catch let error as MissingConfigurationKeys {
            XCTAssertEqual(Set(error.keys), ["EMPTY", "ABSENT"])
        } catch {
            XCTFail("unexpected error \(error)")
        }
    }

    func testConfigurationParsesKnownValues() throws {
        for expected in AppConfiguration.Configuration.allCases {
            let config = make(["ENVIRONMENT_CONFIGURATION": expected.rawValue])
            XCTAssertEqual(try config.configuration(), expected)
        }
    }

    func testConfigurationThrowsOnUnknownValue() {
        XCTAssertThrowsError(try make(["ENVIRONMENT_CONFIGURATION": "qa"]).configuration())
        XCTAssertThrowsError(try make([:]).configuration())
    }
}
