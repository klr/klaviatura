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
    /// Letters, digits and the apostrophes used inside words ("п'ять", "don’t").
    var isWordCharacter: Bool {
        isLetter || isNumber || "'’ʼ".contains(self)
    }
}

/// The keystrokes that turn typed text into a suggestion: delete a little, then type the rest.
public struct TextReplacement: Hashable, Sendable {
    public let deleteCount: Int
    public let insertion: String

    public init(from typed: String, to replacement: String) {
        let shared = zip(typed, replacement).prefix { $0 == $1 }.count
        deleteCount = typed.count - shared
        insertion = String(replacement.dropFirst(shared))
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
        text = String(text.dropLast(count))
    }

    /// Whether text read from an app already includes the latest keys. Apps take a moment to
    /// act on a key, so a read right after one can be a step behind.
    public func isReflected(in appText: String) -> Bool {
        let recent = text.suffix(32)
        return Self.normalized(appText).hasSuffix(Self.normalized(String(recent)))
    }

    /// Takes over the app's text, for when it changed something by itself, such as autocorrect.
    public mutating func resync(to appText: String) {
        text = String(appText.suffix(Self.limit))
    }

    /// Web pages often use non-breaking spaces where a normal one was typed.
    private static func normalized(_ text: String) -> String {
        text.replacing("\u{A0}", with: " ")
    }

    /// Call when the insertion point may have moved, since the text before it is then unknown.
    public mutating func reset() {
        text = ""
    }
}
