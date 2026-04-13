// Matchers/DateMatcher.swift
import Foundation

/// Detects date patterns embedded in a password.
///
/// ### What it detects
/// - Separator-delimited dates: `"14/03/1991"`, `"1991-03-14"`, `"19.03.91"`.
/// - Compact (no-separator) dates: `"19031991"`, `"140391"`, `"1991"` (4-digit year only).
///
/// ### Year validation
/// To avoid false positives on arbitrary digit runs, the year component must be:
/// - A **2-digit value in the range 10–99**, which is expanded to a 4-digit year
///   (e.g. `91` → `1991`); or
/// - A **4-digit value in the range 1000–2050**.
///
/// Single-digit "years" (1–9) are rejected. This is the key guard that prevents
/// short numeric strings like `"123"` or `"1/3/4"` from matching.
///
/// ### Deduplication
/// When multiple matches start at the same character position, only the longest
/// one is kept. This prevents short sub-date matches from inflating the score.
public struct DateMatcher {

    // MARK: - Constants

    /// Separator characters tried when parsing delimited dates.
    private static let separators: [Character] = ["/", "\\", "-", ".", " "]

    // MARK: - Init

    /// Creates a date matcher.
    public init() {}

    // MARK: - Matching

    /// Returns all date matches found within `password`.
    ///
    /// For each `(i, j)` window up to 10 characters wide, the matcher tries
    /// both separator-based and compact parsing. Overlapping matches starting
    /// at the same index are deduplicated, keeping only the longest.
    ///
    /// - Parameter password: The full password string to search.
    /// - Returns: An array of ``Match`` values with ``MatchPattern/date(_:)`` patterns.
    public func matches(for password: String) -> [Match] {
        var results: [Match] = []
        let chars = Array(password)
        let n     = chars.count
        guard n >= 4 else { return [] }

        for i in 0...(n - 4) {
            // Longest sensible date string is 10 chars: "14/03/1991"
            for j in (i + 3)..<min(i + 10, n) {
                let token = String(chars[i...j])

                if let date = parseWithSeparator(token) {
                    let info = DateMatchInfo(separator: String(date.sep),
                                             year: date.year,
                                             month: date.month,
                                             day: date.day)
                    results.append(Match(pattern: .date(info), i: i, j: j, token: token))
                } else if let date = parseWithoutSeparator(token) {
                    let info = DateMatchInfo(separator: "",
                                             year: date.year,
                                             month: date.month,
                                             day: date.day)
                    results.append(Match(pattern: .date(info), i: i, j: j, token: token))
                }
            }
        }

        return deduplicate(results)
    }

    // MARK: - Separator parsing

    private struct ParsedDate {
        let sep: Character
        let year, month, day: Int
    }

    /// Tries to parse `token` as a separator-delimited date.
    ///
    /// For each known separator, splits the token into three parts and attempts
    /// every common ordering (DMY, YMD, MDY, YDM) via ``toYMD(_:)``.
    ///
    /// - Parameter token: The candidate substring to parse.
    /// - Returns: A `ParsedDate` if a valid date is found, otherwise `nil`.
    private func parseWithSeparator(_ token: String) -> ParsedDate? {
        for sep in Self.separators {
            guard token.contains(sep) else { continue }
            let parts = token.split(separator: sep, omittingEmptySubsequences: false)
                             .map(String.init)
            guard parts.count == 3,
                  parts.allSatisfy({ !$0.isEmpty && $0.count <= 4 }),
                  let ints = partsToInts(parts),
                  let (y, m, d) = toYMD(ints)
            else { continue }
            return ParsedDate(sep: sep, year: y, month: m, day: d)
        }
        return nil
    }

    // MARK: - No-separator parsing

    /// Tries to parse `token` as a compact (no-separator) date.
    ///
    /// Accepts only purely numeric tokens of exactly **4, 6, or 8 digits**.
    /// Tries splitting the digit string into day/month/year in both forward
    /// (DMY) and backward (YMD) orders.
    ///
    /// - Parameter token: The candidate substring to parse.
    /// - Returns: A `(year, month, day)` triple if valid, otherwise `nil`.
    private func parseWithoutSeparator(_ token: String) -> (year: Int, month: Int, day: Int)? {
        guard token.allSatisfy(\.isNumber) else { return nil }
        let len = token.count
        guard len == 6 || len == 8 else { return nil }  // 4-digit tokens are too ambiguous without a separator

        let arr = Array(token)
        var candidates: [(year: Int, month: Int, day: Int)] = []

        // (dayLength, monthLength) split candidates per total token length
        let splits: [(Int, Int)]
        switch len {
        case 6:  splits = [(1, 1), (1, 2), (2, 1), (2, 2)]
        case 8:  splits = [(2, 2)]      // ddmmyyyy or yyyymmdd only
        default: splits = []
        }
        
        for (dLen, mLen) in splits {
            let yLen = len - dLen - mLen
            guard yLen == 2 || yLen == 4 else { continue }

            // Try DMY order: first dLen chars = day, next mLen = month, rest = year
            if let d = Int(String(arr[0..<dLen])),
               let m = Int(String(arr[dLen..<(dLen + mLen)])),
               let y = Int(String(arr[(dLen + mLen)...])),
               isValidDay(d), isValidMonth(m), isValidYear(y) {
                candidates.append((year: expandYear(y), month: m, day: d))
            }

            // Try YMD order: first yLen chars = year, next mLen = month, rest = day
            if let y = Int(String(arr[0..<yLen])),
               let m = Int(String(arr[yLen..<(yLen + mLen)])),
               let d = Int(String(arr[(yLen + mLen)...])),
               isValidDay(d), isValidMonth(m), isValidYear(y) {
                candidates.append((year: expandYear(y), month: m, day: d))
            }
        }

        // If multiple valid interpretations exist, prefer the one closest to year 2000
        return candidates.min(by: { abs($0.year - 2000) < abs($1.year - 2000) })
    }

    // MARK: - Shared helpers

    /// Converts an array of strings to an array of integers.
    ///
    /// Returns `nil` if any string cannot be parsed as an integer.
    private func partsToInts(_ parts: [String]) -> [Int]? {
        let ints = parts.compactMap(Int.init)
        return ints.count == parts.count ? ints : nil
    }

    /// Tries four common orderings of `[a, b, c]` to find a valid `(year, month, day)` triple.
    ///
    /// Orderings tried: DMY, YMD, MDY, YDM. Returns the first valid combination found.
    ///
    /// - Parameter ints: A 3-element array of integers representing the date components.
    /// - Returns: A `(expandedYear, month, day)` triple, or `nil` if no valid ordering exists.
    private func toYMD(_ ints: [Int]) -> (Int, Int, Int)? {
        let orders: [[Int]] = [
            [ints[0], ints[1], ints[2]],   // DMY
            [ints[2], ints[1], ints[0]],   // YMD (reversed)
            [ints[1], ints[0], ints[2]],   // MDY
            [ints[2], ints[0], ints[1]]    // YDM
        ]
        for o in orders {
            let (d, m, y) = (o[0], o[1], o[2])
            if isValidDay(d), isValidMonth(m), isValidYear(y) {
                return (expandYear(y), m, d)
            }
        }
        return nil
    }

    // MARK: - Validators

    /// Returns `true` if `d` is a plausible day value (1–31).
    private func isValidDay(_ d: Int) -> Bool { (1...31).contains(d) }

    /// Returns `true` if `m` is a valid month value (1–12).
    private func isValidMonth(_ m: Int) -> Bool { (1...12).contains(m) }

    /// Returns `true` if `y` is an acceptable year value.
    ///
    /// Accepts 2-digit years in the range 10–99 (single-digit years are rejected
    /// to prevent false positives), and 4-digit years in the range 1000–2050.
    private func isValidYear(_ y: Int) -> Bool {
        (10...99).contains(y) || (1000...2050).contains(y)
    }

    /// Expands a 2-digit year to a 4-digit year.
    ///
    /// Years 51–99 are mapped to 1951–1999; years 10–50 are mapped to 2010–2050.
    /// 4-digit years are returned unchanged.
    ///
    /// - Parameter y: The raw year value (2-digit or 4-digit).
    /// - Returns: A 4-digit year.
    private func expandYear(_ y: Int) -> Int {
        if (10...99).contains(y) { return y > 50 ? 1900 + y : 2000 + y }
        return y
    }

    // MARK: - Deduplication

    /// For each start position, keeps only the longest match.
    ///
    /// Sub-date matches (e.g. `"19/03"` found inside `"19/03/1991"`) are
    /// discarded to prevent them from inflating the guesser's score.
    ///
    /// - Parameter matches: The raw match array to deduplicate.
    /// - Returns: At most one match per start index, sorted by position.
    private func deduplicate(_ matches: [Match]) -> [Match] {
        var best: [Int: Match] = [:]
        for m in matches {
            if let existing = best[m.i] {
                if m.token.count > existing.token.count { best[m.i] = m }
            } else {
                best[m.i] = m
            }
        }
        return best.values.sorted { $0.i < $1.i }
    }
}
