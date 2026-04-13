// Dictionaries/DictionaryLoader.swift
import Foundation

/// A ranked word list mapping lowercased word → 1-based rank.
///
/// Lower rank = more common. Rank 1 is the most frequently used word.
public typealias RankedDictionary = [String: Int]

// MARK: - DictionaryLoader

/// Loads and caches ranked word-list dictionaries from JSON bundle resources.
///
/// ### Dictionary resolution order
/// 1. **Primary bundle** — checked first, allowing your app to override any
///    built-in dictionary by providing a file with the same name.
/// 2. **Fallback bundle** — the ZxcvbnSwift module bundle, used when the
///    primary bundle does not contain the requested file.
///
/// ### Replacing built-in dictionaries
/// Drop JSON files with the same names as the built-in ones into any `Bundle`
/// you control, then pass that bundle as `primaryBundle` when constructing
/// ``DictionaryLoader`` (or via ``Zxcvbn/Configuration-swift.struct``):
///
/// ```swift
/// let config = Zxcvbn.Configuration(
///     dictionaryBundle: Bundle.module  // your SPM target's bundle
/// )
/// let zxcvbn = Zxcvbn(configuration: config)
/// ```
///
/// ### JSON format
/// Each JSON file must be **either**:
/// - An **array** of strings ordered most-common → least-common:
///   ```json
///   ["password", "123456", "qwerty"]
///   ```
/// - A **dictionary** mapping word → rank:
///   ```json
///   {"password": 1, "123456": 2}
///   ```
public final class DictionaryLoader {

    // MARK: - Well-known dictionary names

    /// Name of the common-passwords dictionary (`passwords.json`).
    public static let passwordsKey    = "passwords"
    /// Name of the English-words dictionary (`english_words.json`).
    public static let englishWordsKey = "english_words"
    /// Name of the names dictionary (`names.json`).
    public static let namesKey        = "names"

    /// The dictionary names loaded by default on every ``Zxcvbn`` instance.
    public static let defaultDictionaryNames: [String] = [
        passwordsKey,
        englishWordsKey,
        namesKey
    ]

    // MARK: - Properties

    private var cache: [String: RankedDictionary] = [:]
    private let primaryBundle: Bundle
    private let fallbackBundle: Bundle

    // MARK: - Init

    /// Creates a loader that resolves dictionaries from the given bundles.
    ///
    /// Both parameters accept `nil`, in which case they both resolve to
    /// `Bundle.module` (the ZxcvbnSwift module bundle). Pass your own bundle
    /// as `primaryBundle` to override one or more built-in word lists.
    ///
    /// - Parameters:
    ///   - primaryBundle: Checked first when loading a dictionary. Pass your
    ///     own bundle here to override built-in word lists. Defaults to the
    ///     module bundle when `nil`.
    ///   - fallbackBundle: Used when `primaryBundle` does not contain the
    ///     requested file. Defaults to the module bundle when `nil`.
    public init(
        primaryBundle: Bundle? = nil,
        fallbackBundle: Bundle? = nil
    ) {
        let moduleBundle    = Bundle.module
        let resolved        = fallbackBundle ?? moduleBundle
        self.fallbackBundle = resolved
        self.primaryBundle  = primaryBundle ?? resolved
    }

    // MARK: - Public API

    /// Returns the ranked dictionary for the given name, loading and caching
    /// it from disk on the first access.
    ///
    /// Returns an empty dictionary if the file is not found in either bundle
    /// or cannot be parsed.
    ///
    /// - Parameter name: The dictionary name, without the `.json` extension
    ///   (e.g. `"passwords"`, `"english_words"`).
    /// - Returns: A ``RankedDictionary`` mapping lowercased word → 1-based rank.
    public func dictionary(named name: String) -> RankedDictionary {
        if let cached = cache[name] { return cached }
        let dict = load(name: name)
        cache[name] = dict
        return dict
    }

    /// Eagerly loads and caches all default dictionaries plus any extra names
    /// you provide.
    ///
    /// Call this once at startup (e.g. in `application(_:didFinishLaunchingWithOptions:)`)
    /// to move the I/O cost off the first `evaluate` call.
    ///
    /// - Parameter extraNames: Additional dictionary names to preload beyond
    ///   ``defaultDictionaryNames``.
    public func preload(extraNames: [String] = []) {
        (Self.defaultDictionaryNames + extraNames).forEach { _ = dictionary(named: $0) }
    }

    /// Injects a pre-built ``RankedDictionary`` directly into the cache under
    /// the given name.
    ///
    /// Use this to supply runtime-generated lists (e.g. the current user's
    /// name and email) without writing a JSON file. The injected dictionary
    /// takes precedence over any previously cached or on-disk version with
    /// the same name.
    ///
    /// - Parameters:
    ///   - dictionary: The word-rank mapping to inject.
    ///   - name: The key under which the dictionary will be stored and looked up.
    public func inject(dictionary: RankedDictionary, forName name: String) {
        cache[name] = dictionary
    }

    // MARK: - Private helpers

    /// Loads a dictionary from disk, trying the primary bundle first and
    /// falling back to the module bundle.
    private func load(name: String) -> RankedDictionary {
        if let url = primaryBundle.url(forResource: name, withExtension: "json"),
           let dict = parse(url: url, name: name) {
            return dict
        }
        if primaryBundle != fallbackBundle,
           let url = fallbackBundle.url(forResource: name, withExtension: "json"),
           let dict = parse(url: url, name: name) {
            return dict
        }
        return [:]
    }

    /// Parses a JSON file at `url` into a ``RankedDictionary``.
    ///
    /// Supports both array (`["word", ...]`) and object (`{"word": rank}`) formats.
    /// Returns `nil` if the file cannot be read or parsed.
    private func parse(url: URL, name: String) -> RankedDictionary? {
        guard let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) else { return nil }

        // Format 1: ordered array — index+1 is the rank
        if let array = json as? [String] {
            var dict = RankedDictionary()
            dict.reserveCapacity(array.count)
            for (index, word) in array.enumerated() {
                dict[word.lowercased()] = index + 1
            }
            return dict
        }

        // Format 2: explicit word → rank mapping
        if let object = json as? [String: Int] {
            var dict = RankedDictionary()
            dict.reserveCapacity(object.count)
            for (word, rank) in object {
                dict[word.lowercased()] = rank
            }
            return dict
        }

        return nil
    }
}
