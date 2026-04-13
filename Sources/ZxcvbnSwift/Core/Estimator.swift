// Core/Estimator.swift
import Foundation

/// Estimates the number of guesses needed to crack an individual ``Match``.
///
/// Each pattern type has a dedicated estimation function that models a realistic
/// attacker who knows the pattern class and exploits its structure. The estimates
/// mirror the zxcvbn reference implementation.
///
/// ### How estimation works
/// - **Dictionary**: guesses ≈ word rank (lower rank = more common = fewer guesses).
///   Multiplied by 2 for reversed words, and by uppercase-variation count for l33t.
/// - **L33t**: guesses ≈ rank × 2^(number of substitutions).
/// - **Spatial**: combinatorial model over graph degree, token length, and turn count.
/// - **Repeat**: base-token guesses × repeat count.
/// - **Sequence**: alphabet size × length, doubled for descending sequences.
/// - **Date**: year-range × 365, multiplied by 4 when a separator is present.
/// - **Bruteforce**: 95^length (full printable ASCII charset assumed).
///
/// All estimates are capped at the bruteforce upper bound for the token length.
public enum Estimator {

    // MARK: - Entry point

    /// Populates ``Match/guesses`` and ``Match/guessesLog2`` on the given match.
    ///
    /// The function is idempotent: if ``Match/guesses`` has already been set to
    /// a value other than `1`, it returns immediately without recalculating.
    ///
    /// - Parameter match: The match to annotate. Modified in place via `inout`.
    public static func estimate(_ match: inout Match) {
        guard match.guesses == 1 else { return }   // already estimated

        let tokenLength = match.token.count
        var estimation: Double

        switch match.pattern {
        case .bruteForce:
            estimation = bruteForce(tokenLength: tokenLength)

        case .dictionary(let info):
            estimation = dictionary(rank: info.rank,
                                    reversed: info.reversed,
                                    l33t: info.l33t,
                                    tokenLength: tokenLength)
        case .l33t(let info):
            estimation = l33t(rank: info.rank, sub: info.sub, tokenLength: tokenLength)

        case .spatial(let info):
            estimation = spatial(turns: info.turns,
                                 shiftedCount: info.shiftedCount,
                                 tokenLength: tokenLength,
                                 graphName: info.graph)
        case .repeat(let info):
            // Repeat guesses = base guesses × how many times it repeats
            estimation = info.baseGuesses * Double(info.repeatCount)

        case .sequence(let info):
            let firstChar = match.token.first ?? "a"
            estimation = sequence(ascending: info.ascending,
                                  firstChar: firstChar,
                                  tokenLength: tokenLength)
        case .date(let info):
            estimation = date(separator: info.separator)
        }

        // Cap at bruteforce: never assign more guesses than exhaustive search
        estimation = min(estimation, bruteForce(tokenLength: tokenLength))

        match.guesses     = max(estimation, 1)
        match.guessesLog2 = log2(match.guesses)
    }

    // MARK: - Bruteforce

    /// Estimates guesses for a token modelled as random printable ASCII.
    ///
    /// Uses a charset size of 95 (the full printable ASCII range).
    /// This serves as an upper bound for all other estimates.
    ///
    /// - Parameter tokenLength: Number of characters in the token.
    /// - Returns: `95^tokenLength`
    private static func bruteForce(tokenLength: Int) -> Double {
        pow(95.0, Double(tokenLength))
    }

    // MARK: - Dictionary

    /// Estimates guesses for a dictionary match.
    ///
    /// Base guesses equal the word's rank. Modifiers:
    /// - **Reversed**: ×2 (attacker must try both directions).
    /// - **L33t**: × uppercase-variation count (attacker must enumerate
    ///   capitalisation patterns in addition to the base word).
    ///
    /// - Parameters:
    ///   - rank: 1-based rank of the word in its dictionary.
    ///   - reversed: Whether the token matched the word in reverse.
    ///   - l33t: Whether the token required l33t substitution to match.
    ///   - tokenLength: Character count of the matched token.
    /// - Returns: Estimated guesses.
    private static func dictionary(rank: Int,
                                   reversed: Bool,
                                   l33t: Bool,
                                   tokenLength: Int) -> Double {
        var guesses = Double(rank)
        if reversed { guesses *= 2 }
        if l33t     { guesses *= uppercaseVariations(tokenLength: tokenLength) }
        return guesses
    }

    // MARK: - L33t

    /// Estimates guesses for a l33t-substituted dictionary match.
    ///
    /// Each substitution (e.g. `@` → `a`) roughly doubles the search space
    /// because an attacker must try both the substituted and plain variants.
    ///
    /// - Parameters:
    ///   - rank: 1-based rank of the underlying dictionary word.
    ///   - sub: The substitution map used (e.g. `["@": "a", "0": "o"]`).
    ///   - tokenLength: Character count of the matched token (unused here,
    ///     kept for signature consistency).
    /// - Returns: `rank × 2^(number of substitutions)`
    private static func l33t(rank: Int,
                              sub: [Character: Character],
                              tokenLength: Int) -> Double {
        Double(rank) * pow(2.0, Double(sub.count))
    }

    // MARK: - Spatial

    /// Estimates guesses for a keyboard spatial pattern.
    ///
    /// The model counts the number of ways to produce a walk of `tokenLength`
    /// characters on the keyboard graph with exactly `turns` direction changes,
    /// accounting for the average adjacency degree of the graph (`startDegree`).
    ///
    /// An optional shift-key multiplier is applied when the token contains
    /// mixed shifted and unshifted characters.
    ///
    /// - Parameters:
    ///   - turns: Number of direction changes in the walk.
    ///   - shiftedCount: Number of characters that required Shift.
    ///   - tokenLength: Total character count of the token.
    ///   - graphName: Name of the keyboard graph (`"qwerty"`, `"dvorak"`, `"keypad"`).
    /// - Returns: Estimated guesses.
    static func spatial(turns: Int,
                        shiftedCount: Int,
                        tokenLength: Int,
                        graphName: String) -> Double {
        // Keypad has higher average adjacency than QWERTY
        let startDegree: Double = graphName == "keypad" ? 8.0 : 4.0
        var guesses = 0.0
        let L = tokenLength
        let T = turns

        for i in 2...max(L, 2) {
            let possibleTurns = min(T, i - 1)
            for j in 1...possibleTurns {
                guesses += nCk(n: i - 1, k: j - 1)
                         * startDegree
                         * pow(startDegree - 1, Double(i - 1 - (j - 1)))
            }
        }

        // Multiply by shift-key variations if the token is mixed case / shifted
        if shiftedCount > 0 {
            let S = shiftedCount
            let U = L - S
            let shiftedVariations = (1...min(S, U)).reduce(0.0) { $0 + nCk(n: S + U, k: $1) }
            guesses *= max(shiftedVariations, 1)
        }

        return guesses
    }

    // MARK: - Sequence

    /// Estimates guesses for a character-sequence match.
    ///
    /// The base guesses reflect the size of the sequence alphabet:
    /// - `4` for sequences starting at `a` or `1` (most predictable starting points).
    /// - `10` for other digit sequences.
    /// - `26` for other alphabetic sequences.
    ///
    /// Descending sequences (e.g. `fedcba`) double the base because an attacker
    /// must try both directions.
    ///
    /// - Parameters:
    ///   - ascending: `true` if the sequence goes forwards (a→b→c).
    ///   - firstChar: The first character of the sequence token.
    ///   - tokenLength: Number of characters in the sequence.
    /// - Returns: Estimated guesses.
    private static func sequence(ascending: Bool,
                                 firstChar: Character,
                                 tokenLength: Int) -> Double {
        var baseGuesses: Double
        let firstStr = String(firstChar)

        if firstStr == "a" || firstStr == "1" {
            baseGuesses = 4    // most common starting points
        } else if firstChar.isNumber {
            baseGuesses = 10   // any other digit sequence
        } else {
            baseGuesses = 26   // alphabetic sequence
        }

        if !ascending { baseGuesses *= 2 }  // descending direction doubles the space
        return baseGuesses * Double(tokenLength)
    }

    // MARK: - Date

    /// Estimates guesses for a date match.
    ///
    /// Models the search space as `yearRange × 365` possible dates.
    /// When a separator character is present the attacker must also try
    /// multiple separator variants, multiplying the estimate by 4.
    ///
    /// - Parameter separator: The separator string found in the date token
    ///   (`""`, `"/"`, `"-"`, etc.).
    /// - Returns: Estimated guesses.
    private static func date(separator: String) -> Double {
        let yearSpace: Double = 119          // years in the range 1900–2019
        let base: Double     = 365 * yearSpace
        return separator.isEmpty ? base : base * 4
    }

    // MARK: - Combinatorial helpers

    /// Computes the binomial coefficient C(n, k) — "n choose k".
    ///
    /// Returns `0` when `k > n` and `1` when `k == 0`.
    /// Used internally by the spatial and uppercase-variation estimators.
    ///
    /// - Parameters:
    ///   - n: The total number of items.
    ///   - k: The number of items to choose.
    /// - Returns: The binomial coefficient as a `Double`.
    static func nCk(n: Int, k: Int) -> Double {
        guard k <= n else { return 0 }
        guard k != 0 else { return 1 }
        var result = 1.0
        for i in 0..<k {
            result = result * Double(n - i) / Double(i + 1)
        }
        return result
    }

    /// Estimates the number of capitalisation variations for a token of
    /// the given length.
    ///
    /// Assumes half the characters are uppercase (a conservative estimate).
    /// The result is the sum C(n, 1) + C(n, 2) + … + C(n, min(U, L)),
    /// which counts every possible way to distribute upper- and lower-case
    /// characters across the token.
    ///
    /// Returns `1` for all-lower or all-upper tokens (no variations to enumerate).
    ///
    /// - Parameter tokenLength: Number of characters in the token.
    /// - Returns: Estimated capitalisation variation count.
    static func uppercaseVariations(tokenLength: Int) -> Double {
        let U = tokenLength / 2      // assumed uppercase count
        let L = tokenLength - U      // assumed lowercase count
        if U == 0 || L == 0 { return 1 }
        return (1...min(U, L)).reduce(0.0) { $0 + nCk(n: U + L, k: $1) }
    }
}
