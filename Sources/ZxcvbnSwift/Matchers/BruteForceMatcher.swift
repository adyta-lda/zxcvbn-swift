// Matchers/BruteForceMatcher.swift
import Foundation

/// Provides a catch-all bruteforce match for the entire password.
///
/// The ``Scorer``'s dynamic-programming algorithm already inserts bruteforce
/// sub-matches to fill any gaps between pattern matches. This matcher exists
/// primarily as a named, explicit representation of the bruteforce fallback
/// so that the result's ``ZxcvbnResult/sequence`` always has at least one entry.
///
/// A bruteforce match assumes a full printable-ASCII charset of 95 characters
/// and estimates guesses as `95^passwordLength`.
public struct BruteForceMatcher {

    // MARK: - Init

    /// Creates a bruteforce matcher.
    public init() {}

    // MARK: - Matching

    /// Returns a single bruteforce match covering the entire `password`.
    ///
    /// Returns an empty array for an empty password.
    ///
    /// - Parameter password: The full password string.
    /// - Returns: A one-element array containing a ``MatchPattern/bruteForce`` match,
    ///   or an empty array if `password` is empty.
    public func matches(for password: String) -> [Match] {
        guard !password.isEmpty else { return [] }
        let g = pow(95.0, Double(password.count))
        var m = Match(pattern: .bruteForce, i: 0, j: password.count - 1, token: password)
        m.guesses     = g
        m.guessesLog2 = log2(g)
        return [m]
    }
}
