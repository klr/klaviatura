import AppKit
import Carbon
import KlaviaturaCore

/// The menu bar icon, which shows the current layout, and its menu.
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private unowned let coordinator: AppCoordinator
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        super.init()
        item.autosaveName = "Klaviatura"
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
    }

    func update() {
        let sources = coordinator.inputSources.sources
        guard let button = item.button, let current = coordinator.inputSources.current else { return }
        button.image = BadgeImage.make(current.badge(among: sources))
        button.toolTip = current.name
        button.setAccessibilityLabel("Input source: \(current.name)")
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let store = coordinator.inputSources
        for source in store.sources {
            let item = add(source.name, #selector(selectSource), to: menu)
            item.image = BadgeImage.make(source.badge(among: store.sources))
            // macOS 27 hides most images in menus unless told to keep them.
            if #available(macOS 27.0, *) { item.preferredImageVisibility = .visible }
            item.state = source.id == store.current?.id ? .on : .off
            item.representedObject = source.id
        }
        menu.addItem(.separator())
        add(
            coordinator.isKeyboardVisible ? "Hide Keyboard" : "Show Keyboard", #selector(toggleKeyboard),
            to: menu)
        add("Show Emoji & Symbols", #selector(showEmoji), to: menu)
        menu.addItem(.separator())
        if !coordinator.access.isGranted {
            add("Allow Accessibility Access…", #selector(requestAccess), to: menu)
        }
        add("Settings…", #selector(showSettings), key: ",", to: menu)
        add("Quit Klaviatura", #selector(quit), key: "q", to: menu)
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, key: String = "", to menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func selectSource(_ item: NSMenuItem) {
        let store = coordinator.inputSources
        guard let source = store.sources.first(where: { $0.id == item.representedObject as? String }) else {
            return
        }
        store.select(source)
    }

    @objc private func toggleKeyboard() {
        coordinator.toggleKeyboard()
    }

    @objc private func showEmoji() {
        InputSourceStore.showCharacterPalette()
    }

    @objc private func requestAccess() {
        coordinator.access.request()
    }

    @objc private func showSettings() {
        coordinator.showSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
