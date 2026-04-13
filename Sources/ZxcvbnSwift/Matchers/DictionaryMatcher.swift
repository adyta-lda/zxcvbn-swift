// Matchers/DictionaryMatcher.swift
import Foundation

/// Matches substrings of a password against ranked word-list dictionaries.
///
/// For every `(i, j)` substring of the password the matcher checks both the
/// substring itself and its reversal against every loaded dictionary. A hit
/// produces a ``MatchPattern/dictionary(_:)`` or a reversed-flag variant.
///
/// ### What it detects
/// - Common passwords: `"password"`, `"letmein"`, `"123456"`.
/// - Common English words: `"love"`, `"summer"`, `"hello"`.
/// - Common names: `"alice"`, `"michael"`.
/// - The same words embedded inside a longer password: `"my_password_2024"`.
/// - Reversed versions of any of the above: `"drowssap"`.
public struct DictionaryMatcher {

    private let loader: DictionaryLoader
    private let dictionaryNames: [String]

    // MARK: - Init

    /// Creates a matcher that searches the given dictionaries.
    ///
    /// - Parameters:
    ///   - loader: The ``DictionaryLoader`` used to resolve word lists.
    ///   - dictionaryNames: The names of the dictionaries to search.
    ///     Defaults to ``DictionaryLoader/defaultDictionaryNames``.
    public init(loader: DictionaryLoader,
                dictionaryNames: [String] = DictionaryLoader.defaultDictionaryNames) {
        self.loader = loader
        self.dictionaryNames = dictionaryNames
    }

    // MARK: - Matching

    /// Returns all dictionary matches found within `password`.
    ///
    /// Each match covers a contiguous substring `password[i...j]` and records
    /// which dictionary it was found in, its rank, and whether it matched in
    /// reverse. Matches can overlap; the scorer resolves overlaps via dynamic
    /// programming.
    ///
    /// - Parameter password: The full password string to search.
    /// - Returns: An array of ``Match`` values with ``MatchPattern/dictionary(_:)`` patterns.
    public func matches(for password: String) -> [Match] {
        let chars = Array(password.lowercased())
        let origChars = Array(password)
        let n = chars.count
        var results: [Match] = []

        for name in dictionaryNames {
            let dict = loader.dictionary(named: name)
            guard !dict.isEmpty else { continue }

            for i in 0..<n {
                for j in i..<n {
                    let sub = String(chars[i...j])

                    // Forward match
                    if let rank = dict[sub] {
                        let token = String(origChars[i...j])
                        let info  = DictionaryMatchInfo(dictionaryName: name,
                                                        rank: rank,
                                                        matchedWord: sub,
                                                        reversed: false,
                                                        l33t: false)
                        results.append(Match(pattern: .dictionary(info), i: i, j: j, token: token))
                    }

                    // Reversed match — check if reversing the substring yields a dictionary word
                    let reversed = String(sub.reversed())
                    if reversed != sub, let rank = dict[reversed] {
                        let token = String(origChars[i...j])
                        let info  = DictionaryMatchInfo(dictionaryName: name,
                                                        rank: rank,
                                                        matchedWord: reversed,
                                                        reversed: true,
                                                        l33t: false)
                        results.append(Match(pattern: .dictionary(info), i: i, j: j, token: token))
                    }
                }
            }
        }

        return results
    }
}
