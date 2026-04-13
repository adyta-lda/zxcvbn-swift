import XCTest
@testable import ZxcvbnSwift

final class ScorerTests: XCTestCase {

    func testScoreThresholdsMapCorrectly() {
        XCTAssertEqual(Scorer.score(guesses: 999),           0)
        XCTAssertEqual(Scorer.score(guesses: 1_000),         1)
        XCTAssertEqual(Scorer.score(guesses: 999_999),       1)
        XCTAssertEqual(Scorer.score(guesses: 1_000_000),     2)
        XCTAssertEqual(Scorer.score(guesses: 99_999_999),    2)
        XCTAssertEqual(Scorer.score(guesses: 100_000_000),   3)
        XCTAssertEqual(Scorer.score(guesses: 9_999_999_999), 3)
        XCTAssertEqual(Scorer.score(guesses: 1e13),          4)
    }

    func testEmptyPasswordReturnsOneGuess() {
        let (guesses, sequence) = Scorer.mostGuessableMatchSequence(password: "", matches: [])
        XCTAssertEqual(guesses, 1)
        XCTAssertTrue(sequence.isEmpty)
    }

    func testNoMatchesFallsBackToBruteforce() {
        let pw              = "abc"
        let (_, sequence)   = Scorer.mostGuessableMatchSequence(password: pw, matches: [])
        let covered         = sequence.reduce(0) { $0 + ($1.j - $1.i + 1) }
        XCTAssertEqual(covered, pw.count,
                       "Bruteforce fallback should cover the whole password")
    }

    func testScorerPrefersCheaperMatch() {
        let pw   = "password"
        let info = DictionaryMatchInfo(dictionaryName: "passwords", rank: 1,
                                       matchedWord: "password", reversed: false, l33t: false)
        var m = Match(pattern: .dictionary(info), i: 0, j: 7, token: "password")
        m.guesses = 1
        let (guesses, _) = Scorer.mostGuessableMatchSequence(password: pw, matches: [m])
        XCTAssertLessThan(guesses, 1_000,
                          "Scorer should prefer the dict match over bruteforce")
    }

    func testCrackTimesScaleWithGuesses() {
        let low  = Scorer.crackTimes(guesses: 1_000)
        let high = Scorer.crackTimes(guesses: 1_000_000_000)
        XCTAssertGreaterThan(high.offlineSlowHash, low.offlineSlowHash)
        XCTAssertGreaterThan(high.onlineThrottled, low.onlineThrottled)
    }
}
