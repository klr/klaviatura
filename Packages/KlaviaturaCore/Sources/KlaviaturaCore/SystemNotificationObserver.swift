import Foundation

/// Listens for a notification that macOS sends to every app.
///
/// AppKit suspends these for an app that has been active and then moves to the background, and
/// by default they are held back until it is active again. Klaviatura is nearly always in the
/// background, so it has to ask for immediate delivery. Only the selector-based call can do that.
@MainActor
public final class SystemNotificationObserver: NSObject {
    private let handler: @MainActor () -> Void

    public init(_ name: Notification.Name, handler: @escaping @MainActor () -> Void) {
        self.handler = handler
        super.init()
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(received), name: name, object: nil,
            suspensionBehavior: .deliverImmediately
        )
    }

    deinit {
        DistributedNotificationCenter.default().removeObserver(self)
    }

    /// Distributed notifications always arrive on the main thread.
    @objc private func received(_ notification: Notification) {
        handler()
    }
}
