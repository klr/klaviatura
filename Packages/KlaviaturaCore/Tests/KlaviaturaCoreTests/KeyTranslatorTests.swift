import Carbon
import Testing

@testable import KlaviaturaCore

/// Reads layouts installed with macOS, whether or not they are enabled on this Mac.
@MainActor
func installedSource(_ id: String) throws -> InputSource {
    try #require(InputSourceStore.installedSources(includingDisabled: true).first { $0.id == id })
}

@MainActor
struct KeyTranslatorTests {
    /// The four character rows as drawn on an ISO keyboard, one string per row.
    private func rows(_ id: String, _ modifiers: KeyModifiers = [], shape: KeyboardShape = .iso) throws
        -> [String]
    {
        let source = try installedSource(id)
        let translator = try #require(KeyTranslator(source: source))
        let keys = PhysicalKeyboard(shape: shape).keys.filter { $0.role == .character }
        return (0..<4).map { row in
            keys.filter { Int($0.y) == row }
                .map { translator.legend(for: $0.keyCode, modifiers: modifiers).text }
                .joined()
        }
    }

    // Expected values are read off the system Keyboard Viewer.
    @Test func swedishMatchesTheSystemViewer() throws {
        let id = "com.apple.keylayout.Swedish-Pro"
        #expect(try rows(id) == ["§1234567890+´", "qwertyuiopå¨", "asdfghjklöä'", "<zxcvbnm,.-"])
        #expect(try rows(id, .shift) == ["°!\"#€%&/()=?`", "QWERTYUIOPÅ^", "ASDFGHJKLÖÄ*", ">ZXCVBNM;:_"])
        #expect(try rows(id, .capsLock) == ["§1234567890+´", "QWERTYUIOPÅ¨", "ASDFGHJKLÖÄ'", "<ZXCVBNM,.-"])
    }

    @Test func ukrainianMatchesTheSystemViewer() throws {
        let id = "com.apple.keylayout.Ukrainian-PC"
        #expect(try rows(id) == ["\\1234567890-=", "йцукенгшщзхї", "фівапролджєʼ", "ґячсмитьбю."])
        #expect(try rows(id, .shift) == ["/!\"№;%:?*()_+", "ЙЦУКЕНГШЩЗХЇ", "ФІВАПРОЛДЖЄ₴", "ҐЯЧСМИТЬБЮ,"])
        #expect(try rows(id, .capsLock) == ["'1234567890-=", "ЙЦУКЕНГШЩЗХЇ", "ФІВАПРОЛДЖЄ\\", "ҐЯЧСМИТЬБЮ."])
    }

    @Test(arguments: ["com.apple.keylayout.US", "com.apple.keylayout.ABC"])
    func usEnglishMatchesTheStandardLayout(id: String) throws {
        #expect(
            try rows(id, shape: .ansi) == ["`1234567890-=", "qwertyuiop[]\\", "asdfghjkl;'", "zxcvbnm,./"])
        #expect(
            try rows(id, .shift, shape: .ansi) == [
                "~!@#$%^&*()_+", "QWERTYUIOP{}|", "ASDFGHJKL:\"", "ZXCVBNM<>?",
            ])
        #expect(
            try rows(id, .capsLock, shape: .ansi) == [
                "`1234567890-=", "QWERTYUIOP[]\\", "ASDFGHJKL;'", "ZXCVBNM,./",
            ])
    }

    @Test func marksGetACircleWhereTheFontHasNone() {
        #expect(KeyLegend(text: "\u{64E}").label == "\u{25CC}\u{64E}")
        #expect(KeyLegend(text: "\u{5BF}").label == "\u{25CC}\u{5BF}")
        #expect(KeyLegend(text: "\u{E31}").label == "\u{E31}")
        #expect(KeyLegend(text: "ש").label == "ש")
        #expect(KeyLegend.empty.label.isEmpty)
    }

    @Test func deadKeysAreMarked() throws {
        let translator = try #require(
            KeyTranslator(source: installedSource("com.apple.keylayout.Swedish-Pro")))
        #expect(translator.legend(for: UInt16(kVK_ANSI_RightBracket)) == KeyLegend(text: "¨", isDead: true))
        #expect(translator.legend(for: UInt16(kVK_ANSI_Equal)) == KeyLegend(text: "´", isDead: true))
        #expect(!translator.legend(for: UInt16(kVK_ANSI_A)).isDead)
    }
}
