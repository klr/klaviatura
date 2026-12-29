import Carbon

/// The shape of the keys on the desk, independent of the language they type.
public enum KeyboardShape: String, Sendable, CaseIterable {
    /// Tall return key and an extra key beside the left shift. Used in most of Europe.
    case iso
    /// Wide return key and a long left shift. Used in the US.
    case ansi

    /// The shape of the keyboard with the given hardware type, or the one last typed on.
    public init(keyboardType: Int16 = Int16(LMGetKbdType())) {
        // JIS keyboards are drawn as ANSI, the closer of the two.
        self = KBGetLayoutType(keyboardType) == UInt32(kKeyboardISO) ? .iso : .ansi
    }
}

public struct PhysicalKey: Identifiable, Hashable, Sendable {
    public enum Role: Hashable, Sendable {
        case character
        case space
        case delete
        case tab
        case `return`
        case arrow(Direction)
        case modifier(ModifierKey)
    }

    public enum Direction: Hashable, Sendable {
        case left, right, up, down
    }

    public enum ModifierKey: Hashable, Sendable {
        case capsLock, shift, function, control, option, command

        public var modifier: KeyModifiers {
            switch self {
            case .capsLock: .capsLock
            case .shift: .shift
            case .function: .function
            case .control: .control
            case .option: .option
            case .command: .command
            }
        }
    }

    public let keyCode: UInt16
    public let role: Role
    /// Position and size in key units, where a letter key is 1 × 1.
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double
    /// Width missing from the lower left of a two-row key. Gives the ISO return key its shape.
    public let notch: Double

    public var id: UInt16 { keyCode }

    init(
        _ keyCode: Int, _ role: Role,
        x: Double, y: Double, width: Double = 1, height: Double = 1, notch: Double = 0
    ) {
        self.keyCode = UInt16(keyCode)
        self.role = role
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.notch = notch
    }
}

/// Every key Klaviatura draws, laid out on a grid of key units.
public struct PhysicalKeyboard: Hashable, Sendable {
    public let shape: KeyboardShape
    public let keys: [PhysicalKey]

    public static let columns = 14.5
    public static let rows = 5.0

    public init(shape: KeyboardShape) {
        self.shape = shape
        var keys: [PhysicalKey] = []

        func row(_ y: Double, _ entries: [(code: Int, role: PhysicalKey.Role, width: Double)]) {
            var x = 0.0
            for entry in entries {
                keys.append(PhysicalKey(entry.code, entry.role, x: x, y: y, width: entry.width))
                x += entry.width
            }
        }
        func characters(_ codes: [Int]) -> [(code: Int, role: PhysicalKey.Role, width: Double)] {
            codes.map { ($0, .character, 1) }
        }

        let numbers = [
            kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7,
            kVK_ANSI_8, kVK_ANSI_9, kVK_ANSI_0, kVK_ANSI_Minus, kVK_ANSI_Equal,
        ]
        let upper = [
            kVK_ANSI_Q, kVK_ANSI_W, kVK_ANSI_E, kVK_ANSI_R, kVK_ANSI_T, kVK_ANSI_Y, kVK_ANSI_U,
            kVK_ANSI_I, kVK_ANSI_O, kVK_ANSI_P, kVK_ANSI_LeftBracket, kVK_ANSI_RightBracket,
        ]
        let home = [
            kVK_ANSI_A, kVK_ANSI_S, kVK_ANSI_D, kVK_ANSI_F, kVK_ANSI_G, kVK_ANSI_H, kVK_ANSI_J,
            kVK_ANSI_K, kVK_ANSI_L, kVK_ANSI_Semicolon, kVK_ANSI_Quote,
        ]
        let lower = [
            kVK_ANSI_Z, kVK_ANSI_X, kVK_ANSI_C, kVK_ANSI_V, kVK_ANSI_B, kVK_ANSI_N, kVK_ANSI_M,
            kVK_ANSI_Comma, kVK_ANSI_Period, kVK_ANSI_Slash,
        ]
        let caps = (kVK_CapsLock, PhysicalKey.Role.modifier(.capsLock), 1.75)

        switch shape {
        case .iso:
            row(0, characters([kVK_ISO_Section] + numbers) + [(kVK_Delete, .delete, 1.5)])
            row(1, [(kVK_Tab, .tab, 1.5)] + characters(upper))
            row(2, [caps] + characters(home + [kVK_ANSI_Backslash]))
            keys.append(PhysicalKey(kVK_Return, .return, x: 13.5, y: 1, height: 2, notch: 0.25))
            row(
                3,
                [(kVK_Shift, .modifier(.shift), 1.25)] + characters([kVK_ANSI_Grave] + lower)
                    + [(kVK_RightShift, .modifier(.shift), 2.25)]
            )
        case .ansi:
            row(0, characters([kVK_ANSI_Grave] + numbers) + [(kVK_Delete, .delete, 1.5)])
            row(1, [(kVK_Tab, .tab, 1.5)] + characters(upper) + [(kVK_ANSI_Backslash, .character, 1)])
            row(2, [caps] + characters(home) + [(kVK_Return, .return, 1.75)])
            row(
                3,
                [(kVK_Shift, .modifier(.shift), 2.25)] + characters(lower)
                    + [(kVK_RightShift, .modifier(.shift), 2.25)]
            )
        }
        row(
            4,
            [
                (kVK_Function, .modifier(.function), 1),
                (kVK_Control, .modifier(.control), 1),
                (kVK_Option, .modifier(.option), 1),
                (kVK_Command, .modifier(.command), 1.25),
                (kVK_Space, .space, 5),
                (kVK_RightCommand, .modifier(.command), 1.25),
                (kVK_RightOption, .modifier(.option), 1),
            ]
        )
        keys += [
            PhysicalKey(kVK_LeftArrow, .arrow(.left), x: 11.5, y: 4.5, height: 0.5),
            PhysicalKey(kVK_UpArrow, .arrow(.up), x: 12.5, y: 4, height: 0.5),
            PhysicalKey(kVK_DownArrow, .arrow(.down), x: 12.5, y: 4.5, height: 0.5),
            PhysicalKey(kVK_RightArrow, .arrow(.right), x: 13.5, y: 4.5, height: 0.5),
        ]
        self.keys = keys
    }
}
