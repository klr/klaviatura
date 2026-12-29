import CoreGraphics
import KlaviaturaCore
import Observation

/// One key's changing state. Each key is observed on its own, so a key press redraws one key.
@MainActor
@Observable
final class KeyModel: Identifiable {
    nonisolated let key: PhysicalKey
    fileprivate(set) var legend = KeyLegend.empty
    /// The shifted character, when it is something other than the capital letter.
    fileprivate(set) var shiftLegend: KeyLegend?
    fileprivate(set) var isPressed = false
    /// Caps lock is on, or a modifier is held.
    fileprivate(set) var isActive = false

    nonisolated var id: UInt16 { key.keyCode }

    init(key: PhysicalKey) {
        self.key = key
    }
}

/// What the overlay draws.
@MainActor
@Observable
final class KeyboardModel {
    private(set) var keys: [KeyModel] = []
    private(set) var suggestions: [Suggestion] = []
    /// Drives the appear and disappear animation.
    var isPresented = false
    /// Where the suggestions are drawn, so only that area takes clicks.
    @ObservationIgnored var suggestionFrame = CGRect.zero {
        didSet { onSuggestionFrameChange?() }
    }
    @ObservationIgnored var onSuggestionFrameChange: (() -> Void)?

    @ObservationIgnored private(set) var shape: KeyboardShape
    @ObservationIgnored private var source: InputSource?
    @ObservationIgnored private var modifiers: KeyModifiers = []
    @ObservationIgnored private var heldModifiers = HeldModifierKeys()

    init(shape: KeyboardShape = KeyboardShape()) {
        self.shape = shape
        keys = PhysicalKeyboard(shape: shape).keys.map(KeyModel.init)
    }

    func setSource(_ source: InputSource?) {
        self.source = source
        updateLegends()
    }

    func setShape(_ shape: KeyboardShape) {
        guard shape != self.shape else { return }
        self.shape = shape
        keys = PhysicalKeyboard(shape: shape).keys.map(KeyModel.init)
        updateLegends()
        updateModifierKeys()
    }

    func setSuggestions(_ suggestions: [Suggestion]) {
        guard suggestions != self.suggestions else { return }
        self.suggestions = suggestions
    }

    // MARK: - Keys

    func press(_ keyCode: UInt16) {
        guard let key = key(keyCode), !key.isPressed else { return }
        key.isPressed = true
    }

    func release(_ keyCode: UInt16) {
        guard let key = key(keyCode), key.isPressed else { return }
        key.isPressed = false
    }

    func releaseAll() {
        for key in keys where key.isPressed { key.isPressed = false }
    }

    func setModifiers(_ modifiers: KeyModifiers, changedKeyCode: UInt16?) {
        let charactersChanged = modifiers.characterModifiers != self.modifiers.characterModifiers
        self.modifiers = modifiers
        if charactersChanged { updateLegends() }
        heldModifiers.update(modifiers, changedKeyCode: changedKeyCode)
        updateModifierKeys()
    }

    private func key(_ keyCode: UInt16) -> KeyModel? {
        keys.first { $0.key.keyCode == keyCode }
    }

    private func updateLegends() {
        guard let source, let translator = KeyTranslator(source: source) else { return }
        let state = modifiers.characterModifiers
        for model in keys where model.key.role == .character {
            let legend = translator.legend(for: model.key.keyCode, modifiers: state)
            if legend != model.legend { model.legend = legend }

            let shiftLegend = state.isEmpty ? Self.shiftLegend(for: model.key, legend, translator) : nil
            if shiftLegend != model.shiftLegend { model.shiftLegend = shiftLegend }
        }
    }

    private static func shiftLegend(
        for key: PhysicalKey, _ legend: KeyLegend, _ translator: KeyTranslator
    ) -> KeyLegend? {
        let shifted = translator.legend(for: key.keyCode, modifiers: .shift)
        guard !shifted.text.isEmpty, shifted.text != legend.text else { return nil }
        return shifted.text == legend.text.uppercased() ? nil : shifted
    }

    private func updateModifierKeys() {
        for model in keys {
            guard case .modifier(let kind) = model.key.role else { continue }
            let isActive = heldModifiers.isHeld(model.key.keyCode, kind)
            if isActive != model.isActive { model.isActive = isActive }
        }
    }
}
