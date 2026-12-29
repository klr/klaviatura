import Carbon
import CoreGraphics
import KlaviaturaCore

/// Types text into the active app as if it came from the keyboard, which works everywhere
/// typing does.
@MainActor
struct SuggestionInserter {
    private let source = CGEventSource(stateID: .privateState)

    func apply(_ replacement: TextReplacement) {
        for _ in 0..<replacement.deleteCount { press(CGKeyCode(kVK_Delete)) }
        type(replacement.insertion)
    }

    private func type(_ text: String) {
        // An event holds a limited amount of text. Split between characters, never inside one.
        var chunk: [UniChar] = []
        for character in text {
            let units = Array(character.utf16)
            if chunk.count + units.count > 16 {
                press(0, text: chunk)
                chunk = []
            }
            chunk += units
        }
        if !chunk.isEmpty { press(0, text: chunk) }
    }

    private func press(_ keyCode: CGKeyCode, text: [UniChar]? = nil) {
        for isDown in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: isDown)
            else {
                continue
            }
            if let text { event.keyboardSetUnicodeString(stringLength: text.count, unicodeString: text) }
            // Ignore modifiers the user happens to be holding.
            event.flags = []
            event.setIntegerValueField(.eventSourceUserData, value: KeyboardMonitor.ownEventMarker)
            event.post(tap: .cgSessionEventTap)
        }
    }
}
