// Matchers/RepeatMatcher.swift
import Foundation

/// Detects repeated character or substring patterns within a password.
///
/// ### What it detects
/// - Single-character repeats: `"aaaa"`, `"1111111"`.
/// - Multi-character repeats: `"abcabc"`, `"xyzxyzxyz"`.
///
/// ### Algorithm
/// The matcher uses a pair of regular expressions — greedy and lazy — to find
/// the maximal repeated region at each position. For multi-character bases it
/// additionally applies a third expression to extract the minimal repeating unit
/// (e.g. `"abababab"` → base `"ab"`, repeat count 4).
///
/// The base token's guesses are estimated independently via a bruteforce model,
/// and the full repeat's guesses are then `baseGuesses × repeatCount`.
public struct RepeatMatcher {

    // MARK: - Compiled expressions

    /// Greedy: finds the longest possible repeated region.
    private let greedy: NSRegularExpression
    /// Lazy: finds the shortest possible repeating unit.
    private let lazy:   NSRegularExpression
    /// Lazy with minimum 2 full repetitions: used to extract the base of a multi-char repeat.
    private let lazy3:  NSRegularExpression

    // MARK: - Init

    /// Creates the matcher, pre-compiling the three regular expressions.
    ///
    /// The patterns are valid and will never throw; `try!` is intentional here.
    public init() {
        greedy = try! NSRegularExpression(pattern: "(.+)\\1+")
        lazy   = try! NSRegularExpression(pattern: "(.+?)\\1+")
        lazy3  = try! NSRegularExpression(pattern: "(.+?)\\1{2,}")
    }

    // MARK: - Matching

    /// Returns all repeat matches found within `password`.
    ///
    /// Scans the password from left to right, advancing past each found repeat
    /// so that overlapping matches are not double-counted.
    ///
    /// - Parameter password: The full password string to search.
    /// - Returns: An array of ``Match`` values with ``MatchPattern/repeat(_:)`` patterns.
    public func matches(for password: String) -> [Match] {
        var results: [Match] = []
        var lastIndex = 0
        let pwChars   = Array(password)

        while lastIndex < pwChars.count {
            let remaining  = String(pwChars[lastIndex...])
            let nsRemaining = remaining as NSString
            let range       = NSRange(location: 0, length: nsRemaining.length)

            guard
                let greedyMatch = greedy.firstMatch(in: remaining, range: range),
                let lazyMatch   = lazy.firstMatch(in: remaining, range: range),
                greedyMatch.range.location != NSNotFound,
                lazyMatch.range.location   != NSNotFound
            else { break }

            // Choose the longer of the two matches; use lazy3 to extract the minimal base
            let chosenMatch: NSTextCheckingResult
            let baseToken: String

            if greedyMatch.range.length > lazyMatch.range.length {
                chosenMatch = greedyMatch
                // Apply lazy3 to the greedy match to find the minimal repeating unit
                let greedyString = nsRemaining.substring(with: greedyMatch.range)
                let greedyNS     = greedyString as NSString
                let greedyRange  = NSRange(location: 0, length: greedyNS.length)

                if let lazy3Match = lazy3.firstMatch(in: greedyString, range: greedyRange),
                   lazy3Match.range(at: 1).location != NSNotFound {
                    baseToken = greedyNS.substring(with: lazy3Match.range(at: 1))
                } else if greedyMatch.range(at: 1).location != NSNotFound {
                    baseToken = nsRemaining.substring(with: greedyMatch.range(at: 1))
                } else {
                    lastIndex += 1; continue
                }
            } else {
                chosenMatch = lazyMatch
                guard lazyMatch.range(at: 1).location != NSNotFound else {
                    lastIndex += 1; continue
                }
                baseToken = nsRemaining.substring(with: lazyMatch.range(at: 1))
            }

            guard !baseToken.isEmpty else { lastIndex += 1; continue }

            let matchedString = nsRemaining.substring(with: chosenMatch.range)
            let repeatCount   = max(1, matchedString.count / baseToken.count)
            let baseGuesses   = innerEvaluate(baseToken)

            let i = lastIndex + chosenMatch.range.location
            let j = i + matchedString.count - 1

            guard j < pwChars.count else { break }

            let info = RepeatMatchInfo(baseToken: baseToken,
                                       baseGuesses: baseGuesses,
                                       repeatCount: repeatCount)
            results.append(Match(pattern: .repeat(info), i: i, j: j, token: matchedString))

            lastIndex = j + 1
        }

        return results
    }

    // MARK: - Private helpers

    /// Estimates the guesses for the base token using a conservative bruteforce model.
    ///
    /// A full recursive call into `Zxcvbn.evaluate` would be more accurate but
    /// would create a circular dependency. The bruteforce estimate is sufficient
    /// for the repeat penalty calculation.
    ///
    /// - Parameter token: The minimal repeating unit.
    /// - Returns: `95^token.count`
    private func innerEvaluate(_ token: String) -> Double {
        pow(95.0, Double(token.count))
    }
}
