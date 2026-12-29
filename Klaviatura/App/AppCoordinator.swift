import AppKit
import Carbon
import KlaviaturaCore
import Observation

/// Connects the keyboard, the input sources, the overlay and the menu bar.
@MainActor
final class AppCoordinator {
    let preferences = Preferences()
    let inputSources = InputSourceStore()
    let access = AccessibilityAccess()

    private let model = KeyboardModel()
    private let monitor = KeyboardMonitor()
    private let suggestions = SuggestionController()
    private lazy var overlay = OverlayController(model: model, preferences: preferences) { [weak self] in
        self?.suggestions.accept($0)
    }
    private lazy var statusItem = StatusItemController(coordinator: self)
    private lazy var settingsWindow = SettingsWindowController(coordinator: self)

    /// Set by "Show Keyboard" and "Hide Keyboard". Lasts until the layout changes.
    private var manualVisibility: Bool?
    private var lastSource: InputSource?
    private var isPreviewing = false
    private var appObserver: NSObjectProtocol?

    func start() {
        if preferences.isFirstLaunch {
            preferences.layoutVisibility.applyFirstLaunchDefaults(
                sources: inputSources.sources, current: inputSources.current
            )
        }

        suggestions.onChange = { [weak self] in
            self?.model.setSuggestions($0)
            self?.overlay.suggestionsChanged()
        }
        monitor.onEvent = { [weak self] in self?.handle($0) }
        access.onChange = { [weak self] in self?.accessChanged() }
        appObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.activeAppChanged() }
        }

        observeState()
        observePlacement()
        if preferences.isFirstLaunch { showSettings() }
    }

    // MARK: - Actions

    var isKeyboardVisible: Bool { overlay.isPresented }

    func toggleKeyboard() {
        manualVisibility = !overlay.isPresented
        updateVisibility()
    }

    func showSettings() {
        settingsWindow.show()
    }

    /// The keyboard stays up while Settings is open, so changes can be seen as they are made.
    func setPreviewing(_ isPreviewing: Bool) {
        self.isPreviewing = isPreviewing
        updateVisibility()
    }

    // MARK: - State

    /// Applies the state now and again whenever any of the values listed here changes.
    private func observeState() {
        withObservationTracking {
            _ = (inputSources.current, inputSources.sources)
            _ = (preferences.layoutVisibility, preferences.showsSuggestions)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeState() }
        }
        applyState()
    }

    private func applyState() {
        let current = inputSources.current
        if current?.id != lastSource?.id { manualVisibility = nil }
        if current != lastSource {
            lastSource = current
            model.setSource(current)
        }
        suggestions.language = preferences.showsSuggestions ? current?.profile.spellingLanguage : nil
        updateVisibility()
        statusItem.update()
    }

    private func observePlacement() {
        withObservationTracking {
            _ = preferences.keySize
        } onChange: { [weak self] in
            Task { @MainActor in self?.observePlacement() }
        }
        overlay.place()
    }

    private func updateVisibility() {
        let isChosen = inputSources.current.map(preferences.layoutVisibility.isShown) ?? false
        let isVisible = manualVisibility ?? (isChosen || isPreviewing)
        guard isVisible != overlay.isPresented else { return }
        // Nothing needs the keys while the keyboard is hidden, so only listen while it shows.
        if isVisible {
            updateShape()
            monitor.start()
        } else {
            stopListening()
        }
        overlay.setPresented(isVisible)
        suggestions.isActive = isVisible
    }

    private func accessChanged() {
        guard overlay.isPresented else { return }
        stopListening()
        monitor.start()
    }

    private func stopListening() {
        monitor.stop()
        model.releaseAll()
    }

    /// Matches the drawing to the keyboard in use, which can change from one key to the next.
    private func updateShape() {
        model.setShape(DebugOptions.keyboardShape ?? KeyboardShape())
    }

    // MARK: - Keyboard

    /// The suggestions belong to the text in the app that was left.
    private func activeAppChanged() {
        suggestions.reset()
        suggestions.insertionPointMayHaveMoved()
    }

    private func handle(_ event: KeyboardMonitor.Event) {
        // While a password is being typed, macOS stops sending keys to other apps. The release
        // of the last key gets lost with them.
        if IsSecureEventInputEnabled() {
            model.releaseAll()
            suggestions.reset()
            guard case .modifiers = event else { return }
        }
        switch event {
        case .keyDown(let keyCode, let text, let modifiers):
            updateShape()
            model.press(keyCode)
            suggestions.keyPressed(keyCode: keyCode, text: text, modifiers: modifiers)
        case .keyUp(let keyCode):
            model.release(keyCode)
        case .modifiers(let modifiers, let keyCode):
            model.setModifiers(modifiers, changedKeyCode: keyCode)
        case .click:
            // Picking a suggestion is not a click in the app being typed in.
            if !overlay.catchesClicks { suggestions.insertionPointMayHaveMoved() }
        }
    }
}
