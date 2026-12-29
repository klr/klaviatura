import Testing

@testable import KlaviaturaCore

/// These use the dictionaries that ship with macOS, so they check languages and shape rather
/// than exact rankings.
@MainActor
@Suite(.serialized)
struct SuggestionEngineTests {
    let engine = SuggestionEngine()

    /// Asks again until the answer is complete, for up to five seconds. macOS loads the words of
    /// a language after they are first asked for, and until then it only knows a few.
    func words(
        for text: String, language: String, until isComplete: ([String]) -> Bool
    ) async throws -> [String] {
        var words: [String] = []
        for _ in 0..<50 {
            words = await engine.suggestions(for: TypedText(text), language: language).map(\.text)
            if isComplete(words) { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        return words
    }

    @Test func swedishMatchesTheSystemViewer() async throws {
        let expected = ["suggestion", "suggestionens", "suggestionen", "suggestioners", "suggestionernas"]
        let words = try await words(for: "suggestion", language: "sv") { $0 == expected }
        #expect(words == expected)
    }

    @Test func swedishStaysSwedish() async throws {
        let words = try await words(for: "jag vill ha en kopp kaf", language: "sv") {
            $0.count == SuggestionEngine.limit
        }
        #expect(words.first == "kaf")
        #expect(words.contains("kaffekoppen") || words.contains("kaffe"))
        #expect(!words.contains("kaffebønner"))
    }

    @Test func ukrainianStaysUkrainian() async throws {
        let words = try await words(for: "я хочу каву з мол", language: "uk") {
            $0.count == SuggestionEngine.limit
        }
        #expect(words.count == SuggestionEngine.limit)
        #expect(!words.contains { $0.contains(/[ыэъё]/) })
    }

    @Test func ukrainianPredictsTheNextWord() async throws {
        _ = try await words(for: "добрий ", language: "uk") { $0.contains("день") }
        let suggestions = await engine.suggestions(for: TypedText("добрий "), language: "uk")
        #expect(suggestions.contains { $0.text == "день" })
        #expect(suggestions.allSatisfy { $0.replacing.isEmpty && !$0.isTypedWord })
    }

    @Test func misspellingsGetCorrected() async throws {
        let words = try await words(for: "прівіт", language: "uk") { $0.contains("привіт") }
        #expect(words.first == "прівіт")
        #expect(words.contains("привіт"))
    }

    @Test func usEnglishUsesAmericanSpelling() async throws {
        let words = try await words(for: "my favorite colo", language: "en") { $0.contains("color") }
        #expect(words.contains("color"))
        #expect(!words.contains("colour"))
    }

    @Test func spaceIsRemovedBeforePunctuationOnly() {
        #expect(engine.removesSpace(after: "привіт", before: ",", language: "uk"))
        #expect(engine.removesSpace(after: "hej", before: ".", language: "sv"))
        #expect(!engine.removesSpace(after: "hej", before: "d", language: "sv"))
        #expect(engine.removesSpace(after: "مرحبا", before: "،", language: "ar"))
        #expect(!engine.removesSpace(after: "مرحبا", before: "ا", language: "ar"))
    }

    @Test func unknownLanguagesAndEmptyTextGiveNothing() async {
        #expect(await engine.suggestions(for: TypedText("hello"), language: "xx").isEmpty)
        #expect(await engine.suggestions(for: TypedText(""), language: "uk").isEmpty)
    }
}
