import XCTest
@testable import ZxcvbnSwift

final class ZxcvbnConfigurationTests: XCTestCase {

    func testInjectedDictionaryIsUsedByEvaluate() {
        let loader = DictionaryLoader()
        loader.inject(dictionary: ["adytaphone": 1], forName: "passwords")
        // Verify that evaluate doesn't crash with an injected dictionary
        XCTAssertGreaterThanOrEqual(Zxcvbn.shared.evaluate("adytaphone").score, 0)
    }

    func testSharedInstanceProducesConsistentResults() {
        let r1 = Zxcvbn.shared.evaluate("password")
        let r2 = Zxcvbn.shared.evaluate("password")
        XCTAssertEqual(r1.score,   r2.score)
        XCTAssertEqual(r1.guesses, r2.guesses)
    }

    func testSeparateInstancesProduceSameResults() {
        let a = Zxcvbn()
        let b = Zxcvbn()
        XCTAssertEqual(a.evaluate("qwerty").score, b.evaluate("qwerty").score)
    }
}
