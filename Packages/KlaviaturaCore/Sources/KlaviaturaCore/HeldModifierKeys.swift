import Carbon

/// Tells left and right modifier keys apart.
///
/// macOS reports which modifiers are on and which key just changed, but not which side is being
/// held, so that has to be worked out from one change to the next.
public struct HeldModifierKeys: Sendable {
    private var modifiers: KeyModifiers = []
    private var keyCodes: Set<UInt16> = []

    public init() {}

    public mutating func update(_ modifiers: KeyModifiers, changedKeyCode: UInt16?) {
        // macOS can go on reporting fn after the key came up, so only believe the key itself.
        let wasFunctionHeld = changedKeyCode != nil && self.modifiers.contains(.function)
        self.modifiers = modifiers
        if changedKeyCode != UInt16(kVK_Function), !wasFunctionHeld {
            self.modifiers.remove(.function)
        }
        for (modifier, sides) in Self.sides where !modifiers.contains(modifier) {
            keyCodes.subtract(sides)
        }
        if let changedKeyCode,
            let side = Self.sides.first(where: { $0.keyCodes.contains(changedKeyCode) }),
            modifiers.contains(side.modifier)
        {
            // Still on after a change: this side went down, or came up while the other is held.
            keyCodes.formSymmetricDifference([changedKeyCode])
        }
    }

    /// Whether to show a key as held. When the side is unknown, both light up.
    public func isHeld(_ keyCode: UInt16, _ key: PhysicalKey.ModifierKey) -> Bool {
        guard modifiers.contains(key.modifier) else { return false }
        guard let sides = Self.sides.first(where: { $0.modifier == key.modifier })?.keyCodes else {
            return true
        }
        let known = keyCodes.intersection(sides)
        return known.isEmpty || known.contains(keyCode)
    }

    /// Control is left out, since the overlay draws a single control key for both sides.
    private static let sides: [(modifier: KeyModifiers, keyCodes: Set<UInt16>)] = [
        (.shift, [UInt16(kVK_Shift), UInt16(kVK_RightShift)]),
        (.option, [UInt16(kVK_Option), UInt16(kVK_RightOption)]),
        (.command, [UInt16(kVK_Command), UInt16(kVK_RightCommand)]),
    ]
}
