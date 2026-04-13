// Models/Match.swift

// MARK: - MatchPattern

/// Discriminated union of all pattern types that a matcher can identify.
///
/// Each case carries a strongly-typed info struct with the pattern-specific
/// data needed by the ``Estimator`` to compute a guesses estimate.
public enum MatchPattern: Equatable {
    /// A substring found in a ranked word-list dictionary.
    case dictionary(DictionaryMatchInfo)
    /// A dictionary word reached via l33tspeak character substitutions (e.g. `p@ss` → `pass`).
    case l33t(L33tMatchInfo)
    /// A keyboard spatial pattern such as a row-walk (`qwerty`) or diagonal (`qaz`).
    case spatial(SpatialMatchInfo)
    /// A repeated character or substring (`aaaa`, `abcabc`).
    case `repeat`(RepeatMatchInfo)
    /// An ordered character sequence (`abcde`, `98765`).
    case sequence(SequenceMatchInfo)
    /// A date in a common format (`14/03/1991`, `19031991`).
    case date(DateMatchInfo)
    /// Catch-all: no recognisable pattern; modelled as a raw bruteforce attack.
    case bruteForce
}

// MARK: - Pattern info structs

/// Metadata for a ``MatchPattern/dictionary(_:)`` match.
public struct DictionaryMatchInfo: Equatable {
    /// Name of the dictionary that contained the word (e.g. `"passwords"`, `"english_words"`).
    public let dictionaryName: String
    /// 1-based rank of the word in its dictionary — lower means more common.
    public let rank: Int
    /// The normalised (lowercased) word that was found in the dictionary.
    public let matchedWord: String
    /// `true` when the token matches the dictionary word only when reversed.
    public let reversed: Bool
    /// `true` when the token required l33t substitution to match the dictionary word.
    public let l33t: Bool
}

/// Metadata for a ``MatchPattern/l33t(_:)`` match.
public struct L33tMatchInfo: Equatable {
    /// Name of the dictionary the de-substituted word was found in.
    public let dictionaryName: String
    /// 1-based rank of the underlying dictionary word.
    public let rank: Int
    /// The dictionary word obtained after reversing l33t substitutions.
    public let matchedWord: String
    /// Map of substituted characters to their plain equivalents, e.g. `["@": "a", "0": "o"]`.
    public let sub: [Character: Character]
    /// Human-readable description of the substitutions, e.g. `"@ -> a, 0 -> o"`.
    public let subDisplay: String
}

/// Metadata for a ``MatchPattern/spatial(_:)`` match.
public struct SpatialMatchInfo: Equatable {
    /// Name of the keyboard graph used for matching, e.g. `"qwerty"`, `"dvorak"`, `"keypad"`.
    public let graph: String
    /// Number of direction changes within the keyboard walk.
    /// A straight row-walk has `turns == 1`; a zigzag pattern has more.
    public let turns: Int
    /// Number of characters in the token that required the Shift key.
    public let shiftedCount: Int
}

/// Metadata for a ``MatchPattern/repeat(_:)`` match.
public struct RepeatMatchInfo: Equatable {
    /// The minimal repeating unit, e.g. `"ab"` for the token `"ababab"`.
    public let baseToken: String
    /// Estimated guesses to crack the ``baseToken`` on its own,
    /// used as the multiplier base for the full repeat pattern.
    public let baseGuesses: Double
    /// How many times ``baseToken`` is repeated in the full token.
    public let repeatCount: Int
}

/// Metadata for a ``MatchPattern/sequence(_:)`` match.
public struct SequenceMatchInfo: Equatable {
    /// Human-readable name of the sequence alphabet: `"lower"`, `"upper"`, or `"digits"`.
    public let sequenceName: String
    /// Size of the sequence alphabet (26 for alpha, 10 for digits).
    public let sequenceSpace: Int
    /// `true` when the sequence goes forward (a→b→c); `false` when reversed (c→b→a).
    public let ascending: Bool
}

/// Metadata for a ``MatchPattern/date(_:)`` match.
public struct DateMatchInfo: Equatable {
    /// The separator character found between date components, e.g. `"/"`, `"-"`, or `""`.
    public let separator: String
    /// The 4-digit expanded year, e.g. `1991` (never a 2-digit raw value).
    public let year: Int
    /// Month component (1–12).
    public let month: Int
    /// Day component (1–31).
    public let day: Int
}

// MARK: - Match

/// A single matched region of the password, annotated with its pattern type
/// and the estimated number of guesses needed to crack it.
///
/// Matches are produced by the individual matchers and consumed by
/// ``Scorer/mostGuessableMatchSequence(password:matches:)``, which selects
/// the combination of non-overlapping matches that minimises total guesses.
public struct Match {
    /// The pattern type and associated metadata for this match.
    public let pattern: MatchPattern

    /// Start index in the password string (inclusive, 0-based).
    public let i: Int

    /// End index in the password string (inclusive, 0-based).
    public let j: Int

    /// The raw substring of the password that was matched.
    public let token: String

    /// Estimated number of guesses an attacker needs to crack this token in isolation.
    ///
    /// Populated by ``Estimator/estimate(_:)``; defaults to `1` before estimation.
    public var guesses: Double = 1

    /// Base-2 logarithm of ``guesses``, populated alongside it by ``Estimator/estimate(_:)``.
    public var guessesLog2: Double = 0

    /// Creates a new match.
    ///
    /// - Parameters:
    ///   - pattern: The pattern type and its associated metadata.
    ///   - i: Start index in the password (inclusive).
    ///   - j: End index in the password (inclusive).
    ///   - token: The raw matched substring.
    public init(pattern: MatchPattern, i: Int, j: Int, token: String) {
        self.pattern = pattern
        self.i = i
        self.j = j
        self.token = token
    }
}
