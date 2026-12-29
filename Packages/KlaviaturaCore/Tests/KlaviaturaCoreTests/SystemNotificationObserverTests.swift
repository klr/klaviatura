import Foundation
import KlaviaturaCore
import Testing

@MainActor
struct SystemNotificationObserverTests {
    /// AppKit suspends delivery like this when an app stops being the active one.
    @Test func arrivesWhileTheAppIsInTheBackground() async throws {
        let center = DistributedNotificationCenter.default()
        let wasSuspended = center.suspended
        center.suspended = true
        defer { center.suspended = wasSuspended }

        let name = Notification.Name("io.klr.klaviatura.test.\(UUID().uuidString)")
        var count = 0
        let observer = SystemNotificationObserver(name) { count += 1 }
        center.postNotificationName(name, object: nil, userInfo: nil, deliverImmediately: false)

        let deadline = Date(timeIntervalSinceNow: 5)
        while count == 0, Date() < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(count == 1)
        withExtendedLifetime(observer) {}
    }
}
