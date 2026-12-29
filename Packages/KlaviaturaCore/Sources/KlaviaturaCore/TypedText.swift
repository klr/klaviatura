import Foundation

/// The text just before the insertion point, split into what suggestions need.
public struct TypedText: Hashable, Sendable {
    public let text: String
    /// The unfinished word at the end, or empty after a space or punctuation.
    public let partialWord: String

    public init(_ text: String) {
        self.text = text
        let boundary = text.lastIndex { !$0.isWordCharacter }
        var word = boundary.map { text[text.index(after: $0)...] } ?? text[...]
        // A quote before a word is punctuation, while one inside it belongs to the word.
        while let first = word.first, !first.isLetter, !first.isNumber {
            word = word.dropFirst()
        }
        self.partialWord = String(word)
    }
}

extension Character {
    /// Letters, digits and the marks used inside words: apostrophes ("п'ять", "don’t") and the
    /// Hebrew geresh and gershayim.
    var isWordCharacter: Bool {
        isLetter || isNumber || "'’ʼ\u{5F3}\u{5F4}".contains(self)
    }
}

extension String {
    /// Removes what one press of the delete key does. That is not always a whole character: in
    /// Hindi, Arabic, Hebrew and Thai, the vowel signs and marks on a letter go one by one.
    mutating func deleteBackward() {
        guard let last = unicodeScalars.last else { return }
        // The range macOS uses, from Hebrew on, and the invisible non-joiner in Persian words.
        if (0x0530..<0x1950).contains(last.value) || last.value == 0x200C {
            unicodeScalars.removeLast()
        } else {
            removeLast()
        }
    }
}

/// The keystrokes that turn typed text into a suggestion: delete a little, then type the rest.
public struct TextReplacement: Hashable, Sendable {
    /// How many times to press the delete key.
    public let deleteCount: Int
    public let insertion: String

    public init(from typed: String, to replacement: String) {
        var kept = typed
        var deleteCount = 0
        while !replacement.unicodeScalars.starts(with: kept.unicodeScalars) {
            kept.deleteBackward()
            deleteCount += 1
        }
        self.deleteCount = deleteCount
        insertion = String(replacement.unicodeScalars.dropFirst(kept.unicodeScalars.count))
    }
}

/// Follows what is being typed, for apps that do not share their text through Accessibility.
public struct TypingBuffer: Sendable {
    public private(set) var text = ""
    private static let limit = 200

    public init() {}

    public mutating func insert(_ string: String) {
        text = String((text + string).suffix(Self.limit))
    }

    public mutating func deleteBackward(_ count: Int = 1) {
        for _ in 0..<count { text.deleteBackward() }
    }

    /// Whether text read from an app already includes the latest keys. Apps take a moment to
    /// act on a key, so a read right after one can be a step behind.
    public func isReflected(in appText: String) -> Bool {
        // Not by character, because the first key typed can add a mark to a letter before it.
        let recent = Self.normalized(String(text.suffix(32)))
        return Self.normalized(appText).reversed().starts(with: recent.reversed())
    }

    /// Takes over the app's text, for when it changed something by itself, such as autocorrect.
    public mutating func resync(to appText: String) {
        text = String(appText.suffix(Self.limit))
    }

    /// Web pages often use non-breaking spaces where a normal one was typed.
    private static func normalized(_ text: String) -> String.UnicodeScalarView {
        text.replacing("\u{A0}", with: " ").precomposedStringWithCanonicalMapping.unicodeScalars
    }

    /// Call when the insertion point may have moved, since the text before it is then unknown.
    public mutating func reset() {
        text = ""
    }
}
