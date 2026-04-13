import XCTest
@testable import ZxcvbnSwift

final class SequenceMatcherTests: XCTestCase {

    private let matcher = SequenceMatcher()

    func testDetectsAscendingAlphaRun() {
        XCTAssertFalse(matcher.matches(for: "abcdef").isEmpty)
    }

    func testDetectsDescendingAlphaRun() {
        XCTAssertFalse(matcher.matches(for: "fedcba").isEmpty)
    }

    func testDetectsAscendingDigitRun() {
        XCTAssertFalse(matcher.matches(for: "12345").isEmpty)
    }

    func testDetectsDescendingDigitRun() {
        XCTAssertFalse(matcher.matches(for: "98765").isEmpty)
    }

    func testRunsShorterThanThreeAreIgnored() {
        XCTAssertTrue(matcher.matches(for: "ab").isEmpty)
        XCTAssertTrue(matcher.matches(for: "a").isEmpty)
    }

    func testAscendingFlagIsSetCorrectly() {
        let ascInfo  = matcher.matches(for: "abcde")
            .compactMap { if case .sequence(let i) = $0.pattern { return i } else { return nil } }
            .first
        let descInfo = matcher.matches(for: "edcba")
            .compactMap { if case .sequence(let i) = $0.pattern { return i } else { return nil } }
            .first
        XCTAssertEqual(ascInfo?.ascending,  true)
        XCTAssertEqual(descInfo?.ascending, false)
    }

    func testRandomStringProducesNoSequenceMatches() {
        XCTAssertTrue(matcher.matches(for: "xbzmqp").isEmpty)
    }
}
