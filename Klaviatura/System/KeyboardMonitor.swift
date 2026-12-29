import AppKit
import Carbon
import KlaviaturaCore

/// Watches the keyboard without changing or delaying what is typed.
///
/// Key presses need Accessibility access. Modifier keys do not, so shift and caps lock keep
/// working without it.
@MainActor
final class KeyboardMonitor {
    enum Event {
        case keyDown(keyCode: UInt16, text: String, modifiers: KeyModifiers)
        case keyUp(keyCode: UInt16)
        case modifiers(KeyModifiers, keyCode: UInt16?)
        /// The pointer was pressed, so the insertion point may have moved.
        case click
    }

    /// Marks keystrokes sent by `SuggestionInserter`, so they are not mistaken for typing.
    static let ownEventMarker: Int64 = 0x4B4C_4156

    var onEvent: ((Event) -> Void)?

    private var tap: CFMachPort?
    private var tapSource: CFRunLoopSource?
    private var modifierMonitors: [Any] = []

    /// Starts listening and reports the modifiers already held. Without access, only modifier
    /// keys are heard.
    func start() {
        startModifierMonitors()
        if tap == nil, AXIsProcessTrusted() { startTap() }
        send(.modifiers(Self.currentModifiers(), keyCode: nil))
    }

    func stop() {
        modifierMonitors.forEach(NSEvent.removeMonitor)
        modifierMonitors = []
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let tapSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), tapSource, .commonModes) }
        tap = nil
        tapSource = nil
    }

    private static func currentModifiers() -> KeyModifiers {
        KeyModifiers(CGEventSource.flagsState(.combinedSessionState))
    }

    // MARK: - Modifiers

    private func startModifierMonitors() {
        guard modifierMonitors.isEmpty else { return }
        let global = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            MainActor.assumeIsolated { self?.modifiersChanged(event) }
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            MainActor.assumeIsolated { self?.modifiersChanged(event) }
            return event
        }
        modifierMonitors = [global, local].compactMap(\.self)
    }

    private func modifiersChanged(_ event: NSEvent) {
        guard tap == nil, let cgEvent = event.cgEvent else { return }
        send(.modifiers(KeyModifiers(cgEvent.flags), keyCode: event.keyCode))
    }

    // MARK: - Keys

    private func startTap() {
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let callback: CGEventTapCallBack = { _, type, event, context in
            if let context {
                let monitor = Unmanaged<KeyboardMonitor>.fromOpaque(context).takeUnretainedValue()
                // The tap's source is on the main run loop, so the callback is too.
                nonisolated(unsafe) let event = event
                MainActor.assumeIsolated { monitor.handle(type, event) }
            }
            return Unmanaged.passUnretained(event)
        }
        guard
            let tap = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .tailAppendEventTap,
                options: .listenOnly,
                eventsOfInterest: mask,
                callback: callback,
                userInfo: Unmanaged.passUnretained(self).toOpaque()
            )
        else { return }
        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        self.tap = tap
        self.tapSource = source
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
        case .keyDown:
            guard !isOwn(event) else { return }
            send(
                .keyDown(
                    keyCode: keyCode(event),
                    text: text(of: event),
                    modifiers: KeyModifiers(event.flags)
                )
            )
        case .keyUp:
            guard !isOwn(event) else { return }
            send(.keyUp(keyCode: keyCode(event)))
        case .flagsChanged:
            send(.modifiers(KeyModifiers(event.flags), keyCode: keyCode(event)))
        case .leftMouseDown, .rightMouseDown:
            send(.click)
        default:
            break
        }
    }

    private func send(_ event: Event) {
        onEvent?(event)
    }

    private func isOwn(_ event: CGEvent) -> Bool {
        event.getIntegerValueField(.eventSourceUserData) == Self.ownEventMarker
    }

    private func keyCode(_ event: CGEvent) -> UInt16 {
        UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
    }

    private func text(of event: CGEvent) -> String {
        var length = 0
        var characters = [UniChar](repeating: 0, count: 8)
        event.keyboardGetUnicodeString(
            maxStringLength: characters.count, actualStringLength: &length, unicodeString: &characters
        )
        return String(utf16CodeUnits: characters, count: length)
    }
}
