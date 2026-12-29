import KlaviaturaCore
import SwiftUI

/// The whole overlay: suggestions floating above the keyboard, moving as one.
struct OverlayView: View {
    let model: KeyboardModel
    let preferences: Preferences
    let onSelect: (Suggestion) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let metrics = OverlayMetrics(keySize: preferences.keySize)
        let isPresented = model.isPresented

        VStack(spacing: metrics.barSpacing) {
            SuggestionBar(model: model, preferences: preferences, metrics: metrics, onSelect: onSelect)
                .frame(height: metrics.barHeight)
            KeyboardView(model: model, unit: metrics.unit, style: preferences.style)
                .padding(metrics.padding)
                .overlayBackground(
                    preferences.style, opacity: preferences.opacity,
                    isPresented: isPresented, cornerRadius: metrics.cornerRadius
                )
        }
        .opacity(isPresented ? 1 : 0)
        .blur(radius: isPresented || reduceMotion ? 0 : 6)
        .scaleEffect(isPresented || reduceMotion ? 1 : 0.94, anchor: .bottom)
        .offset(y: isPresented || reduceMotion ? 0 : 24)
        .padding(OverlayMetrics.margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

private struct KeyboardView: View {
    let model: KeyboardModel
    let unit: CGFloat
    let style: OverlayStyle

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(model.keys) { key in
                KeyView(model: key, unit: unit, style: style)
                    .offset(x: key.key.x * unit, y: key.key.y * unit)
            }
        }
        .frame(
            width: PhysicalKeyboard.columns * unit, height: PhysicalKeyboard.rows * unit,
            alignment: .topLeading
        )
    }
}

/// Sizes shared by the views and the window around them.
struct OverlayMetrics {
    /// Room around the content for shadows and movement.
    static let margin: CGFloat = 40

    let unit: CGFloat

    init(keySize: Double) {
        unit = keySize
    }

    var padding: CGFloat { unit * 0.2 }
    var cornerRadius: CGFloat { unit * 0.2 + padding }
    var barHeight: CGFloat { unit * 0.78 }
    var barSpacing: CGFloat { unit * 0.18 }

    var keyboardSize: CGSize {
        CGSize(
            width: PhysicalKeyboard.columns * unit + padding * 2,
            height: PhysicalKeyboard.rows * unit + padding * 2
        )
    }

    var windowSize: CGSize {
        CGSize(
            width: keyboardSize.width + Self.margin * 2,
            height: keyboardSize.height + barSpacing + barHeight + Self.margin * 2
        )
    }
}
