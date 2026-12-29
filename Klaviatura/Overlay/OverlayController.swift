import AppKit
import KlaviaturaCore
import SwiftUI

/// Shows, hides and places the overlay window.
@MainActor
final class OverlayController {
    let model: KeyboardModel

    private let preferences: Preferences
    private let panel: OverlayPanel
    private var mouseMonitors: [Any] = []
    private var observers: [NSObjectProtocol] = []
    private var dockObserver: SystemNotificationObserver?

    init(model: KeyboardModel, preferences: Preferences, onSelect: @escaping (Suggestion) -> Void) {
        self.model = model
        self.preferences = preferences
        panel = OverlayPanel(content: OverlayView(model: model, preferences: preferences, onSelect: onSelect))
        // The pointer may already be resting where the suggestions appear.
        model.onSuggestionFrameChange = { [weak self] in self?.updateClickThrough() }
        observeScreens()
    }

    var isPresented: Bool { model.isPresented }

    func setPresented(_ isPresented: Bool) {
        guard isPresented != model.isPresented else { return }
        if isPresented { present() } else { dismiss() }
    }

    // MARK: - Animation

    private func present() {
        place()
        panel.orderFrontRegardless()
        // Animating state, rather than inserting a view, lets a quick change of mind turn around
        // from wherever the keyboard is.
        withAnimation(animation(.spring(response: 0.44, dampingFraction: 0.8))) {
            model.isPresented = true
        }
    }

    private func dismiss() {
        stopTrackingMouse()
        withAnimation(animation(.smooth(duration: 0.26))) {
            model.isPresented = false
        } completion: { [weak self] in
            guard let self, !model.isPresented else { return }
            panel.orderOut(nil)
        }
    }

    private func animation(_ animation: Animation) -> Animation {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        return (reduceMotion ? .easeInOut(duration: 0.2) : animation).speed(DebugOptions.animationSpeed)
    }

    // MARK: - Placement

    /// Puts the keyboard above the Dock on the screen being used.
    func place(animated: Bool = false) {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let size = OverlayMetrics(keySize: preferences.keySize).windowSize
        let anchor = DockGeometry.anchor(on: screen)
        let origin = CGPoint(
            x: (anchor.x - size.width / 2).rounded(),
            y: (anchor.y - OverlayMetrics.margin).rounded()
        )
        let frame = CGRect(origin: origin, size: size)
        guard frame != panel.frame else { return }
        // Glide when the Dock grows or goes away, but jump between screens.
        let staysOnScreen = screen.frame.intersects(panel.frame)
        if animated, staysOnScreen, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(frame, display: true)
            }
        } else {
            panel.setFrame(frame, display: true)
        }
    }

    private func observeScreens() {
        let placeIfVisible: @Sendable (Notification) -> Void = { [weak self] _ in
            MainActor.assumeIsolated { self?.placeIfVisible() }
        }
        let workspace = NSWorkspace.shared.notificationCenter
        observers = [
            // Also sent when the Dock changes size.
            NotificationCenter.default.addObserver(
                forName: NSApplication.didChangeScreenParametersNotification,
                object: nil, queue: .main, using: placeIfVisible
            ),
            workspace.addObserver(
                forName: NSWorkspace.activeSpaceDidChangeNotification,
                object: nil, queue: .main, using: placeIfVisible
            ),
            workspace.addObserver(
                forName: NSWorkspace.didActivateApplicationNotification,
                object: nil, queue: .main, using: placeIfVisible
            ),
        ]
        dockObserver = SystemNotificationObserver(
            Notification.Name("com.apple.dock.prefchanged")
        ) { [weak self] in
            self?.placeIfVisible()
        }
    }

    private func placeIfVisible() {
        guard panel.isVisible else { return }
        place(animated: true)
    }

    // MARK: - Mouse

    /// Whether a click right now goes to the suggestions instead of the app underneath.
    var catchesClicks: Bool { !panel.ignoresMouseEvents }

    /// Call when suggestions appear, change or go. The pointer only matters while there are some.
    func suggestionsChanged() {
        if model.isPresented, !model.suggestions.isEmpty {
            startTrackingMouse()
        } else {
            stopTrackingMouse()
        }
    }

    private func startTrackingMouse() {
        guard mouseMonitors.isEmpty else { return }
        let global = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateClickThrough() }
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            MainActor.assumeIsolated { self?.updateClickThrough() }
            return event
        }
        mouseMonitors = [global, local].compactMap(\.self)
        updateClickThrough()
    }

    private func stopTrackingMouse() {
        mouseMonitors.forEach(NSEvent.removeMonitor)
        mouseMonitors = []
        panel.ignoresMouseEvents = true
    }

    /// Lets every click through the window, except while the pointer is over the suggestions.
    private func updateClickThrough() {
        let isOverSuggestions =
            !model.suggestions.isEmpty
            && suggestionFrameOnScreen.contains(NSEvent.mouseLocation)
        if panel.ignoresMouseEvents == isOverSuggestions {
            panel.ignoresMouseEvents = !isOverSuggestions
        }
    }

    private var suggestionFrameOnScreen: CGRect {
        let frame = model.suggestionFrame
        return CGRect(
            x: panel.frame.minX + frame.minX, y: panel.frame.maxY - frame.maxY,
            width: frame.width, height: frame.height
        )
    }
}
