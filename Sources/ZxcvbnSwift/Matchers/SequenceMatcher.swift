// Matchers/SequenceMatcher.swift
import Foundation

/// Detects ordered character sequences within a password.
///
/// ### What it detects
/// - Ascending alphabetic runs: `"abcdef"`, `"uvwxyz"`.
/// - Descending alphabetic runs: `"fedcba"`, `"zyxwvu"`.
/// - Ascending digit runs: `"12345"`, `"6789"`.
/// - Descending digit runs: `"98765"`, `"3210"`.
///
/// ### Minimum length
/// Only runs of **3 or more** consecutive characters are reported.
/// Shorter runs (e.g. `"ab"`, `"12"`) are ignored because they occur too
/// frequently in legitimate passwords to be meaningful signals.
public struct SequenceMatcher {

    // MARK: - Known sequence alphabets

    /// Named alphabets used to determine sequence space and assign names
    /// to reported matches.
    private static let sequences: [(name: String, chars: String)] = [
        ("lower",  "abcdefghijklmnopqrstuvwxyz"),
        ("upper",  "ABCDEFGHIJKLMNOPQRSTUVWXYZ"),
        ("digits", "0123456789")
    ]

    // MARK: - Init

    /// Creates a sequence matcher.
    public init() {}

    // MARK: - Matching

    /// Returns all sequence matches found within `password`.
    ///
    /// Scans the password character by character, extending the current run
    /// as long as consecutive characters differ by exactly ±1 in ASCII value
    /// and the delta is consistent with the start of the run.
    ///
    /// - Parameter password: The full password string to search.
    /// - Returns: An array of ``Match`` values with ``MatchPattern/sequence(_:)`` patterns.
    public func matches(for password: String) -> [Match] {
        var results: [Match] = []
        let chars = Array(password)
        guard chars.count > 2 else { return [] }

        var i = 0
        while i < chars.count - 1 {
            guard let delta = sequenceDelta(chars[i], chars[i + 1]) else {
                i += 1; continue
            }

            // Extend the run as long as the step size stays the same
            var j = i + 1
            while j + 1 < chars.count,
                  sequenceDelta(chars[j], chars[j + 1]) == delta {
                j += 1
            }

            // Only report runs of 3+ characters
            if j - i + 1 >= 3 {
                let token = String(chars[i...j])
                let (seqName, seqSpace) = sequenceInfo(chars[i])
                let info = SequenceMatchInfo(sequenceName: seqName,
                                             sequenceSpace: seqSpace,
                                             ascending: delta > 0)
                results.append(Match(pattern: .sequence(info), i: i, j: j, token: token))
            }

            i = j + 1
        }

        return results
    }

    // MARK: - Private helpers

    /// Returns the ASCII delta between two consecutive characters if and only if
    /// they are exactly 1 apart (a valid sequence step), otherwise `nil`.
    ///
    /// - Parameters:
    ///   - a: The preceding character.
    ///   - b: The following character.
    /// - Returns: `+1`, `-1`, or `nil`.
    private func sequenceDelta(_ a: Character, _ b: Character) -> Int? {
        guard let av = a.asciiValue.map(Int.init),
              let bv = b.asciiValue.map(Int.init) else { return nil }
        let d = bv - av
        return abs(d) == 1 ? d : nil
    }

    /// Returns the sequence name and alphabet size for the given starting character.
    ///
    /// Falls back to `("unicode", 26)` for characters outside the known alphabets.
    ///
    /// - Parameter first: The first character of the sequence run.
    /// - Returns: A `(name, spaceSize)` tuple.
    private func sequenceInfo(_ first: Character) -> (String, Int) {
        for (name, chars) in Self.sequences where chars.contains(first) {
            return (name, chars.count)
        }
        return ("unicode", 26)
    }
}
