import SwiftUI

/// Draws the surface behind the keys or suggestions in the chosen style.
struct OverlayBackground: ViewModifier {
    let style: OverlayStyle
    let opacity: Double
    let isPresented: Bool
    let cornerRadius: CGFloat

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .background {
                if style == .translucent || reduceTransparency {
                    shape.fill(.background.opacity(reduceTransparency ? 1 : opacity))
                    shape.strokeBorder(.primary.opacity(0.12), lineWidth: 0.5)
                }
            }
            // Going to and from `identity` makes the glass form and dissolve, not just fade.
            .glassEffect(glass, in: shape)
    }

    private var glass: Glass {
        guard style == .glass, isPresented, !reduceTransparency else { return .identity }
        return .regular.tint(Color(nsColor: .windowBackgroundColor).opacity(opacity))
    }
}

/// Keeps letters legible when there is no blur between them and what is behind the keyboard.
struct LegendHalo: ViewModifier {
    let style: OverlayStyle
    let isHidden: Bool

    func body(content: Content) -> some View {
        if style == .translucent {
            let color = Color(nsColor: .windowBackgroundColor).opacity(isHidden ? 0 : 0.9)
            content
                .shadow(color: color, radius: 1.5)
                .shadow(color: color, radius: 4)
                // Blurring some 70 halos again for every frame halves the frame rate when the
                // keyboard appears. This draws each one once and moves the result.
                .drawingGroup()
        } else {
            content
        }
    }
}

extension View {
    /// Apply where there is some room around the letters, since the halo is cut off at the edges.
    func legendHalo(_ style: OverlayStyle, isHidden: Bool = false) -> some View {
        modifier(LegendHalo(style: style, isHidden: isHidden))
    }

    func overlayBackground(
        _ style: OverlayStyle, opacity: Double, isPresented: Bool, cornerRadius: CGFloat
    ) -> some View {
        modifier(
            OverlayBackground(
                style: style, opacity: opacity, isPresented: isPresented, cornerRadius: cornerRadius
            )
        )
    }
}
