import Foundation

/// The input menu macOS puts in the menu bar. This is the same preference as "Show Input menu
/// in menu bar" in System Settings, and the system applies changes right away.
enum SystemInputMenu {
    private static var domain: CFString { "com.apple.TextInputMenu" as CFString }
    private static var key: CFString { "visible" as CFString }

    static var isVisible: Bool {
        get {
            CFPreferencesAppSynchronize(domain)
            return CFPreferencesCopyAppValue(key, domain) as? Bool ?? true
        }
        set {
            CFPreferencesSetAppValue(key, newValue as CFBoolean, domain)
            CFPreferencesAppSynchronize(domain)
        }
    }
}
