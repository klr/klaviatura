import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private unowned let coordinator: AppCoordinator
    private var window: NSWindow?
    private static let frameName = "Settings"

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        coordinator.access.refresh()
        coordinator.setPreviewing(true)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let view = SettingsView(
            preferences: coordinator.preferences,
            inputSources: coordinator.inputSources,
            access: coordinator.access
        )
        let content = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: content)
        window.title = "Klaviatura Settings"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        // The content would otherwise size the window only after it has been centered.
        window.setContentSize(content.view.fittingSize)
        if !window.setFrameUsingName(Self.frameName) { window.center() }
        window.setFrameAutosaveName(Self.frameName)
        return window
    }

    func windowWillClose(_ notification: Notification) {
        coordinator.setPreviewing(false)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        coordinator.access.refresh()
    }
}
