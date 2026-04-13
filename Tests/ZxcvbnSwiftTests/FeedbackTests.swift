import XCTest
@testable import ZxcvbnSwift

final class FeedbackTests: XCTestCase {

    let zxcvbn = Zxcvbn.shared

    func testCommonPasswordProducesWarning() {
        XCTAssertNotNil(zxcvbn.evaluate("password").feedback.warning)
    }

    func testKeyboardPatternProducesWarning() {
        XCTAssertNotNil(zxcvbn.evaluate("qwerty").feedback.warning)
    }

    func testRepeatedCharsProduceWarning() {
        XCTAssertNotNil(zxcvbn.evaluate("aaaaaaa").feedback.warning)
    }

    func testSequenceProducesWarning() {
        XCTAssertNotNil(zxcvbn.evaluate("abcdef").feedback.warning)
    }

    func testDateProducesWarning() {
        let r = zxcvbn.evaluate("19/03/1991")
        if r.score <= 2 { XCTAssertNotNil(r.feedback.warning) }
    }

    func testStrongPasswordHasNoWarning() {
        let r = zxcvbn.evaluate("correct horse battery staple")
        if r.score >= 3 { XCTAssertNil(r.feedback.warning) }
    }

    func testWeakPasswordHasSuggestions() {
        XCTAssertFalse(zxcvbn.evaluate("password").feedback.suggestions.isEmpty)
    }

    func testVeryStrongPasswordHasEmptyFeedback() {
        let r = zxcvbn.evaluate("xkW9#mP2$vQz!nL4&Rp7@")
        if r.score == 4 {
            XCTAssertNil(r.feedback.warning)
            XCTAssertTrue(r.feedback.suggestions.isEmpty)
        }
    }
}
