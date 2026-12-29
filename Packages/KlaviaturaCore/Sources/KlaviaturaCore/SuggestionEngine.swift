import AppKit

public struct Suggestion: Identifiable, Hashable, Sendable {
    public let text: String
    /// What the suggestion takes the place of. Empty when it predicts the next word.
    public let replacing: String

    public var id: String { text }
    /// While a word is being typed, the first suggestion is that word, unchanged.
    public var isTypedWord: Bool { text == replacing }

    public init(text: String, replacing: String) {
        self.text = text
        self.replacing = replacing
    }
}

/// Word suggestions from macOS, the same source the system Keyboard Viewer uses.
///
/// Left alone, the spell checker guesses the language from the text and often picks a neighbor:
/// Norwegian for Swedish, Russian for Ukrainian. The layout already says which language is being
/// typed, so the engine pins it.
@MainActor
public final class SuggestionEngine {
    public static let limit = 5

    private let checker = NSSpellChecker.shared
    private let documentTag = NSSpellChecker.uniqueSpellDocumentTag()

    public init() {
        checker.automaticallyIdentifiesLanguages = false
    }

    /// The installed dictionary for a language code, or `nil` if macOS has none.
    public func dictionary(for language: String) -> String? {
        let code = language.replacing("-", with: "_")
        let available = checker.availableLanguages
        if available.contains(code) { return code }
        return available.first { $0.hasPrefix(code + "_") }
    }

    /// Loads the dictionary, which takes a second or two the first time.
    public func warmUp(language: String) {
        guard let dictionary = dictionary(for: language) else { return }
        Task { _ = await candidates(for: TypedText("a"), dictionary: dictionary) }
    }

    public func suggestions(for typed: TypedText, language: String) async -> [Suggestion] {
        guard !typed.text.isEmpty, let dictionary = dictionary(for: language) else { return [] }
        let word = typed.partialWord

        var words = await candidates(for: typed, dictionary: dictionary)
        if !word.isEmpty {
            words.insert(word, at: 0)
            if Set(words).count < Self.limit { words += completions(of: word, dictionary: dictionary) }
            if Set(words).count == 1 { words += corrections(of: word, dictionary: dictionary) }
        }

        var seen: Set<String> = []
        return
            words
            .filter { !$0.isEmpty && seen.insert($0).inserted }
            .prefix(Self.limit)
            .map { Suggestion(text: $0, replacing: word) }
    }

    /// Whether the space added after an accepted suggestion should go when `next` is typed,
    /// as in "word ," becoming "word,".
    public func removesSpace(after word: String, before next: String, language: String) -> Bool {
        // macOS overlooks these, though Arabic and Persian use them just like , ; and ?
        if let mark = next.first, "\u{60C}\u{61B}\u{61F}".contains(mark) { return true }
        return checker.deletesAutospaceBetweenString(
            word + " ", andString: next, language: dictionary(for: language))
    }

    // MARK: - Sources

    private func candidates(for typed: TypedText, dictionary: String) async -> [String] {
        checker.setLanguage(dictionary)
        let text = typed.text as NSString
        let word = typed.partialWord as NSString
        let wordRange = NSRange(location: text.length - word.length, length: word.length)

        // Asking for more than spelling capitalizes the first word of a sentence. That is right
        // for a predicted word, but would change the case of one already being typed.
        let types =
            word.length == 0
            ? NSTextCheckingAllTypes : NSTextCheckingResult.CheckingType.spelling.rawValue

        return await withCheckedContinuation { continuation in
            // The spell server occasionally never answers. Don't let that hold up later requests.
            let answer = PendingAnswer(continuation, timeout: .seconds(3))
            checker.requestCandidates(
                forSelectedRange: NSRange(location: text.length, length: 0),
                in: typed.text,
                types: types,
                options: [.orthography: NSOrthography.defaultOrthography(forLanguage: dictionary)],
                inSpellDocumentWithTag: documentTag
            ) { @Sendable _, results in
                // Skip anything that would rewrite more than the current word.
                let words =
                    results
                    .filter { $0.range == wordRange || wordRange.length == 0 }
                    .compactMap { $0.replacementString?.trimmingCharacters(in: .whitespaces) }
                Task { @MainActor in answer.resume(returning: words) }
            }
        }
    }

    private func completions(of word: String, dictionary: String) -> [String] {
        checker.completions(
            forPartialWordRange: NSRange(location: 0, length: word.utf16.count),
            in: word, language: dictionary, inSpellDocumentWithTag: documentTag
        ) ?? []
    }

    private func corrections(of word: String, dictionary: String) -> [String] {
        checker.guesses(
            forWordRange: NSRange(location: 0, length: word.utf16.count),
            in: word, language: dictionary, inSpellDocumentWithTag: documentTag
        ) ?? []
    }
}

/// Resumes with the first answer, or with nothing once the time is up.
@MainActor
private final class PendingAnswer {
    private var continuation: CheckedContinuation<[String], Never>?
    private var timer: Task<Void, Never>?

    init(_ continuation: CheckedContinuation<[String], Never>, timeout: Duration) {
        self.continuation = continuation
        timer = Task {
            guard (try? await Task.sleep(for: timeout)) != nil else { return }
            resume(returning: [])
        }
    }

    func resume(returning words: [String]) {
        continuation?.resume(returning: words)
        continuation = nil
        timer?.cancel()
        timer = nil
    }
}
