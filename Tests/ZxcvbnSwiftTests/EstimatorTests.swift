import XCTest
@testable import ZxcvbnSwift

final class EstimatorTests: XCTestCase {

    func testBruteForceGuessesGrowWithTokenLength() {
        var short = Match(pattern: .bruteForce, i: 0, j: 2, token: "abc")
        var long  = Match(pattern: .bruteForce, i: 0, j: 5, token: "abcdef")
        Estimator.estimate(&short)
        Estimator.estimate(&long)
        XCTAssertGreaterThan(long.guesses, short.guesses)
    }

    func testDictionaryGuessesEqualRankForCleanWord() {
        let info = DictionaryMatchInfo(dictionaryName: "test", rank: 42,
                                       matchedWord: "hello", reversed: false, l33t: false)
        var m = Match(pattern: .dictionary(info), i: 0, j: 4, token: "hello")
        Estimator.estimate(&m)
        XCTAssertEqual(m.guesses, 42)
    }

    func testReversedWordDoublesGuesses() {
        let normalInfo   = DictionaryMatchInfo(dictionaryName: "test", rank: 10,
                                               matchedWord: "hello", reversed: false, l33t: false)
        let reversedInfo = DictionaryMatchInfo(dictionaryName: "test", rank: 10,
                                               matchedWord: "hello", reversed: true,  l33t: false)
        var mNormal   = Match(pattern: .dictionary(normalInfo),   i: 0, j: 4, token: "hello")
        var mReversed = Match(pattern: .dictionary(reversedInfo), i: 0, j: 4, token: "olleh")
        Estimator.estimate(&mNormal)
        Estimator.estimate(&mReversed)
        XCTAssertEqual(mReversed.guesses, mNormal.guesses * 2)
    }

    func testGuessesLog2IsConsistentWithGuesses() {
        let info = DictionaryMatchInfo(dictionaryName: "test", rank: 100,
                                       matchedWord: "word", reversed: false, l33t: false)
        var m = Match(pattern: .dictionary(info), i: 0, j: 3, token: "word")
        Estimator.estimate(&m)
        XCTAssertEqual(m.guessesLog2, log2(m.guesses), accuracy: 0.001)
    }

    func testEstimateIsIdempotent() {
        let info = DictionaryMatchInfo(dictionaryName: "test", rank: 5,
                                       matchedWord: "hi", reversed: false, l33t: false)
        var m = Match(pattern: .dictionary(info), i: 0, j: 1, token: "hi")
        Estimator.estimate(&m)
        let g1 = m.guesses
        Estimator.estimate(&m)
        XCTAssertEqual(m.guesses, g1, "Calling estimate twice must not change the result")
    }

    func testRepeatGuessesMultipliesBaseByRepeatCount() {
        let info = RepeatMatchInfo(baseToken: "ab", baseGuesses: 100, repeatCount: 3)
        var m = Match(pattern: .repeat(info), i: 0, j: 5, token: "ababab")
        Estimator.estimate(&m)
        XCTAssertEqual(m.guesses, 300)
    }

    func testNChooseKBaseValues() {
        XCTAssertEqual(Estimator.nCk(n: 5, k: 0), 1)
        XCTAssertEqual(Estimator.nCk(n: 5, k: 1), 5)
        XCTAssertEqual(Estimator.nCk(n: 5, k: 2), 10)
        XCTAssertEqual(Estimator.nCk(n: 5, k: 5), 1)
        XCTAssertEqual(Estimator.nCk(n: 5, k: 6), 0)
    }
}
