import AppKit

/// Draws a layout's label the way the system input menu does: cut out of a filled badge.
enum BadgeImage {
    static func make(_ label: String) -> NSImage {
        let height: CGFloat = 16
        let font = NSFont.systemFont(ofSize: 11, weight: .bold)
        let text = NSAttributedString(
            string: label, attributes: [.font: font, .foregroundColor: NSColor.black])
        let textSize = text.size()
        let size = NSSize(width: max(22, ceil(textSize.width) + 8), height: height)

        let image = NSImage(size: size, flipped: false) { rect in
            NSBezierPath(roundedRect: rect, xRadius: 4.5, yRadius: 4.5).fill()
            NSGraphicsContext.current?.compositingOperation = .destinationOut
            // Center on the capital letters, not the line, so the label looks centered.
            let baseline = (height - font.capHeight) / 2
            text.draw(at: NSPoint(x: (rect.width - textSize.width) / 2, y: baseline + font.descender))
            return true
        }
        // Lets the menu bar pick the right color for its background.
        image.isTemplate = true
        return image
    }
}
