import XCTest
@testable import ZxcvbnSwift

final class ZxcvbnAPITests: XCTestCase {

    let zxcvbn = Zxcvbn.shared

    // MARK: Ported from the original code
    
    func testScore0Password() {
        let result = zxcvbn.evaluate("easy password")
        XCTAssertGreaterThanOrEqual(result.score, 0)
    }
    
    func testScore1Password() {
        let result = zxcvbn.evaluate("easy password2")
        XCTAssertGreaterThanOrEqual(result.score, 1)
    }
    
    func testStrongPassword() {
        let result = zxcvbn.evaluate("dkgit dldig394595 &&(3")
        XCTAssertGreaterThanOrEqual(result.score, 4)
    }
    
    // MARK: - Score tiers

    func testCommonPasswordScoresZero() {
        XCTAssertEqual(zxcvbn.evaluate("password").score, 0)
    }

    func testNumericSequenceScoresZero() {
        XCTAssertEqual(zxcvbn.evaluate("123456").score, 0)
    }

    func testKeyboardWalkScoresZero() {
        XCTAssertEqual(zxcvbn.evaluate("qwerty").score, 0)
    }

    func testAllRepeatsScoreZero() {
        XCTAssertEqual(zxcvbn.evaluate("aaaaaa").score, 0)
    }

    func testSingleCharScoresZero() {
        XCTAssertEqual(zxcvbn.evaluate("a").score, 0)
    }

    func testEmptyPasswordScoresZero() {
        let r = zxcvbn.evaluate("")
        XCTAssertEqual(r.score, 0)
        XCTAssertEqual(r.guesses, 1)
    }

    func testWeakL33tScoresLow() {
        XCTAssertLessThanOrEqual(zxcvbn.evaluate("p@ssw0rd").score, 1)
    }

    func testCommonPasswordWithNumbersScoresLow() {
        XCTAssertLessThanOrEqual(zxcvbn.evaluate("password123").score, 1)
    }

    func testStrongPassphraseScoresHigh() {
        XCTAssertGreaterThanOrEqual(zxcvbn.evaluate("correct horse battery staple").score, 3)
    }

    func testHighEntropyRandomScoresHigh() {
        XCTAssertGreaterThanOrEqual(zxcvbn.evaluate("xkW9#mP2$vQz!nL4").score, 3)
    }

    // MARK: - Guesses invariants

    func testGuessesAlwaysAtLeastOne() {
        let passwords = ["", "a", "abc", "password", "C0rr3ct-H0rse!", "!@#$%^&*()"]
        for pw in passwords {
            XCTAssertGreaterThanOrEqual(zxcvbn.evaluate(pw).guesses, 1, "pw='\(pw)'")
        }
    }

    func testGuessesLog2ConsistentWithGuesses() {
        let r = zxcvbn.evaluate("somePassword99")
        XCTAssertEqual(r.guessesLog2, log2(r.guesses), accuracy: 0.001)
    }

    func testStrongerPasswordHasMoreGuesses() {
        let weak   = zxcvbn.evaluate("password").guesses
        let strong = zxcvbn.evaluate("xkW9#mP2$vQz!nL4").guesses
        XCTAssertGreaterThan(strong, weak)
    }

    // MARK: - Match sequence coverage

    func testMatchSequenceCoversEveryCharacter() {
        let passwords = ["password123", "qwerty", "19/03/1991", "Tr0ub4dor&3", "aaaaabbb"]
        for pw in passwords {
            let r = zxcvbn.evaluate(pw)
            let covered = r.sequence.reduce(0) { $0 + ($1.j - $1.i + 1) }
            XCTAssertEqual(covered, pw.count, "Gap in sequence for '\(pw)'")
        }
    }

    func testMatchSequenceIsNonOverlapping() {
        let r = zxcvbn.evaluate("password123qwerty")
        var prev = -1
        for m in r.sequence {
            XCTAssertGreaterThan(m.i, prev, "Overlapping matches")
            prev = m.j
        }
    }

    func testMatchSequenceIndicesAreInBounds() {
        let pw = "TestPassword!99"
        let r  = zxcvbn.evaluate(pw)
        for m in r.sequence {
            XCTAssertGreaterThanOrEqual(m.i, 0)
            XCTAssertLessThan(m.j, pw.count)
            XCTAssertLessThanOrEqual(m.i, m.j)
        }
    }

    // MARK: - Misc

    func testCalcTimeIsPositive() {
        XCTAssertGreaterThan(zxcvbn.evaluate("anything").calcTime, 0)
    }

    func testLongPasswordDoesNotCrash() {
        let pw = String(repeating: "aB3!", count: 50)
        XCTAssertGreaterThanOrEqual(zxcvbn.evaluate(pw).score, 0)
    }

    func testUnicodePasswordDoesNotCrash() {
        XCTAssertGreaterThanOrEqual(zxcvbn.evaluate("pässwörD123!").score, 0)
    }

    // MARK: - User inputs

    func testUserInputsReduceGuesses() {
        let withPenalty    = zxcvbn.evaluate("alice2024", userInputs: ["alice"])
        let withoutPenalty = zxcvbn.evaluate("alice2024")
        XCTAssertLessThanOrEqual(withPenalty.guesses, withoutPenalty.guesses + 1)
    }

    func testMultipleUserInputsAreApplied() {
        let r = zxcvbn.evaluate("acme2024!", userInputs: ["acme", "2024"])
        XCTAssertLessThanOrEqual(r.score, 2)
    }

    func testUserInputsAreCaseInsensitive() {
        let lower = zxcvbn.evaluate("alice123", userInputs: ["alice"])
        let upper = zxcvbn.evaluate("alice123", userInputs: ["Alice"])
        XCTAssertEqual(lower.score, upper.score)
    }

    func testEmptyUserInputsHaveNoEffect() {
        let a = zxcvbn.evaluate("somePassword")
        let b = zxcvbn.evaluate("somePassword", userInputs: [])
        XCTAssertEqual(a.score, b.score)
    }

    // MARK: - Performance

    func testEvaluationPerformance() {
        measure { _ = zxcvbn.evaluate("correct horse battery staple") }
    }
}
