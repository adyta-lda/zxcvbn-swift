// Models/ZxcvbnResult.swift
import Foundation

// MARK: - CrackTimes

/// Estimated time-to-crack expressed as a `TimeInterval` (seconds) for four
/// representative attack scenarios.
///
/// The scenarios differ in the assumed attacker's hardware and access to the
/// password hash:
///
/// | Scenario           | Rate            | Typical context                           |
/// |--------------------|-----------------|-------------------------------------------|
/// | `onlineThrottled`  | 100 / hour      | Login form with rate-limiting             |
/// | `onlineUnthrottled`| 10 / second     | Login form without rate-limiting          |
/// | `offlineSlowHash`  | 10 000 / second | Leaked bcrypt / scrypt / PBKDF2 hash      |
/// | `offlineFastHash`  | 10¹⁰ / second   | Leaked raw MD5 / SHA-1 hash, modern GPU   |
public struct CrackTimes {
    /// Seconds to crack against a rate-limited online service (100 guesses / hour).
    public let onlineThrottled: TimeInterval

    /// Seconds to crack against an unthrottled online service (10 guesses / second).
    public let onlineUnthrottled: TimeInterval

    /// Seconds to crack an offline slow hash such as bcrypt or PBKDF2 (10 000 guesses / second).
    public let offlineSlowHash: TimeInterval

    /// Seconds to crack an offline fast hash such as MD5 or SHA-1 on modern GPU hardware
    /// (10¹⁰ guesses / second).
    public let offlineFastHash: TimeInterval
}

// MARK: - CrackTimesDisplay

/// Human-readable string equivalents of ``CrackTimes``, suitable for display in a UI.
///
/// Each property contains a natural-language duration such as `"less than a second"`,
/// `"3 hours"`, or `"centuries"`.
public struct CrackTimesDisplay {
    /// Display string for the throttled online scenario.
    public let onlineThrottled: String

    /// Display string for the unthrottled online scenario.
    public let onlineUnthrottled: String

    /// Display string for the offline slow-hash scenario.
    public let offlineSlowHash: String

    /// Display string for the offline fast-hash scenario.
    public let offlineFastHash: String
}

// MARK: - ZxcvbnResult

/// The complete strength-evaluation result returned by ``Zxcvbn/evaluate(_:userInputs:)``.
///
/// ### Typical usage
/// ```swift
/// let result = Zxcvbn.shared.evaluate("correct horse battery staple")
///
/// // Gate sign-up on minimum strength
/// guard result.score >= 3 else {
///     showError(result.feedback.warning ?? "Password is too weak.")
///     return
/// }
///
/// // Show crack time in UI
/// label.text = "Time to crack: \(result.crackTimesDisplay.offlineSlowHash)"
/// ```
public struct ZxcvbnResult {
    /// Strength score from `0` (very weak) to `4` (very strong).
    ///
    /// | Score | Meaning      | Minimum guesses |
    /// |-------|-------------|-----------------|
    /// | 0     | Very weak   | —               |
    /// | 1     | Weak        | 10³             |
    /// | 2     | Fair        | 10⁶             |
    /// | 3     | Strong      | 10⁸             |
    /// | 4     | Very strong | 10¹⁰            |
    public let score: Int

    /// Total estimated guesses to crack the full password.
    ///
    /// Computed by multiplying the per-match guesses across the optimal
    /// (minimum-guesses) match sequence found by the dynamic-programming scorer.
    public let guesses: Double

    /// Base-2 logarithm of ``guesses``.
    ///
    /// Useful for logarithmic strength bars: `guessesLog2 / 40` maps roughly
    /// onto a 0–1 continuous strength scale.
    public let guessesLog2: Double

    /// Raw crack-time estimates in seconds for four attack scenarios.
    ///
    /// Use ``crackTimesDisplay`` for UI text; use this property when you need
    /// to apply your own formatting or thresholds.
    public let crackTimes: CrackTimes

    /// Human-readable crack-time strings, ready for display.
    public let crackTimesDisplay: CrackTimesDisplay

    /// Actionable feedback explaining why the password is weak and how to improve it.
    ///
    /// Both ``Feedback/warning`` and ``Feedback/suggestions`` are empty for
    /// passwords that score 3 or 4.
    public let feedback: Feedback

    /// The ordered sequence of non-overlapping ``Match`` values that together
    /// cover the entire password and minimise the total guesses estimate.
    ///
    /// Useful for debugging, visualisation, or building custom strength indicators
    /// that highlight which part of the password is the weakest.
    public let sequence: [Match]

    /// Wall-clock time taken to evaluate the password, in seconds.
    ///
    /// Typically < 5 ms for passwords up to ~50 characters with the bundled dictionaries.
    public let calcTime: TimeInterval
}
