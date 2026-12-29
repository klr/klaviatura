import AppKit
import SwiftUI

/// A transparent window that floats above other apps and never takes focus from them.
final class OverlayPanel: NSPanel {
    init(content: some View) {
        super.init(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        contentView = ClickThroughHostingView(rootView: content)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        animationBehavior = .none
        ignoresMouseEvents = true
        // Just below the Dock, so the keyboard rises from behind it.
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) - 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        title = "Klaviatura"
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    // The window reaches past the screen edge to leave room for shadows.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// Lets a suggestion be picked with one click even though the window is never active.
private final class ClickThroughHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
