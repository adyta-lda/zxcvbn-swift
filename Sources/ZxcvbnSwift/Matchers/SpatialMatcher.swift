// Matchers/SpatialMatcher.swift
import Foundation

/// Detects keyboard spatial patterns — sequences of keys that form a path
/// on the physical keyboard layout.
///
/// ### What it detects
/// - Row-walks on QWERTY: `"qwerty"`, `"asdfgh"`, `"zxcvbn"`.
/// - Diagonal walks: `"qaz"`, `"qazwsx"`.
/// - Multi-turn patterns: `"qweasd"`, `"1qaz2wsx"`.
/// - The same patterns on Dvorak and the numeric keypad.
///
/// ### How it works
/// The matcher loads an adjacency graph (`keyboard_adjacency.json`) that maps
/// each key to its neighbours in six directions. It then scans the password
/// character by character: as long as consecutive characters are adjacent on
/// the graph, the run is extended. Direction changes increment the turn counter.
/// Runs of fewer than 3 characters are discarded.
public struct SpatialMatcher {

    /// The loaded adjacency graphs keyed by layout name.
    ///
    /// Structure: `[graphName: [key: [adjacentKey?]]]`.
    /// `nil` slots represent missing neighbours (edge keys).
    private let graphs: [String: [String: [String?]]]

    // MARK: - Init

    /// Creates a spatial matcher by loading `keyboard_adjacency.json` from
    /// the ZxcvbnSwift module bundle.
    ///
    /// Triggers an `assertionFailure` in debug builds if the resource is missing,
    /// and silently produces an empty matcher in release builds.
    ///
    /// - Parameter loader: Unused; kept for a consistent matcher API signature.
    public init(loader: DictionaryLoader) {
        if let url  = Bundle.module.url(forResource: "keyboard_adjacency", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: [String: [String?]]] {
            self.graphs = json
        } else {
            assertionFailure("ZxcvbnSwift: keyboard_adjacency.json missing from module bundle")
            self.graphs = [:]
        }
    }

    // MARK: - Matching

    /// Returns all spatial matches found within `password`.
    ///
    /// Runs the walk detector independently on each keyboard layout
    /// (QWERTY, Dvorak, keypad) and returns the combined results.
    ///
    /// - Parameter password: The full password string to search.
    /// - Returns: An array of ``Match`` values with ``MatchPattern/spatial(_:)`` patterns.
    public func matches(for password: String) -> [Match] {
        graphs.flatMap { graphName, graph in
            spatialMatches(password: password, graphName: graphName, graph: graph)
        }
    }

    // MARK: - Private helpers

    /// Scans `password` for spatial runs using the given keyboard `graph`.
    ///
    /// For each starting position `i`, extends the run as far as possible
    /// while consecutive characters remain adjacent in `graph`. Records the
    /// number of direction changes (`turns`) and shifted characters.
    ///
    /// Runs shorter than 3 characters are discarded as noise.
    ///
    /// - Parameters:
    ///   - password: The password to scan.
    ///   - graphName: Display name of the layout (e.g. `"qwerty"`).
    ///   - graph: Adjacency map for the layout.
    /// - Returns: Spatial matches found with this layout.
    private func spatialMatches(password: String,
                                graphName: String,
                                graph: [String: [String?]]) -> [Match] {
        var results: [Match] = []
        let chars = Array(password)
        var i = 0

        while i < chars.count - 1 {
            var j             = i + 1
            var lastDirection: Int? = nil
            var turns         = 0
            var shiftedCount  = 0

            while j < chars.count {
                let prevKey = String(chars[j - 1]).lowercased()
                let curKey  = String(chars[j]).lowercased()
                var foundDirection: Int? = nil
                var curShifted = false

                if let adjacents = graph[prevKey] {
                    for (dir, adj) in adjacents.enumerated() {
                        guard let adj else { continue }
                        if adj.contains(curKey) {
                            foundDirection = dir
                            // Treat uppercase letters and symbol-row characters as shifted
                            if chars[j].isUppercase || "~!@#$%^&*()_+{}|:<>?".contains(chars[j]) {
                                curShifted = true
                            }
                            break
                        }
                    }
                }

                if let dir = foundDirection {
                    if curShifted { shiftedCount += 1 }
                    if lastDirection != dir { turns += 1; lastDirection = dir }
                    j += 1
                } else {
                    break
                }
            }

            // Only record runs of 3 or more characters
            if j - i >= 3 {
                let token = String(chars[i..<j])
                let info  = SpatialMatchInfo(graph: graphName,
                                             turns: turns,
                                             shiftedCount: shiftedCount)
                results.append(Match(pattern: .spatial(info), i: i, j: j - 1, token: token))
            }
            i += 1
        }

        return results
    }
}
