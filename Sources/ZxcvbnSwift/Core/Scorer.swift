// Core/Scorer.swift
import Foundation

/// Computes the minimum-guesses match sequence via dynamic programming,
/// then maps guesses to score 0-4 and crack time estimates.
public enum Scorer {

    // MARK: - Score thresholds (guesses)

    static let score1: Double = 1_000
    static let score2: Double = 1_000_000
    static let score3: Double = 100_000_000

    // MARK: - Attack scenarios (guesses/second)

    static let onlineThrottledGPS:   Double = 100.0 / 3_600
    static let onlineUnthrottledGPS: Double = 10
    static let offlineSlowHashGPS:   Double = 1e4
    static let offlineFastHashGPS:   Double = 1e10

    // MARK: - Optimal sequence (dynamic programming)

    /// Finds the sequence of matches covering the whole password with minimum total guesses.
    ///
    /// Algorithm mirrors the zxcvbn reference implementation.
    /// optimal[k] = best (min guesses) solution covering password[0..<k].
    /// For each k we try:
    ///   1. Every pattern match ending at k-1, chaining from optimal[m.i].
    ///   2. A bruteforce match covering chars[i...k-1] for every reachable i,
    ///      chaining from optimal[i]. This correctly fills mid-password gaps
    ///      because the BF match carries the right .i for reconstruction.
    public static func mostGuessableMatchSequence(
        password: String,
        matches: [Match]
    ) -> (guesses: Double, sequence: [Match]) {
        let n = password.count
        guard n > 0 else { return (1, []) }

        let chars = Array(password)

        // Group pattern matches by end index j (0-based), bounds-checked.
        var matchesByJ = [[Match]](repeating: [], count: n)
        for m in matches where m.i >= 0 && m.j >= m.i && m.j < n {
            matchesByJ[m.j].append(m)
        }

        struct Node {
            var match: Match?
            var totalGuesses: Double
        }
        // optimal[0] = empty prefix, costs 1 guess.
        // All other nodes start at .infinity so any real value wins.
        var optimal = [Node](repeating: Node(match: nil, totalGuesses: Double.infinity), count: n + 1)
        optimal[0].totalGuesses = 1

        // Makes a bruteforce match for the inclusive range chars[i...j].
        func makeBF(i: Int, j: Int) -> Match {
            let token = String(chars[i...j])
            let g     = pow(95.0, Double(j - i + 1))
            var m     = Match(pattern: .bruteForce, i: i, j: j, token: token)
            m.guesses     = g
            m.guessesLog2 = log2(g)
            return m
        }

        for k in 0..<n {
            // 1. Pattern matches ending at position k (j == k, 0-based).
            for var m in matchesByJ[k] {
                Estimator.estimate(&m)
                let prev = optimal[m.i].totalGuesses
                guard prev < Double.infinity else { continue }
                let total = prev * m.guesses
                if total < optimal[k + 1].totalGuesses {
                    optimal[k + 1] = Node(match: m, totalGuesses: total)
                }
            }

            // 2. Bruteforce gap from every reachable prior position i.
            for i in 0...k {
                let prev = optimal[i].totalGuesses
                guard prev < Double.infinity else { continue }
                let bf    = makeBF(i: i, j: k)
                let total = prev * bf.guesses
                if total < optimal[k + 1].totalGuesses {
                    optimal[k + 1] = Node(match: bf, totalGuesses: total)
                }
            }
        }

        // Walk back from optimal[n] to reconstruct the winning sequence.
        var sequence: [Match] = []
        var k = n
        while k > 0 {
            guard let m = optimal[k].match else { break }
            sequence.append(m)
            k = m.i
        }
        sequence.reverse()

        return (max(optimal[n].totalGuesses, 1), sequence)
    }

    // MARK: - Score (0-4)

    public static func score(guesses: Double) -> Int {
        if guesses < score1       { return 0 }
        if guesses < score2       { return 1 }
        if guesses < score3       { return 2 }
        if guesses < score3 * 100 { return 3 }
        return 4
    }

    // MARK: - Crack times

    public static func crackTimes(guesses: Double) -> CrackTimes {
        CrackTimes(
            onlineThrottled:   guesses / onlineThrottledGPS,
            onlineUnthrottled: guesses / onlineUnthrottledGPS,
            offlineSlowHash:   guesses / offlineSlowHashGPS,
            offlineFastHash:   guesses / offlineFastHashGPS
        )
    }

    public static func crackTimesDisplay(times: CrackTimes) -> CrackTimesDisplay {
        CrackTimesDisplay(
            onlineThrottled:   displayTime(times.onlineThrottled),
            onlineUnthrottled: displayTime(times.onlineUnthrottled),
            offlineSlowHash:   displayTime(times.offlineSlowHash),
            offlineFastHash:   displayTime(times.offlineFastHash)
        )
    }

    // MARK: - Human-readable time

    static func displayTime(_ seconds: TimeInterval) -> String {
        let minute: Double = 60
        let hour:   Double = 3_600
        let day:    Double = 86_400
        let month:  Double = 2_592_000
        let year:   Double = 31_536_000
        let century         = year * 100

        switch seconds {
        case ..<1:
            return "less than a second"
        case 1..<minute:
            let s = Int(seconds); return "\(s) second\(s == 1 ? "" : "s")"
        case minute..<hour:
            let m = Int(seconds / minute); return "\(m) minute\(m == 1 ? "" : "s")"
        case hour..<day:
            let h = Int(seconds / hour); return "\(h) hour\(h == 1 ? "" : "s")"
        case day..<month:
            let d = Int(seconds / day); return "\(d) day\(d == 1 ? "" : "s")"
        case month..<year:
            let mo = Int(seconds / month); return "\(mo) month\(mo == 1 ? "" : "s")"
        case year..<century:
            let y = Int(seconds / year); return "\(y) year\(y == 1 ? "" : "s")"
        default:
            return "centuries"
        }
    }
}
