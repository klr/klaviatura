import Carbon
import Foundation

/// What a key shows for one combination of modifiers.
public struct KeyLegend: Hashable, Sendable {
    public let text: String
    /// Dead keys wait for the next letter, like ´ followed by e giving é.
    public let isDead: Bool

    public init(text: String, isDead: Bool = false) {
        self.text = text
        self.isDead = isDead
    }

    public static let empty = KeyLegend(text: "")

    /// The text to draw. An Arabic or Hebrew mark gets a dotted circle in place of the letter it
    /// goes on. For Hindi, Thai and the scripts after them, the system fonts add one themselves.
    public var label: String {
        guard let first = text.unicodeScalars.first, first.value < 0x0900,
            first.properties.generalCategory == .nonspacingMark
        else { return text }
        return "\u{25CC}" + text
    }

    /// Whether the text fills a whole square, as Chinese, Japanese and Korean characters do.
    public var isFullWidth: Bool {
        text.unicodeScalars.first.map { $0.value >= 0x2E80 } ?? false
    }
}

/// Turns key codes into characters using the layout data macOS itself uses, which is why no
/// layout needs a hand-written table.
public struct KeyTranslator: Sendable {
    private let layoutData: Data
    private let keyboardType: UInt32

    public init?(source: InputSource, keyboardType: UInt32 = UInt32(LMGetKbdType())) {
        guard let layoutData = source.layoutData else { return nil }
        self.layoutData = layoutData
        self.keyboardType = keyboardType
    }

    public func legend(for keyCode: UInt16, modifiers: KeyModifiers = []) -> KeyLegend {
        var deadKeyState: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 8)
        let status = layoutData.withUnsafeBytes { buffer -> OSStatus in
            guard let layout = buffer.bindMemory(to: UCKeyboardLayout.self).baseAddress else {
                return OSStatus(paramErr)
            }
            return UCKeyTranslate(
                layout,
                keyCode,
                UInt16(kUCKeyActionDisplay),
                modifiers.carbonKeyState,
                keyboardType,
                0,
                &deadKeyState,
                characters.count,
                &length,
                &characters
            )
        }
        guard status == noErr, length > 0 else { return .empty }
        let text = String(utf16CodeUnits: characters, count: length)
        let isPrintable = text.unicodeScalars.allSatisfy { !CharacterSet.controlCharacters.contains($0) }
        guard isPrintable else { return .empty }
        return KeyLegend(text: text, isDead: deadKeyState != 0)
    }
}

extension KeyModifiers {
    /// `UCKeyTranslate` takes the Carbon modifier bits shifted down by eight.
    var carbonKeyState: UInt32 {
        var bits = 0
        if contains(.shift) { bits |= shiftKey }
        if contains(.capsLock) { bits |= alphaLock }
        if contains(.option) { bits |= optionKey }
        return UInt32(bits >> 8) & 0xFF
    }
}
