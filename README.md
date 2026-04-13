# ZxcvbnSwift

A native Swift port of the [zxcvbn](https://github.com/dropbox/zxcvbn) password strength estimator by Dropbox, packaged as a Swift Package Manager library.

## Features

- Score 0–4 with realistic crack-time estimates
- Seven pattern matchers: dictionary, l33t-speak, keyboard walks, repeats, sequences, dates, bruteforce
- Replaceable JSON dictionaries — swap in larger word lists without touching the library
- `userInputs` support — penalise context-specific words (username, app name, etc.)
- Zero external dependencies

## Installation

### Swift Package Manager

In Xcode: **File → Add Package Dependencies**, enter the repo URL.

Or add to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/your-org/ZxcvbnSwift", from: "1.0.0")
]
```

Then add `"ZxcvbnSwift"` to your target's dependencies.

## Usage

### Basic

```swift
import ZxcvbnSwift

let result = Zxcvbn.shared.evaluate("correct horse battery staple")

print(result.score)                                  // 3  (0=very weak … 4=very strong)
print(result.crackTimesDisplay.offlineSlowHash)      // "centuries"
print(result.crackTimesDisplay.onlineThrottled)      // "centuries"
print(result.feedback.warning ?? "–")                // nil (strong password)
print(result.feedback.suggestions)                   // []
```

### With user-specific context

```swift
let result = Zxcvbn.shared.evaluate(
    "alice2024!",
    userInputs: ["alice", "acme", "adytaphone"]
)
// "alice" is ranked #1 in the ephemeral dictionary → penalised heavily
```

### Custom / larger dictionaries

Drop replacement JSON files into your own SPM target's resources bundle.
Files must have the **same names** as the built-in ones: `passwords.json`,
`english_words.json`, `names.json`.

**JSON format — either:**

```json
["password", "123456", "qwerty"]
```
*(array ordered most-common → least-common)*

```json
{"password": 1, "123456": 2, "qwerty": 3}
```
*(object mapping word → rank)*

**Wire it up:**

```swift
let config = Zxcvbn.Configuration(
    dictionaryBundle: Bundle.module   // your SPM target's bundle
)
let zxcvbn = Zxcvbn(configuration: config)
```

The loader checks your bundle first, then falls back to the built-in bundle.
You can override just one file and let the others fall through.

### Extra dictionaries

```swift
let config = Zxcvbn.Configuration(
    dictionaryBundle: Bundle.module,
    extraDictionaryNames: ["portuguese_words", "company_terms"]
)
let zxcvbn = Zxcvbn(configuration: config)
// portuguese_words.json and company_terms.json must be in Bundle.module
```

## Score interpretation

| Score | Meaning          | Approx. guesses |
|-------|-----------------|-----------------|
| 0     | Very weak        | < 1 000         |
| 1     | Weak             | < 1 M           |
| 2     | Fair             | < 100 M         |
| 3     | Strong           | < 10 B          |
| 4     | Very strong      | ≥ 10 B          |

## Replacing the built-in dictionaries

The full zxcvbn word lists (30k+ entries each) are available at:
<https://github.com/dropbox/zxcvbn/tree/master/data>

They ship as `.txt` files. Convert to JSON array:

```python
import json, pathlib
words = pathlib.Path("us_tv_and_film.txt").read_text().splitlines()
pathlib.Path("english_words.json").write_text(json.dumps(words))
```

Drop the resulting `.json` files into your bundle and point
`Configuration.dictionaryBundle` at it.

## Architecture

```
ZxcvbnSwift/
├── Core/
│   ├── Zxcvbn.swift          Public API — evaluate(_:userInputs:)
│   ├── Scorer.swift           DP optimal sequence + score/crack-time mapping
│   └── Estimator.swift        Per-pattern guesses estimation
├── Matchers/
│   ├── DictionaryMatcher      Ranked word lists (forward + reversed)
│   ├── L33tMatcher            l33tspeak substitution detection
│   ├── SpatialMatcher         Keyboard walk detection (QWERTY, Dvorak, numpad)
│   ├── RepeatMatcher          Repeated char/substring detection
│   ├── SequenceMatcher        Alphabetic/numeric sequences
│   ├── DateMatcher            Date patterns in common formats
│   └── BruteForceMatcher      Catch-all fallback
├── Dictionaries/
│   ├── DictionaryLoader.swift Bundle-aware JSON loader with primary/fallback
│   └── Resources/             Replaceable JSON files
│       ├── passwords.json
│       ├── english_words.json
│       ├── names.json
│       └── keyboard_adjacency.json
└── Models/
    ├── Match.swift            MatchPattern enum + Match struct
    ├── ZxcvbnResult.swift     Result type with score, times, feedback
    └── Feedback.swift         Warning/suggestion generation
```

## License

MIT. Derived from the original zxcvbn by Dropbox (also MIT).
