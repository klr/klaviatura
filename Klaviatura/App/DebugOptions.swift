import Foundation
import KlaviaturaCore
import SwiftUI

/// Switches for development, passed as launch arguments such as `-KeyboardShape ansi`.
enum DebugOptions {
    /// Draws this key arrangement whatever keyboard is connected.
    static var keyboardShape: KeyboardShape? {
        #if DEBUG
            UserDefaults.standard.string(forKey: "KeyboardShape").flatMap(KeyboardShape.init)
        #else
            nil
        #endif
    }

    /// Slows the show and hide animation down for a closer look, for example 0.1.
    static var animationSpeed: Double {
        #if DEBUG
            let speed = UserDefaults.standard.double(forKey: "AnimationSpeed")
            return speed > 0 ? speed : 1
        #else
            1
        #endif
    }
}
