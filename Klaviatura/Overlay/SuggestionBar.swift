import KlaviaturaCore
import SwiftUI

/// Suggested words in a capsule above the keyboard. Appears only when there is something to
/// suggest, so the keyboard itself never moves.
struct SuggestionBar: View {
    let model: KeyboardModel
    let preferences: Preferences
    let metrics: OverlayMetrics
    let onSelect: (Suggestion) -> Void

    var body: some View {
        let isPresented = model.isPresented && !model.suggestions.isEmpty

        HStack(spacing: 2) {
            ForEach(model.suggestions) { suggestion in
                SuggestionButton(suggestion: suggestion, metrics: metrics, style: preferences.style) {
                    onSelect(suggestion)
                }
                .transition(.opacity)
            }
        }
        .environment(\.layoutDirection, model.isRightToLeft ? .rightToLeft : .leftToRight)
        .padding(.horizontal, metrics.barHeight * 0.12)
        .frame(height: metrics.barHeight)
        .overlayBackground(
            preferences.style, opacity: preferences.opacity,
            isPresented: isPresented, cornerRadius: metrics.barHeight / 2
        )
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .global)
        } action: {
            model.suggestionFrame = $0
        }
        .opacity(isPresented ? 1 : 0)
        .animation(.smooth(duration: 0.22), value: model.suggestions)
    }
}

private struct SuggestionButton: View {
    let suggestion: Suggestion
    let metrics: OverlayMetrics
    let style: OverlayStyle
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(verbatim: suggestion.text)
                .underline(suggestion.isTypedWord)
                .font(.system(size: metrics.unit * 0.3, weight: .medium))
                .lineLimit(1)
                .padding(.horizontal, metrics.unit * 0.3)
                .frame(height: metrics.barHeight * 0.76)
                .legendHalo(style)
                .background(.primary.opacity(isHovered ? 0.14 : 0), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(SuggestionButtonStyle())
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovered)
    }
}

private struct SuggestionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}
