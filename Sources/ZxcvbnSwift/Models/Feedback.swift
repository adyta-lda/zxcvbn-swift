// Models/Feedback.swift

// MARK: - Feedback

/// Actionable user-facing feedback explaining why a password is weak.
///
/// Both properties are empty for passwords that score 3 or 4 — strong passwords
/// do not require improvement suggestions.
public struct Feedback {
    /// A single short sentence describing the primary weakness, or `nil` if the
    /// password is strong enough that no warning is needed.
    ///
    /// Example values:
    /// - `"This is a top-10 common password."`
    /// - `"Straight rows of keys are easy to guess."`
    /// - `"Dates are often easy to guess."`
    public let warning: String?

    /// An ordered list of concrete actions the user can take to improve their password.
    ///
    /// Example values:
    /// - `"Add another word or two. Uncommon words are better."`
    /// - `"Use a longer keyboard pattern with more turns."`
    /// - `"Avoid sequences."`
    public let suggestions: [String]

    /// A feedback value with no warning and no suggestions, suitable for strong passwords.
    public static let empty = Feedback(warning: nil, suggestions: [])
}

// MARK: - FeedbackGenerator

/// Generates a ``Feedback`` value from a scored match sequence.
///
/// The generator inspects the longest non-bruteforce match in the sequence —
/// that match is usually the weakest link — and returns a warning and suggestions
/// tailored to its pattern type.
public enum FeedbackGenerator {

    // MARK: - Public API

    /// Derives ``Feedback`` from a score and the optimal match sequence.
    ///
    /// Returns ``Feedback/empty`` for scores ≥ 3, since strong passwords do not
    /// need improvement guidance.
    ///
    /// - Parameters:
    ///   - score: The overall password score (0–4).
    ///   - sequence: The optimal match sequence produced by the scorer.
    /// - Returns: A ``Feedback`` value with a warning and suggestions, or
    ///   ``Feedback/empty`` if the password is strong.
    public static func generate(score: Int, sequence: [Match]) -> Feedback {
        guard score <= 2 else { return .empty }

        if sequence.isEmpty {
            return Feedback(
                warning: nil,
                suggestions: [
                    "Use a few words, avoid common phrases.",
                    "No need for symbols, digits, or uppercase letters."
                ]
            )
        }

        // Focus on the longest non-bruteforce match: it tends to be the most
        // recognisable (and therefore most crackable) part of the password.
        let longestMatch = sequence
            .filter { if case .bruteForce = $0.pattern { return false }; return true }
            .max(by: { $0.token.count < $1.token.count })

        var warning: String? = nil
        var suggestions: [String] = []

        if let match = longestMatch {
            let (w, s) = feedbackForMatch(match)
            warning = w
            suggestions = s
        }

        // If the entire password is a single token, nudge the user to add more words.
        if sequence.count == 1 {
            suggestions.append("Add another word or two. Uncommon words are better.")
        }

        return Feedback(warning: warning, suggestions: suggestions)
    }

    // MARK: - Per-pattern feedback

    /// Returns a `(warning, suggestions)` tuple appropriate for the given match's pattern.
    ///
    /// - Parameter match: The match whose pattern determines the feedback copy.
    /// - Returns: An optional warning string and an array of suggestion strings.
    // swiftlint:disable:next cyclomatic_complexity function_body_length
    private static func feedbackForMatch(_ match: Match) -> (String?, [String]) {
        switch match.pattern {

        case .dictionary(let info):
            // Reversed dictionary word
            if info.reversed && info.matchedWord.count >= 4 {
                return ("Reversed words aren't much harder to guess.", [])
            }
            // L33t-substituted dictionary word
            if info.l33t {
                return ("Predictable substitutions like '@' for 'a' don't help much.", [])
            }
            // Plain dictionary match — tailor the warning to the specific dictionary
            let warning: String?
            switch info.dictionaryName {
            case "passwords":
                warning = info.rank <= 10
                    ? "This is a top-10 common password."
                    : info.rank <= 100
                        ? "This is a top-100 common password."
                        : "This is a very common password."
            case "english_words":
                warning = "A word by itself is easy to guess."
            case "surnames", "male_names", "female_names":
                warning = "Names and surnames by themselves are easy to guess."
            default:
                warning = "This is similar to a commonly used password."
            }
            return (warning, ["Add more words.", "Avoid common words and names."])

        case .l33t:
            return (
                "Predictable substitutions like '@' for 'a' don't help much.",
                ["Use a longer keyboard pattern with more turns."]
            )

        case .spatial(let info):
            // Straight row-walk vs. multi-turn pattern
            let warning = info.turns == 1
                ? "Straight rows of keys are easy to guess."
                : "Short keyboard patterns are easy to guess."
            return (warning, ["Use a longer keyboard pattern with more turns."])

        case .repeat(let info):
            // Single repeated character vs. repeated substring
            let warning = info.baseToken.count == 1
                ? "Repeats like \"aaa\" are easy to guess."
                : "Repeats like \"abcabc\" are only slightly harder to guess than \"abc\"."
            return (warning, ["Avoid repeated words and characters."])

        case .sequence:
            return (
                "Sequences like \"abc\" or \"6543\" are easy to guess.",
                ["Avoid sequences."]
            )

        case .date:
            return (
                "Dates are often easy to guess.",
                ["Avoid dates and years that are associated with you."]
            )

        case .bruteForce:
            // Bruteforce matches have no meaningful pattern to warn about.
            return (nil, [])
        }
    }
}
