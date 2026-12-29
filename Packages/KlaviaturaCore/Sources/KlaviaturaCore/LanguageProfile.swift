import Carbon
import Foundation

/// Per-language settings that macOS does not provide on its own.
///
/// Characters, key positions, names and languages all come from the system, so most layouts need
/// nothing here. Add an entry to `builtIn` when a layout should use another spelling dictionary
/// than its language suggests, or a different menu bar badge.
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
        // macOS only says "en", which is the American dictionary.
        LanguageProfile(
            inputSourceIDs: [
                "com.apple.keylayout.British",
                "com.apple.keylayout.British-PC",
            ],
            spellingLanguage: "en_GB"
        ),
        // The European dictionary corrects words but does not complete them. The Brazilian one
        // does both, and knows European words such as "autocarro" too.
        LanguageProfile(
            inputSourceIDs: [
                "com.apple.keylayout.Portuguese",
                "com.apple.keylayout.Brazilian-Pro",
                "com.apple.keylayout.Brazilian",
                "com.apple.keylayout.Brazilian-ABNT2",
            ],
            spellingLanguage: "pt_BR"
        ),
    ]

    /// The matching built-in profile, or one derived from what macOS says about the source.
    public static func profile(for source: InputSource) -> LanguageProfile {
        if let match = builtIn.first(where: { $0.inputSourceIDs.contains(source.id) }) {
            return match
        }
        // An input method holds on to a word until it is finished, and most suggest words
        // themselves.
        return LanguageProfile(
            inputSourceIDs: [source.id],
            spellingLanguage: source.isInputMethod ? nil : source.languages.first
        )
    }
}

extension InputSource {
    /// Whether the language is written with Latin letters. Decides the badge.
    public var isLatin: Bool {
        guard let language = languages.first else { return true }
        return Locale.Language(identifier: language).script?.identifier == "Latn"
    }

    public var isRightToLeft: Bool {
        guard let language = languages.first else { return false }
        return Locale.Language(identifier: language).characterDirection == .rightToLeft
    }

    /// Whether the keys show Latin letters. That is not the same as the language using them:
    /// Pinyin writes Chinese with the keys A to Z.
    public var hasLatinKeys: Bool {
        guard isInputMethod else { return isLatin }
        guard let translator = KeyTranslator(source: self) else { return true }
        return translator.legend(for: UInt16(kVK_ANSI_A)).text.allSatisfy(\.isASCII)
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
