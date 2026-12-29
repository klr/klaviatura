import Carbon
import KlaviaturaCore

/// Decides when to ask for suggestions and types the one that is picked.
@MainActor
final class SuggestionController {
    var onChange: (([Suggestion]) -> Void)?

    /// The language being typed, or `nil` when suggestions are off.
    var language: String? {
        didSet { if language != oldValue { startOver() } }
    }

    /// Whether the keyboard is showing. Nothing happens while it is not.
    var isActive = false {
        didSet { if isActive != oldValue { startOver() } }
    }

    private let engine = SuggestionEngine()
    private let reader = FocusedTextReader()
    private let inserter = SuggestionInserter()
    private var buffer = TypingBuffer()
    private var update: Task<Void, Never>?
    /// False from the moment a key is pressed until its suggestions are in. Picking an outdated
    /// one could replace the wrong text.
    private var isCurrent = false
    /// The word last inserted with a space after it, until something else is typed.
    private var wordBeforeAddedSpace: String?

    // MARK: - Typing

    func keyPressed(keyCode: UInt16, text: String, modifiers: KeyModifiers) {
        guard isActive, let language else { return }

        if !modifiers.isDisjoint(with: [.command, .control]) {
            // A shortcut can change anything: undo, paste, select all.
            buffer.reset()
            wordBeforeAddedSpace = nil
            scheduleUpdate()
            return
        }

        switch Int(keyCode) {
        case kVK_Delete:
            buffer.deleteBackward()
        case kVK_Return, kVK_ANSI_KeypadEnter, kVK_Tab, kVK_Escape,
            kVK_LeftArrow, kVK_RightArrow, kVK_UpArrow, kVK_DownArrow,
            kVK_Home, kVK_End, kVK_PageUp, kVK_PageDown, kVK_ForwardDelete:
            buffer.reset()
        default:
            buffer.insert(text)
            removeAddedSpaceIfNeeded(before: text, language: language)
        }
        wordBeforeAddedSpace = nil
        scheduleUpdate()
    }

    func insertionPointMayHaveMoved() {
        buffer.reset()
        wordBeforeAddedSpace = nil
        // Clicking and switching apps move the focus, which takes longer than typing a letter.
        if isActive { scheduleUpdate(after: .milliseconds(200)) }
    }

    func reset() {
        update?.cancel()
        isCurrent = false
        buffer.reset()
        wordBeforeAddedSpace = nil
        onChange?([])
    }

    private func startOver() {
        reset()
        if isActive, let language { engine.warmUp(language: language) }
    }

    private func scheduleUpdate(after delay: Duration = .milliseconds(30)) {
        isCurrent = false
        update?.cancel()
        update = Task { [weak self] in
            // Give the app a moment to take in the key before reading its text.
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            await self?.refresh()
        }
    }

    private func refresh() async {
        guard let language else { return }
        // Something is protecting what is typed, such as a password field.
        guard !IsSecureEventInputEnabled() else { return reset() }
        let text = await textBeforeInsertionPoint()
        guard !Task.isCancelled else { return }
        let suggestions = await engine.suggestions(for: TypedText(text), language: language)
        guard !Task.isCancelled else { return }
        isCurrent = true
        onChange?(suggestions)
    }

    private func textBeforeInsertionPoint() async -> String {
        let attempts = 5
        for attempt in 1...attempts {
            switch await reader.read() {
            case .text(let text) where buffer.isReflected(in: text):
                return text
            case .text(let text) where attempt == attempts:
                // Not a delay, then: the app changed the text itself.
                if !Task.isCancelled { buffer.resync(to: text) }
                return text
            case .text:
                try? await Task.sleep(for: .milliseconds(40))
                if Task.isCancelled { return "" }
            case .notAtWordEnd:
                return ""
            case .unavailable:
                return buffer.text
            }
        }
        return ""
    }

    // MARK: - Inserting

    func accept(_ suggestion: Suggestion) {
        guard isCurrent else { return }
        let replacement = TextReplacement(from: suggestion.replacing, to: suggestion.text + " ")
        send(replacement)
        wordBeforeAddedSpace = suggestion.text
        scheduleUpdate()
    }

    /// Turns "word ," into "word,". The punctuation is already typed by the time it is seen
    /// here, so it is taken back along with the space and typed again.
    private func removeAddedSpaceIfNeeded(before text: String, language: String) {
        guard let word = wordBeforeAddedSpace, !text.isEmpty,
            engine.removesSpace(after: word, before: text, language: language)
        else { return }
        send(TextReplacement(from: " " + text, to: text))
    }

    private func send(_ replacement: TextReplacement) {
        inserter.apply(replacement)
        buffer.deleteBackward(replacement.deleteCount)
        buffer.insert(replacement.insertion)
    }
}
