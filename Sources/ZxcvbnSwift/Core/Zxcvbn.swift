// Core/Zxcvbn.swift
import Foundation

/// Main entry point for password strength evaluation.
///
/// ### Basic usage
/// ```swift
/// let result = Zxcvbn.shared.evaluate("correct horse battery staple")
/// print(result.score)               // 3
/// print(result.crackTimesDisplay.offlineSlowHash)  // "centuries"
/// print(result.feedback.warning ?? "No warning")
/// ```
///
/// ### Custom dictionaries
/// ```swift
/// let config = Zxcvbn.Configuration(
///     dictionaryBundle: Bundle(for: MyClass.self)   // your bundle
/// )
/// let zxcvbn = Zxcvbn(configuration: config)
/// let result = zxcvbn.evaluate("myP@ssw0rd", userInputs: ["alice", "acme"])
/// ```
public final class Zxcvbn {

    // MARK: - Configuration

    public struct Configuration {
        /// Bundle to search for dictionary JSON files **first**.
        /// Falls back to the ZxcvbnSwift module bundle automatically.
        /// Drop replacement JSON files here to override the built-in word lists.
        public var dictionaryBundle: Bundle?

        /// Additional dictionary names (beyond the defaults) to load.
        public var extraDictionaryNames: [String]

        public init(
            dictionaryBundle: Bundle? = nil,
            extraDictionaryNames: [String] = []
        ) {
            self.dictionaryBundle = dictionaryBundle
            self.extraDictionaryNames = extraDictionaryNames
        }
    }

    // MARK: - Shared instance (default configuration)

    public static let shared = Zxcvbn()

    // MARK: - Internal components

    private let loader: DictionaryLoader
    private let spatialMatcher: SpatialMatcher
    private let repeatMatcher: RepeatMatcher
    private let sequenceMatcher: SequenceMatcher
    private let dateMatcher: DateMatcher

    // MARK: - Init

    public init(configuration: Configuration = Configuration()) {
        loader = DictionaryLoader(
            primaryBundle: configuration.dictionaryBundle
        )
        loader.preload(extraNames: configuration.extraDictionaryNames)

        spatialMatcher    = SpatialMatcher(loader: loader)
        repeatMatcher     = RepeatMatcher()
        sequenceMatcher   = SequenceMatcher()
        dateMatcher       = DateMatcher()
    }

    // MARK: - Evaluate

    /// Evaluates the strength of `password`.
    ///
    /// - Parameters:
    ///   - password:   The password string to evaluate.
    ///   - userInputs: Additional context-specific words to penalise
    ///                 (e.g. username, app name, email). These are injected
    ///                 as a temporary ranked dictionary for this call only.
    /// - Returns: A `ZxcvbnResult` with score, crack times, and feedback.
    public func evaluate(_ password: String, userInputs: [String] = []) -> ZxcvbnResult {
        let start = Date()

        // Build the list of dictionary names to use for this evaluation
        var dictNames = DictionaryLoader.defaultDictionaryNames
        if !userInputs.isEmpty {
            var ranked = RankedDictionary()
            for (i, word) in userInputs.enumerated() {
                ranked[word.lowercased()] = i + 1
            }
            loader.inject(dictionary: ranked, forName: "user_inputs")
            dictNames.append("user_inputs")
        }

        // Build per-call matchers that include user_inputs if present
        let dictMatcher = DictionaryMatcher(loader: loader, dictionaryNames: dictNames)
        let l33tMatch   = L33tMatcher(loader: loader, dictionaryNames: dictNames)

        // Collect all matches
        var allMatches: [Match] = []
        allMatches += dictMatcher.matches(for: password)
        allMatches += l33tMatch.matches(for: password)
        allMatches += spatialMatcher.matches(for: password)
        allMatches += repeatMatcher.matches(for: password)
        allMatches += sequenceMatcher.matches(for: password)
        allMatches += dateMatcher.matches(for: password)

        // Estimate guesses for every match
        allMatches = allMatches.map { match in
            var m = match
            Estimator.estimate(&m)
            return m
        }

        // Find optimal sequence via DP
        let (guesses, sequence) = Scorer.mostGuessableMatchSequence(
            password: password,
            matches: allMatches
        )

        let guessesLog2 = log2(guesses)
        let score       = Scorer.score(guesses: guesses)
        let times       = Scorer.crackTimes(guesses: guesses)
        let display     = Scorer.crackTimesDisplay(times: times)
        let feedback    = FeedbackGenerator.generate(score: score, sequence: sequence)
        let elapsed     = Date().timeIntervalSince(start)

        return ZxcvbnResult(
            score: score,
            guesses: guesses,
            guessesLog2: guessesLog2,
            crackTimes: times,
            crackTimesDisplay: display,
            feedback: feedback,
            sequence: sequence,
            calcTime: elapsed
        )
    }
}
