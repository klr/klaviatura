import ApplicationServices
import KlaviaturaCore

/// Reads the text just before the insertion point in whichever app is being typed in.
///
/// Accessibility calls wait for the other app to answer, so they run off the main thread and
/// give up quickly if it is busy.
actor FocusedTextReader {
    enum Result: Sendable {
        case text(String)
        /// Something is selected, or the insertion point is inside a word.
        case notAtWordEnd
        /// The app does not say. The caller can go by the keys that were pressed instead.
        case unavailable
    }

    private static let contextLength = 200
    private static let timeout: Float = 0.15

    func read() -> Result {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, Self.timeout)
        guard let element: AXUIElement = attribute(kAXFocusedUIElementAttribute, of: system) else {
            return .unavailable
        }
        AXUIElementSetMessagingTimeout(element, Self.timeout)

        if attribute(kAXSubroleAttribute, of: element) == kAXSecureTextFieldSubrole {
            return .notAtWordEnd
        }
        guard let selection = selectedRange(of: element) else { return .unavailable }
        guard selection.length == 0 else { return .notAtWordEnd }

        let start = max(0, selection.location - Self.contextLength)
        let before = CFRange(location: start, length: selection.location - start)
        guard before.length > 0 else { return .text("") }
        guard let text = string(in: before, of: element), !text.isEmpty else { return .unavailable }

        let next = string(in: CFRange(location: selection.location, length: 1), of: element)
        if let next = next?.first, next.isLetter { return .notAtWordEnd }
        return .text(text)
    }

    private func attribute<Value>(_ name: String, of element: AXUIElement) -> Value? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value as? Value
    }

    private func selectedRange(of element: AXUIElement) -> CFRange? {
        var value: CFTypeRef?
        let error = AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &value)
        guard error == .success, let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var range = CFRange()
        guard AXValueGetValue(value as! AXValue, .cfRange, &range), range.location != kCFNotFound else {
            return nil
        }
        return range
    }

    private func string(in range: CFRange, of element: AXUIElement) -> String? {
        var range = range
        guard let parameter = AXValueCreate(.cfRange, &range) else { return nil }
        var value: CFTypeRef?
        let error = AXUIElementCopyParameterizedAttributeValue(
            element, kAXStringForRangeParameterizedAttribute as CFString, parameter, &value
        )
        if error == .success, let text = value as? String { return text }

        // Some apps only offer their full text.
        guard let text: String = attribute(kAXValueAttribute, of: element) else { return nil }
        let whole = text as NSString
        guard range.location >= 0, range.location + range.length <= whole.length else { return nil }
        return whole.substring(with: NSRange(location: range.location, length: range.length))
    }
}
