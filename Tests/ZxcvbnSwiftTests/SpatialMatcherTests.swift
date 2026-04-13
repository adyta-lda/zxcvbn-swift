import XCTest
@testable import ZxcvbnSwift

final class SpatialMatcherTests: XCTestCase {

    private var matcher: SpatialMatcher!

    override func setUp() {
        super.setUp()
        matcher = SpatialMatcher(loader: DictionaryLoader())
    }

    func testDetectsQwertyRun() {
        XCTAssertFalse(matcher.matches(for: "qwerty").isEmpty,
                       "Should detect qwerty keyboard walk")
    }

    func testDetectsAsdfRun() {
        XCTAssertFalse(matcher.matches(for: "asdfgh").isEmpty)
    }

    func testRandomStringProducesNoSpatialMatches() {
        XCTAssertTrue(matcher.matches(for: "xbzmqp").isEmpty)
    }

    func testSpatialMatchIncludesGraphName() {
        let found = matcher.matches(for: "qwerty").contains {
            guard case .spatial(let info) = $0.pattern else { return false }
            return !info.graph.isEmpty
        }
        XCTAssertTrue(found, "Spatial match should carry a non-empty graph name")
    }

    func testTurnsCountIsNonNegative() {
        for m in matcher.matches(for: "qazwsx") {
            if case .spatial(let info) = m.pattern {
                XCTAssertGreaterThanOrEqual(info.turns, 0)
            }
        }
    }
}
