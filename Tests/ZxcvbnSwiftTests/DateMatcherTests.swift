import XCTest
@testable import ZxcvbnSwift

final class DateMatcherTests: XCTestCase {

    private let matcher = DateMatcher()

    func testDetectsSlashSeparatedDate() {
        XCTAssertFalse(matcher.matches(for: "19/03/1991").isEmpty,
                       "Should detect dd/mm/yyyy")
    }

    func testDetectsHyphenSeparatedDate() {
        XCTAssertFalse(matcher.matches(for: "1991-03-19").isEmpty,
                       "Should detect yyyy-mm-dd")
    }

    func testDetectsDotSeparatedDate() {
        XCTAssertFalse(matcher.matches(for: "19.03.91").isEmpty,
                       "Should detect dd.mm.yy")
    }

    func testDetectsEightDigitCompactDate() {
        XCTAssertFalse(matcher.matches(for: "19031991").isEmpty,
                       "Should detect ddmmyyyy")
    }
    
    func testFourAmbiguousDigitsAreNotADate() {
        // 4-digit no-separator tokens are intentionally excluded: they are too
        // ambiguous (e.g. "1234" could be d=1,m=2,y=34 OR y=12,m=3,d=4).
        // The matcher only accepts 6- or 8-digit compact dates.
        let dateMatches = matcher.matches(for: "1234")
            .filter { if case .date = $0.pattern { return true }; return false }
        XCTAssertTrue(dateMatches.isEmpty,
                      "4-digit no-separator string should not match as a date")
    }

    func testTwoDigitYearIsExpanded() {
        let years = matcher.matches(for: "19/03/91").compactMap { m -> Int? in
            guard case .date(let info) = m.pattern else { return nil }
            return info.year
        }
        XCTAssertTrue(years.contains(1991) || years.contains(2091),
                      "2-digit year should be expanded to 4 digits")
    }

    func testMonthComponentIsValid() {
        for m in matcher.matches(for: "19/03/1991") {
            if case .date(let info) = m.pattern {
                XCTAssertTrue((1...12).contains(info.month))
            }
        }
    }

    func testDayComponentIsValid() {
        for m in matcher.matches(for: "19/03/1991") {
            if case .date(let info) = m.pattern {
                XCTAssertTrue((1...31).contains(info.day))
            }
        }
    }

    func testNonNumericStringProducesNoDateMatches() {
        XCTAssertTrue(matcher.matches(for: "xyzabc").isEmpty)
    }
}
