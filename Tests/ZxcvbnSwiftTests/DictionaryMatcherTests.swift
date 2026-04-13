import XCTest
@testable import ZxcvbnSwift

final class DictionaryMatcherTests: XCTestCase {

    private var matcher: DictionaryMatcher!

    override func setUp() {
        super.setUp()
        matcher = DictionaryMatcher(loader: DictionaryLoader())
    }

    func testMatchesKnownCommonPassword() {
        let matches = matcher.matches(for: "password")
        let found   = matches.contains {
            guard case .dictionary(let info) = $0.pattern else { return false }
            return info.matchedWord == "password" && info.dictionaryName == "passwords"
        }
        XCTAssertTrue(found, "Should find 'password' in passwords dictionary")
    }

    func testMatchesWordEmbeddedInLongerString() {
        let matches = matcher.matches(for: "my_password_here")
        let found   = matches.contains {
            guard case .dictionary(let info) = $0.pattern else { return false }
            return info.matchedWord == "password"
        }
        XCTAssertTrue(found)
    }

    func testMatchesReversedWord() {
        let matches  = matcher.matches(for: "drowssap")
        let reversed = matches.contains {
            guard case .dictionary(let info) = $0.pattern else { return false }
            return info.reversed
        }
        XCTAssertTrue(reversed, "Should detect reversed 'password'")
    }
    
    func testGibberishProducesNoMatches() {
        // With the full Wikipedia corpus, single letters such as j, q, z are
        // valid entries. The meaningful assertion is that no multi-character
        // substring matches — single-letter hits are irrelevant to security.
        // "j4q8z2" has no substring of length >= 2 in any dictionary.
        let multiChar = matcher.matches(for: "j4q8z2").filter { $0.token.count > 1 }
        XCTAssertTrue(multiChar.isEmpty,
                      "No multi-character match expected for gibberish: \(multiChar)")
    }
    
    func testMatchRankIsPositive() {
        for m in matcher.matches(for: "password") {
            if case .dictionary(let info) = m.pattern {
                XCTAssertGreaterThan(info.rank, 0)
            }
        }
    }

    func testMatchIndicesAreValid() {
        let pw      = "mypassword"
        let pwChars = Array(pw)
        for m in matcher.matches(for: pw) {
            XCTAssertGreaterThanOrEqual(m.i, 0)
            XCTAssertLessThan(m.j, pw.count)
            XCTAssertLessThanOrEqual(m.i, m.j)
            XCTAssertEqual(m.token, String(pwChars[m.i...m.j]))
        }
    }

    func testEmptyPasswordProducesNoMatches() {
        XCTAssertTrue(matcher.matches(for: "").isEmpty)
    }
}
