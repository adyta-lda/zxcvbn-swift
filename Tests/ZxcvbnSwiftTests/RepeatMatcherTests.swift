import XCTest
@testable import ZxcvbnSwift

final class RepeatMatcherTests: XCTestCase {

    private let matcher = RepeatMatcher()

    func testDetectsSingleCharacterRepeat() {
        XCTAssertFalse(matcher.matches(for: "aaaaaaa").isEmpty)
    }

    func testDetectsMultiCharacterRepeat() {
        XCTAssertFalse(matcher.matches(for: "abcabcabc").isEmpty)
    }

    func testRepeatCountIsAtLeastTwo() {
        let found = matcher.matches(for: "aaaa").contains {
            guard case .repeat(let info) = $0.pattern else { return false }
            return info.repeatCount >= 2
        }
        XCTAssertTrue(found)
    }

    func testUniqueCharStringProducesNoRepeatMatches() {
        XCTAssertTrue(matcher.matches(for: "abcdef").isEmpty)
    }

    func testBaseTokenIsNotEmpty() {
        for m in matcher.matches(for: "xyzxyz") {
            if case .repeat(let info) = m.pattern {
                XCTAssertFalse(info.baseToken.isEmpty)
            }
        }
    }

    func testRepeatCountForMultiCharBase() {
        for m in matcher.matches(for: "abababab") {
            if case .repeat(let info) = m.pattern {
                XCTAssertGreaterThanOrEqual(info.repeatCount, 2)
            }
        }
    }
}
