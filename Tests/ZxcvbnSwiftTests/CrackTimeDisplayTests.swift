import XCTest
@testable import ZxcvbnSwift

final class CrackTimeDisplayTests: XCTestCase {

    let zxcvbn = Zxcvbn.shared

    func testAllScenariosArePopulated() {
        let d = zxcvbn.evaluate("Tr0ub4dor&3").crackTimesDisplay
        XCTAssertFalse(d.onlineThrottled.isEmpty)
        XCTAssertFalse(d.onlineUnthrottled.isEmpty)
        XCTAssertFalse(d.offlineSlowHash.isEmpty)
        XCTAssertFalse(d.offlineFastHash.isEmpty)
    }

    func testWeakPasswordCracksQuicklyOnline() {
        let d     = zxcvbn.evaluate("123456").crackTimesDisplay
        let quick = d.onlineUnthrottled.contains("second") || d.onlineUnthrottled.contains("less")
        XCTAssertTrue(quick, "Got: \(d.onlineUnthrottled)")
    }

    func testStrongPasswordTakesLongOffline() {
        let d    = zxcvbn.evaluate("xkW9#mP2$vQz!nL4").crackTimesDisplay
        let long = d.offlineSlowHash.contains("year")  ||
                   d.offlineSlowHash.contains("month") ||
                   d.offlineSlowHash.contains("centur")
        XCTAssertTrue(long, "Got: \(d.offlineSlowHash)")
    }

    func testDisplayTimeCoverAllBranches() {
        // Drive every branch of Scorer.displayTime using known seconds values
        let cases: [(TimeInterval, String)] = [
            (0.5,                    "less than a second"),
            (5,                      "second"),
            (90,                     "minute"),
            (7_200,                  "hour"),
            (86_400 * 2,             "day"),
            (86_400 * 35,            "month"),
            (86_400 * 400,           "year"),
            (86_400 * 365 * 200,     "centur")
        ]
        for (seconds, expectedFragment) in cases {
            let display = Scorer.displayTime(seconds)
            XCTAssertTrue(display.contains(expectedFragment),
                          "\(seconds)s → '\(display)', expected '\(expectedFragment)'")
        }
    }

    func testOnlineThrottledIsSlowerThanFastHash() {
        let r = zxcvbn.evaluate("password")
        XCTAssertGreaterThan(r.crackTimes.onlineThrottled, r.crackTimes.offlineFastHash)
    }
}
