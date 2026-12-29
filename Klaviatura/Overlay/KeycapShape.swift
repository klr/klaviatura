import SwiftUI

/// A rounded key, with an optional corner cut from the lower left for the ISO return key.
struct KeycapShape: InsettableShape {
    var cornerRadius: CGFloat
    /// The size of the missing corner.
    var notch: CGSize = .zero
    private var inset: CGFloat = 0

    init(cornerRadius: CGFloat, notch: CGSize = .zero) {
        self.cornerRadius = cornerRadius
        self.notch = notch
    }

    nonisolated func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: inset, dy: inset)
        let radius = max(0, cornerRadius - inset)
        guard notch != .zero else {
            return Path(roundedRect: rect, cornerRadius: radius, style: .continuous)
        }

        let innerX = rect.minX + notch.width
        let innerY = rect.maxY - notch.height
        let small = min(radius, notch.width / 2)
        // Clockwise from the top right.
        let corners: [(point: CGPoint, radius: CGFloat)] = [
            (CGPoint(x: rect.maxX, y: rect.minY), radius),
            (CGPoint(x: rect.maxX, y: rect.maxY), radius),
            (CGPoint(x: innerX, y: rect.maxY), radius),
            (CGPoint(x: innerX, y: innerY), small),
            (CGPoint(x: rect.minX, y: innerY), small),
            (CGPoint(x: rect.minX, y: rect.minY), radius),
        ]
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        for (index, corner) in corners.enumerated() {
            let next = corners[(index + 1) % corners.count]
            path.addArc(tangent1End: corner.point, tangent2End: next.point, radius: corner.radius)
        }
        path.closeSubpath()
        return path
    }

    nonisolated func inset(by amount: CGFloat) -> KeycapShape {
        var copy = self
        copy.inset += amount
        return copy
    }
}
