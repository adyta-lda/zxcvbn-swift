import XCTest
@testable import ZxcvbnSwift

final class L33tMatcherTests: XCTestCase {

    private var matcher: L33tMatcher!

    override func setUp() {
        super.setUp()
        matcher = L33tMatcher(loader: DictionaryLoader())
    }

    func testDetectsAtSignSubstitution() {
        XCTAssertFalse(matcher.matches(for: "p@ssword").isEmpty,
                       "Should detect @ → a substitution")
    }

    func testDetectsZeroSubstitution() {
        XCTAssertFalse(matcher.matches(for: "passw0rd").isEmpty,
                       "Should detect 0 → o substitution")
    }

    func testDetectsMultipleSubstitutions() {
        let hasMultiSub = matcher.matches(for: "p@ssw0rd").contains {
            guard case .l33t(let info) = $0.pattern else { return false }
            return info.sub.count >= 2
        }
        XCTAssertTrue(hasMultiSub, "Should detect both @ and 0 substitutions")
    }

    func testCleanWordProducesNoL33tMatches() {
        XCTAssertTrue(matcher.matches(for: "password").isEmpty,
                      "No l33t matches expected for a clean word")
    }

    func testMatchPatternTypeIsL33t() {
        let hasL33t = matcher.matches(for: "p@ssword").contains {
            if case .l33t = $0.pattern { return true }
            return false
        }
        XCTAssertTrue(hasL33t, "Expected at least one .l33t match")
    }
}
