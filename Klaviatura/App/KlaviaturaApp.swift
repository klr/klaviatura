import AppKit

@main
enum KlaviaturaApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.mainMenu = MainMenu.make()
        // `delegate` is a weak reference, so keep the object alive while the app runs.
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let coordinator = AppCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        coordinator.start()
    }

    /// Opening the app again is the way back in if the menu bar icon is out of sight.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        coordinator.showSettings()
        return false
    }
}

/// Never seen, since the app has no menu bar of its own, but it makes ⌘W and ⌘Q work in Settings.
@MainActor
private enum MainMenu {
    static func make() -> NSMenu {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: "Close Window", action: #selector(NSWindow.performClose), keyEquivalent: "w")
        appMenu.addItem(
            withTitle: "Quit Klaviatura", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        appItem.submenu = appMenu
        menu.addItem(appItem)
        return menu
    }
}
