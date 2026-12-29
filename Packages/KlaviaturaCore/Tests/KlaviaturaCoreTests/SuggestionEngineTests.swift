import Testing

@testable import KlaviaturaCore

/// These use the dictionaries that ship with macOS, so they check languages and shape rather
/// than exact rankings.
@MainActor
@Suite(.serialized)
struct SuggestionEngineTests {
    let engine = SuggestionEngine()

    @Test func swedishMatchesTheSystemViewer() async {
        let words = await engine.suggestions(for: TypedText("suggestion"), language: "sv").map(\.text)
        #expect(words == ["suggestion", "suggestionens", "suggestionen", "suggestioners", "suggestionernas"])
    }

    @Test func swedishStaysSwedish() async {
        let words = await engine.suggestions(for: TypedText("jag vill ha en kopp kaf"), language: "sv").map(
            \.text)
        #expect(words.first == "kaf")
        #expect(words.contains("kaffekoppen") || words.contains("kaffe"))
        #expect(!words.contains("kaffebønner"))
    }

    @Test func ukrainianStaysUkrainian() async {
        let words = await engine.suggestions(for: TypedText("я хочу каву з мол"), language: "uk").map(\.text)
        #expect(words.count == SuggestionEngine.limit)
        #expect(!words.contains { $0.contains(/[ыэъё]/) })
    }

    @Test func ukrainianPredictsTheNextWord() async {
        let suggestions = await engine.suggestions(for: TypedText("добрий "), language: "uk")
        #expect(suggestions.contains { $0.text == "день" })
        #expect(suggestions.allSatisfy { $0.replacing.isEmpty && !$0.isTypedWord })
    }

    @Test func misspellingsGetCorrected() async {
        let words = await engine.suggestions(for: TypedText("прівіт"), language: "uk").map(\.text)
        #expect(words.first == "прівіт")
        #expect(words.contains("привіт"))
    }

    @Test func usEnglishUsesAmericanSpelling() async {
        let words = await engine.suggestions(for: TypedText("my favorite colo"), language: "en").map(\.text)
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
