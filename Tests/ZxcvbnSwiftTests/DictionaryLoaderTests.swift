import XCTest
@testable import ZxcvbnSwift

final class DictionaryLoaderTests: XCTestCase {

    func testDefaultDictionariesAreNotEmpty() {
        let loader = DictionaryLoader()
        for name in DictionaryLoader.defaultDictionaryNames {
            XCTAssertFalse(loader.dictionary(named: name).isEmpty,
                           "Dictionary '\(name)' should not be empty")
        }
    }

    func testPasswordsDictionaryContainsKnownEntry() {
        let dict = DictionaryLoader().dictionary(named: DictionaryLoader.passwordsKey)
        XCTAssertNotNil(dict["password"], "'password' must be in the passwords dictionary")
    }

    func testNamesDictionaryContainsKnownEntry() {
        let dict = DictionaryLoader().dictionary(named: DictionaryLoader.namesKey)
        XCTAssertNotNil(dict["james"] ?? dict["mary"],
                        "A common name should be present in the names dictionary")
    }

    func testRepeatedLookupReturnsCachedResult() {
        let loader = DictionaryLoader()
        let first  = loader.dictionary(named: "passwords")
        let second = loader.dictionary(named: "passwords")
        XCTAssertEqual(first.count, second.count, "Cached result should be identical")
    }

    func testInjectMakesDictionaryAvailable() {
        let loader = DictionaryLoader()
        loader.inject(dictionary: ["secretword": 1, "anotherword": 2], forName: "custom")
        let loaded = loader.dictionary(named: "custom")
        XCTAssertEqual(loaded["secretword"],  1)
        XCTAssertEqual(loaded["anotherword"], 2)
    }

    func testMissingDictionaryReturnsEmptyMap() {
        XCTAssertTrue(DictionaryLoader().dictionary(named: "nonexistent_xyz").isEmpty)
    }

    func testPreloadWithUnknownNameDoesNotCrash() {
        DictionaryLoader().preload(extraNames: ["nonexistent"])
    }

    func testRanksAreOneBased() {
        let dict = DictionaryLoader().dictionary(named: DictionaryLoader.passwordsKey)
        XCTAssertTrue(dict.values.contains(1),  "Rank 1 must exist")
        XCTAssertFalse(dict.values.contains(0), "Rank 0 must not exist")
    }
}
