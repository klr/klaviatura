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

    @Test func choicesWin() {
        var visibility = LayoutVisibility()
        visibility.setShown(true, for: swedish)
        visibility.setShown(false, for: ukrainian)
        #expect(visibility.isShown(for: swedish))
        #expect(!visibility.isShown(for: ukrainian))
    }
}
