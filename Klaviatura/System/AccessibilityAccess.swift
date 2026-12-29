import AppKit
import KlaviaturaCore
import Observation

/// Tracks whether the user has granted Accessibility access, which macOS can change at any time.
@MainActor
@Observable
final class AccessibilityAccess {
    private(set) var isGranted = AXIsProcessTrusted()

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private var observer: SystemNotificationObserver?

    init() {
        observer = SystemNotificationObserver(
            Notification.Name("com.apple.accessibility.api")
        ) { [weak self] in
            // The notification arrives slightly before the new value does.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                self?.refresh()
            }
        }
    }

    func refresh() {
        let isGranted = AXIsProcessTrusted()
        guard isGranted != self.isGranted else { return }
        self.isGranted = isGranted
        onChange?()
    }

    /// Shows the system's request, which links to the right place in System Settings.
    func request() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }
}
