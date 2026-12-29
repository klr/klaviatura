import Carbon
import Testing

@testable import KlaviaturaCore

struct HeldModifierKeysTests {
    private let left = UInt16(kVK_Shift)
    private let right = UInt16(kVK_RightShift)

    private func held(_ keys: HeldModifierKeys) -> [Bool] {
        [keys.isHeld(left, .shift), keys.isHeld(right, .shift)]
    }

    @Test func followsEachSide() {
        var keys = HeldModifierKeys()
        #expect(held(keys) == [false, false])
        keys.update(.shift, changedKeyCode: left)
        #expect(held(keys) == [true, false])
        keys.update(.shift, changedKeyCode: right)
        #expect(held(keys) == [true, true])
        keys.update(.shift, changedKeyCode: left)
        #expect(held(keys) == [false, true])
        keys.update([], changedKeyCode: right)
        #expect(held(keys) == [false, false])
    }

    @Test func otherModifiersDoNotInterfere() {
        var keys = HeldModifierKeys()
        keys.update(.shift, changedKeyCode: right)
        keys.update([.shift, .command], changedKeyCode: UInt16(kVK_Command))
        #expect(held(keys) == [false, true])
        #expect(keys.isHeld(UInt16(kVK_Command), .command))
        #expect(!keys.isHeld(UInt16(kVK_RightCommand), .command))
        keys.update(.command, changedKeyCode: right)
        #expect(held(keys) == [false, false])
    }

    @Test func lightsBothWhenTheSideIsUnknown() {
        var keys = HeldModifierKeys()
        keys.update([.shift, .capsLock], changedKeyCode: nil)
        #expect(held(keys) == [true, true])
        #expect(keys.isHeld(UInt16(kVK_CapsLock), .capsLock))
    }
}
