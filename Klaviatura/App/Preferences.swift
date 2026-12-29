import Foundation
import KlaviaturaCore
import Observation

/// How the keyboard's background is drawn.
enum OverlayStyle: String {
    /// Liquid Glass, which blurs and bends what is behind it.
    case glass
    /// A plain tint without blur, so text underneath stays readable.
    case translucent

    var defaultOpacity: Double {
        switch self {
        case .glass: 0.25
        case .translucent: 0.6
        }
    }
}

/// The user's settings, saved as they change.
@MainActor
@Observable
final class Preferences {
    static let keySizes: ClosedRange<Double> = 34...64
    static let opacities: ClosedRange<Double> = 0...1

    var style: OverlayStyle {
        didSet { defaults.set(style.rawValue, forKey: Key.style) }
    }
    /// Kept separately for each style, since the same value looks quite different in each.
    private var opacityByStyle: [String: Double] {
        didSet { defaults.set(opacityByStyle, forKey: Key.opacity) }
    }
    var opacity: Double {
        get { opacityByStyle[style.rawValue] ?? style.defaultOpacity }
        set { opacityByStyle[style.rawValue] = newValue }
    }
    /// The side of a letter key in points.
    var keySize: Double {
        didSet { defaults.set(keySize, forKey: Key.keySize) }
    }
    var showsSuggestions: Bool {
        didSet { defaults.set(showsSuggestions, forKey: Key.showsSuggestions) }
    }
    var layoutVisibility: LayoutVisibility {
        didSet { defaults.set(layoutVisibility.choices, forKey: Key.layouts) }
    }

    let isFirstLaunch: Bool

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isFirstLaunch = !defaults.bool(forKey: Key.hasLaunched)
        defaults.set(true, forKey: Key.hasLaunched)

        style = defaults.string(forKey: Key.style).flatMap(OverlayStyle.init) ?? .glass
        opacityByStyle = defaults.dictionary(forKey: Key.opacity) as? [String: Double] ?? [:]
        keySize = defaults.object(forKey: Key.keySize) as? Double ?? 46
        showsSuggestions = defaults.object(forKey: Key.showsSuggestions) as? Bool ?? true
        layoutVisibility = LayoutVisibility(
            choices: defaults.dictionary(forKey: Key.layouts) as? [String: Bool] ?? [:]
        )
    }

    private enum Key {
        static let hasLaunched = "hasLaunched"
        static let style = "style"
        static let opacity = "opacityByStyle"
        static let keySize = "keySize"
        static let showsSuggestions = "showsSuggestions"
        static let layouts = "layoutVisibility"
    }
}
