import Carbon
import Foundation

/// A keyboard input source as macOS describes it: "Swedish", "Ukrainian", "U.S." and so on.
public struct InputSource: Identifiable, Hashable, Sendable {
    /// The system identifier, for example `com.apple.keylayout.Ukrainian-PC`.
    public let id: String
    /// The name shown in System Settings, already localized by macOS.
    public let name: String
    /// Languages this source can write, most relevant first.
    public let languages: [String]
    /// The short label macOS draws in its own input menu, for example "УК".
    public let systemBadge: String?
    /// Whether this turns several keys into one character, like the ones for Japanese and Chinese.
    public let isInputMethod: Bool
    /// Compiled key data (`uchr`). `nil` for input methods typed with an ordinary Latin layout.
    /// `InputSourceStore` fills it in for the one in use.
    public internal(set) var layoutData: Data?

    public init(
        id: String,
        name: String,
        languages: [String],
        systemBadge: String? = nil,
        isInputMethod: Bool = false,
        layoutData: Data? = nil
    ) {
        self.id = id
        self.name = name
        self.languages = languages
        self.systemBadge = systemBadge
        self.isInputMethod = isInputMethod
        self.layoutData = layoutData
    }

    // An input method can change the layout it is typed with, so the identifier is not enough.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.name == rhs.name && lhs.layoutData == rhs.layoutData
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    public var profile: LanguageProfile {
        LanguageProfile.profile(for: self)
    }
}

extension InputSource {
    init?(_ source: TISInputSource) {
        guard let id: String = source.property(kTISPropertyInputSourceID) else { return nil }
        self.init(
            id: id,
            name: source.property(kTISPropertyLocalizedName) ?? id,
            languages: source.property(kTISPropertyInputSourceLanguages) ?? [],
            systemBadge: Self.systemBadge(of: source),
            isInputMethod: source.property(kTISPropertyInputSourceType)
                != kTISTypeKeyboardLayout as String,
            layoutData: source.property(kTISPropertyUnicodeKeyLayoutData)
                ?? InputMethodLayout.data(for: id)
        )
    }

    /// Reads the label the system input menu uses. The key is private, so it is looked up at
    /// runtime; if a future macOS drops it, `LanguageProfile` falls back to the language code.
    private static func systemBadge(of source: TISInputSource) -> String? {
        guard let key = iconLabelsKey else { return nil }
        let labels: [String: Any]? = source.property(key as CFString)
        return labels?["Primary"] as? String
    }

    private static let iconLabelsKey: String? = {
        guard let symbol = dlsym(dlopen(nil, RTLD_NOW), "kTISPropertyInputSourceIconLabels") else {
            return nil
        }
        return symbol.assumingMemoryBound(to: CFString?.self).pointee as String?
    }()
}

extension TISInputSource {
    func property<Value>(_ key: CFString) -> Value? {
        guard let pointer = TISGetInputSourceProperty(self, key) else { return nil }
        return Unmanaged<AnyObject>.fromOpaque(pointer).takeUnretainedValue() as? Value
    }
}
