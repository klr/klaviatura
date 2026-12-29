import AppKit

/// Works out where the keyboard should rest.
enum DockGeometry {
    private static let gap: CGFloat = 10

    /// The point the bottom center of the keyboard should sit on, in AppKit coordinates.
    @MainActor
    static func anchor(on screen: NSScreen) -> CGPoint {
        if let dock = visibleDock(on: screen) {
            return CGPoint(x: dock.midX, y: dock.maxY + gap)
        }
        return CGPoint(x: screen.frame.midX, y: screen.frame.minY + gap)
    }

    /// The Dock's frame, if it is showing along the bottom of the given screen.
    @MainActor
    private static func visibleDock(on screen: NSScreen) -> CGRect? {
        guard PrivateAPI.isFullScreenSpaceActive() != true, PrivateAPI.dockAutoHides() != true else {
            return nil
        }
        if let rect = PrivateAPI.dockRect(), let primary = NSScreen.screens.first {
            let flipped = CGRect(
                x: rect.minX, y: primary.frame.maxY - rect.maxY, width: rect.width, height: rect.height
            )
            // A Dock on the side is taller than it is wide and leaves the bottom edge free.
            guard flipped.width > flipped.height, screen.frame.intersects(flipped) else { return nil }
            return flipped
        }
        let height = screen.visibleFrame.minY - screen.frame.minY
        guard height > 0 else { return nil }
        return CGRect(x: screen.frame.minX, y: screen.frame.minY, width: screen.frame.width, height: height)
    }
}
