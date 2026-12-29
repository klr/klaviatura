import Foundation

/// Per-language settings that macOS does not provide on its own.
///
/// Characters, key positions and names all come from the system, so most layouts need nothing
/// here. Add an entry to `builtIn` when a layout should use a specific spelling dictionary
/// (American rather than British English, say) or a different menu bar badge.
public struct LanguageProfile: Sendable, Equatable {
    /// Input source identifiers this profile applies to.
    public let inputSourceIDs: Set<String>
    /// Dictionary used for suggestions, in the form `NSSpellChecker` expects.
    public let spellingLanguage: String?
    /// Replaces the system's menu bar label.
    public let badge: String?

    public init(inputSourceIDs: Set<String>, spellingLanguage: String?, badge: String? = nil) {
        self.inputSourceIDs = inputSourceIDs
        self.spellingLanguage = spellingLanguage
        self.badge = badge
    }

    public static let builtIn: [LanguageProfile] = [
        LanguageProfile(
            inputSourceIDs: [
                "com.apple.keylayout.Swedish-Pro",
                "com.apple.keylayout.Swedish",
            ],
            spellingLanguage: "sv"
        ),
        LanguageProfile(
            inputSourceIDs: [
                "com.apple.keylayout.Ukrainian-PC",
                "com.apple.keylayout.Ukrainian",
                "com.apple.keylayout.Ukrainian-QWERTY",
            ],
            spellingLanguage: "uk"
        ),
        // In the macOS dictionaries, plain "en" is American English.
        LanguageProfile(
            inputSourceIDs: [
                "com.apple.keylayout.US",
                "com.apple.keylayout.ABC",
                "com.apple.keylayout.USInternational-PC",
            ],
            spellingLanguage: "en"
        ),
    ]

    /// The matching built-in profile, or one derived from what macOS says about the source.
    public static func profile(for source: InputSource) -> LanguageProfile {
        if let match = builtIn.first(where: { $0.inputSourceIDs.contains(source.id) }) {
            return match
        }
        return LanguageProfile(
            inputSourceIDs: [source.id],
            spellingLanguage: source.languages.first
        )
    }
}

extension InputSource {
    /// Whether the layout types Latin letters. Decides the first-launch defaults and the badge.
    public var isLatin: Bool {
        guard let language = languages.first else { return true }
        return Locale.Language(identifier: language).script?.identifier == "Latn"
    }

    /// The label for the menu bar. Like macOS, uses a plain "A" when this is the only Latin
    /// layout, since there is nothing to tell it apart from.
    public func badge(among sources: [InputSource]) -> String {
        if let badge = profile.badge { return badge }
        if isLatin, sources.count(where: \.isLatin) == 1 { return "A" }
        if let systemBadge, !systemBadge.isEmpty { return systemBadge }
        return (languages.first ?? String(name.prefix(2))).prefix(2).uppercased()
    }
}
