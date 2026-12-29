import AppKit
import Testing

@testable import KlaviaturaCore

struct TypedTextTests {
    @Test(arguments: [
        ("jag vill ha kaf", "kaf"),
        ("я хочу каву з мол", "мол"),
        ("добрий ", ""),
        ("Привіт, як", "як"),
        ("Привіт,", ""),
        ("п'ят", "п'ят"),
        ("пʼят", "пʼят"),
        ("he said 'hel", "hel"),
        ("מדינת צה״ל", "צה״ל"),
        ("मुझे चा", "चा"),
        ("من می\u{200C}خو", "می\u{200C}خو"),
        ("", ""),
        ("'", ""),
    ])
    func findsTheUnfinishedWord(text: String, word: String) {
        #expect(TypedText(text).partialWord == word)
    }

    @Test(arguments: [
        ("kaf", "kaffe ", 0, "fe "),
        ("прівіт", "привіт ", 4, "ивіт "),
        ("", "день ", 0, "день "),
        ("Kaf", "kaffe ", 3, "kaffe "),
        ("слово", "слово ", 0, " "),
    ])
    func replacementKeepsWhatIsAlreadyRight(typed: String, target: String, deletes: Int, inserts: String) {
        let replacement = TextReplacement(from: typed, to: target)
        #expect(replacement.deleteCount == deletes)
        #expect(replacement.insertion == inserts)
        #expect(typed.dropLast(replacement.deleteCount) + replacement.insertion == target)
    }

    @Test(arguments: [
        ("चा", "चाय ", 0, "य "),
        ("कि", "की ", 1, "\u{940} "),
        ("กี่", "กา ", 2, "\u{E32} "),
    ])
    func replacementCountsMarksOnLetters(
        typed: String, target: String, deletes: Int, inserts: String
    ) {
        let replacement = TextReplacement(from: typed, to: target)
        #expect(replacement.deleteCount == deletes)
        #expect(Array(replacement.insertion.unicodeScalars) == Array(inserts.unicodeScalars))
    }

    /// Picking a suggestion presses the delete key, so the count has to match what apps do.
    @MainActor
    @Test(arguments: [
        "kaffe", "привіт", "café", "cafe\u{301}", "tiếng", "स्त्री", "क्षेत्र", "น้ำ", "กี่", "مَرْحَبًا",
        "می\u{200C}خواهم", "שָׁלוֹם", "한국어", "👩‍👩‍👧🇸🇪",
    ])
    func deletingMatchesAppKit(word: String) {
        let view = NSTextView(frame: NSRect(x: 0, y: 0, width: 200, height: 50))
        view.string = word
        view.setSelectedRange(NSRange(location: word.utf16.count, length: 0))
        var text = word
        while !text.isEmpty {
            text.deleteBackward()
            view.deleteBackward(nil)
            #expect(Array(text.utf16) == Array(view.string.utf16))
            guard text.utf16.count == view.string.utf16.count else { return }
        }
    }

    @Test func bufferFollowsTyping() {
        var buffer = TypingBuffer()
        buffer.insert("при")
        buffer.insert("к")
        buffer.deleteBackward()
        buffer.insert("віт")
        #expect(buffer.text == "привіт")
        buffer.insert(String(repeating: "а", count: 500))
        #expect(buffer.text.count == 200)
        buffer.reset()
        #expect(buffer.text.isEmpty)
        buffer.deleteBackward()
        #expect(buffer.text.isEmpty)
    }
}

struct TypingBufferSyncTests {
    @Test func noticesWhenTheAppIsBehind() {
        var buffer = TypingBuffer()
        #expect(buffer.isReflected(in: "anything"))
        buffer.insert("прив")
        #expect(!buffer.isReflected(in: "Маріє, при"))
        #expect(buffer.isReflected(in: "Маріє, прив"))
        buffer.insert(" ")
        #expect(buffer.isReflected(in: "Маріє, прив\u{A0}"))
    }

    @Test func recognizesAMarkAddedToAnEarlierLetter() {
        var buffer = TypingBuffer()
        buffer.insert("\u{93E}")
        #expect(buffer.isReflected(in: "मुझे चा"))
        #expect(!buffer.isReflected(in: "मुझे च"))
    }

    @Test func adoptsWhatTheAppChanged() {
        var buffer = TypingBuffer()
        buffer.insert("teh ")
        #expect(!buffer.isReflected(in: "the "))
        buffer.resync(to: "the ")
        buffer.insert("c")
        #expect(buffer.isReflected(in: "the c"))
    }
}

struct LayoutVisibilityTests {
    let swedish = InputSource(id: "sv", name: "Swedish", languages: ["sv"])
    let english = InputSource(id: "us", name: "U.S.", languages: ["en"])
    let ukrainian = InputSource(id: "uk", name: "Ukrainian", languages: ["uk"])

    @Test func showsOnlyNonLatinLayoutsAtFirst() {
        var visibility = LayoutVisibility()
        visibility.applyFirstLaunchDefaults(sources: [swedish, ukrainian], current: swedish)
        #expect(!visibility.isShown(for: swedish))
        #expect(visibility.isShown(for: ukrainian))
    }

    @Test func showsTheCurrentLayoutWhenAllAreLatin() {
        var visibility = LayoutVisibility()
        visibility.applyFirstLaunchDefaults(sources: [swedish, english], current: english)
        #expect(visibility.isShown(for: english))
        #expect(!visibility.isShown(for: swedish))
    }

    /// Pinyin writes Chinese with the keys A to Z, so there is nothing to look up.
    @MainActor
    @Test func inputMethodsGoByTheirKeys() throws {
        let visibility = LayoutVisibility()
        #expect(visibility.isShown(for: try installedSource("com.apple.inputmethod.Korean.2SetKorean")))
        #expect(!visibility.isShown(for: try installedSource("com.apple.inputmethod.SCIM.ITABC")))
    }

    @Test func choicesWin() {
        var visibility = LayoutVisibility()
        visibility.setShown(true, for: swedish)
        visibility.setShown(false, for: ukrainian)
        #expect(visibility.isShown(for: swedish))
        #expect(!visibility.isShown(for: ukrainian))
    }
}
