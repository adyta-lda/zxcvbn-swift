// Matchers/L33tMatcher.swift
import Foundation

/// Detects l33tspeak substitutions and matches the de-substituted token
/// against word-list dictionaries.
///
/// L33tspeak replaces letters with visually similar digits or symbols —
/// for example `a` → `@`, `e` → `3`, `o` → `0`. Attackers routinely apply
/// these substitutions when cracking passwords, so a password like `"p@ssw0rd"`
/// is almost as weak as plain `"password"`.
///
/// ### Algorithm
/// 1. Identify all l33t characters present in the password (characters in
///    the substitution table).
/// 2. Generate every possible mapping (one real character per l33t character),
///    covering ambiguous cases like `1` → `i` or `l`.
/// 3. Apply each mapping to produce a de-substituted candidate string.
/// 4. Run ``DictionaryMatcher`` on the candidate; any hit is reported as a
///    ``MatchPattern/l33t(_:)`` match with the substitution map recorded.
public struct L33tMatcher {

    // MARK: - Substitution table

    /// Maps l33t characters to the one or more plain characters they can represent.
    ///
    /// Ambiguous entries (e.g. `"1"` can be `i` or `l`) are handled by generating
    /// all possible single-character resolutions.
    static let table: [Character: [Character]] = [
        "4": ["a"],
        "@": ["a"],
        "8": ["b"],
        "3": ["e"],
        "9": ["g"],
        "6": ["g"],
        "0": ["o"],
        "1": ["i", "l"],
        "|": ["i", "l"],
        "7": ["l", "t"],
        "5": ["s"],
        "$": ["s"],
        "+": ["t"],
        "%": ["x"]
    ]

    private let dictionaryMatcher: DictionaryMatcher

    // MARK: - Init

    /// Creates a l33t matcher backed by the given loader and dictionary set.
    ///
    /// - Parameters:
    ///   - loader: The ``DictionaryLoader`` used to resolve word lists.
    ///   - dictionaryNames: The dictionaries to search after de-substitution.
    ///     Defaults to ``DictionaryLoader/defaultDictionaryNames``.
    public init(loader: DictionaryLoader,
                dictionaryNames: [String] = DictionaryLoader.defaultDictionaryNames) {
        self.dictionaryMatcher = DictionaryMatcher(loader: loader,
                                                   dictionaryNames: dictionaryNames)
    }

    // MARK: - Matching

    /// Returns all l33t matches found within `password`.
    ///
    /// Returns an empty array when the password contains no characters from
    /// the substitution table, avoiding unnecessary work.
    ///
    /// - Parameter password: The full password string to search.
    /// - Returns: An array of ``Match`` values with ``MatchPattern/l33t(_:)`` patterns.
    public func matches(for password: String) -> [Match] {
        guard passwordHasL33t(password) else { return [] }

        var results: [Match] = []
        let subs = relevantSubstitutions(for: password)
        guard !subs.isEmpty else { return [] }

        for sub in subs {
            let subbed = applySubstitution(sub, to: password)
            let dictMatches = dictionaryMatcher.matches(for: subbed)

            for dictMatch in dictMatches {
                guard case .dictionary(let info) = dictMatch.pattern else { continue }

                // Only report if at least one l33t character in this slice was actually substituted
                let origSlice = Array(password)[dictMatch.i...dictMatch.j]
                let usedSub   = sub.filter { (l33t, _) in origSlice.contains(l33t) }
                guard !usedSub.isEmpty else { continue }

                let subDisplay = usedSub
                    .map { "\($0.key) -> \($0.value)" }
                    .sorted()
                    .joined(separator: ", ")

                let l33tInfo = L33tMatchInfo(dictionaryName: info.dictionaryName,
                                             rank: info.rank,
                                             matchedWord: info.matchedWord,
                                             sub: usedSub,
                                             subDisplay: subDisplay)
                results.append(Match(pattern: .l33t(l33tInfo),
                                     i: dictMatch.i,
                                     j: dictMatch.j,
                                     token: dictMatch.token))
            }
        }

        return results
    }

    // MARK: - Private helpers

    /// Returns `true` if `password` contains at least one l33t character.
    private func passwordHasL33t(_ password: String) -> Bool {
        password.contains(where: { Self.table[$0] != nil })
    }

    /// Generates all possible single-character substitution maps for the l33t
    /// characters present in `password`.
    ///
    /// For example, if the password contains `@` and `1`, this produces:
    /// - `["@": "a", "1": "i"]`
    /// - `["@": "a", "1": "l"]`
    ///
    /// - Parameter password: The password to inspect.
    /// - Returns: An array of substitution maps, one per combination.
    private func relevantSubstitutions(for password: String) -> [[Character: Character]] {
        let presentL33t = Set(password.filter { Self.table[$0] != nil })
        guard !presentL33t.isEmpty else { return [] }

        var subs: [[Character: Character]] = [[:]]
        for l33tChar in presentL33t {
            guard let realChars = Self.table[l33tChar] else { continue }
            var newSubs: [[Character: Character]] = []
            for realChar in realChars {
                for existing in subs {
                    var copy = existing
                    copy[l33tChar] = realChar
                    newSubs.append(copy)
                }
            }
            subs = newSubs
        }
        return subs
    }

    /// Applies `sub` to every character of `password`, replacing l33t characters
    /// with their plain equivalents and leaving all other characters unchanged.
    ///
    /// - Parameters:
    ///   - sub: The substitution map to apply.
    ///   - password: The original password string.
    /// - Returns: The de-substituted string.
    private func applySubstitution(_ sub: [Character: Character], to password: String) -> String {
        String(password.map { sub[$0] ?? $0 })
    }
}
