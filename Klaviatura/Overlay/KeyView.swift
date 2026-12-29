import KlaviaturaCore
import SwiftUI

struct KeyView: View {
    let model: KeyModel
    let unit: CGFloat
    let style: OverlayStyle

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    private var spacing: CGFloat { unit * 0.11 }

    private var shape: KeycapShape {
        KeycapShape(
            cornerRadius: unit * (model.key.height < 1 ? 0.14 : 0.2),
            notch: model.key.notch > 0
                ? CGSize(width: unit * model.key.notch, height: unit) : .zero
        )
    }

    var body: some View {
        KeyLabel(model: model, unit: unit)
            // Center on the part that runs the full height, clear of the missing corner.
            .padding(.leading, unit * model.key.notch)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .legendHalo(style, isHidden: model.isPressed || model.isActive)
            .background {
                shape.fill(.primary.opacity(0.09))
                shape.fill(activeFill).opacity(model.isActive ? 0.85 : 0)
                shape.fill(.tint).opacity(model.isPressed ? 1 : 0)
                shape.strokeBorder(.primary.opacity(0.07), lineWidth: 0.5)
            }
            .padding(spacing / 2)
            .scaleEffect(model.isPressed && !reduceMotion ? 0.94 : 1)
            // Light up at once, let go softly.
            .animation(
                model.isPressed ? .easeOut(duration: 0.04) : .easeOut(duration: 0.32), value: model.isPressed
            )
            .animation(.easeOut(duration: 0.14), value: model.isActive)
            .frame(width: unit * model.key.width, height: unit * model.key.height)
            .accessibilityHidden(true)
    }

    // Fixed colors, because glass blends `primary` and `background` into itself until the symbol
    // can hardly be told from the key.
    private var activeFill: Color { colorScheme == .dark ? .white : .black }
    private var activeForeground: Color { colorScheme == .dark ? .black : .white }

    private var foreground: AnyShapeStyle {
        if model.isPressed { return AnyShapeStyle(.white) }
        if model.isActive { return AnyShapeStyle(activeForeground) }
        return AnyShapeStyle(.primary)
    }
}

private struct KeyLabel: View {
    let model: KeyModel
    let unit: CGFloat

    var body: some View {
        switch model.key.role {
        case .character:
            CharacterLabel(
                legend: model.legend, shiftLegend: model.shiftLegend,
                isPressed: model.isPressed, unit: unit
            )
        case .space:
            Color.clear
        case .delete:
            SymbolLabel(name: "delete.left", unit: unit)
        case .tab:
            SymbolLabel(name: "arrow.right.to.line", unit: unit)
        case .return:
            SymbolLabel(name: "return.left", unit: unit)
        case .arrow(let direction):
            SymbolLabel(name: direction.symbolName, unit: unit * 0.6)
        case .modifier(let modifier):
            SymbolLabel(name: modifier.symbolName(isOn: model.isActive), unit: unit)
        }
    }
}

private struct CharacterLabel: View {
    let legend: KeyLegend
    let shiftLegend: KeyLegend?
    let isPressed: Bool
    let unit: CGFloat

    /// Makes room for the small character next to one that would otherwise touch it.
    private var inset: CGFloat {
        shiftLegend != nil && legend.isFullWidth ? unit * 0.05 : 0
    }

    var body: some View {
        ZStack {
            Text(verbatim: legend.label)
                .font(.system(size: unit * 0.42, weight: .medium))
                .foregroundStyle(
                    legend.isDead && !isPressed ? AnyShapeStyle(.orange) : AnyShapeStyle(.foreground)
                )
                .id(legend)
                .transition(.opacity)
                .offset(x: inset, y: inset)
            if let shiftLegend {
                Text(verbatim: shiftLegend.label)
                    .font(.system(size: unit * 0.23, weight: .medium))
                    .foregroundStyle(
                        shiftLegend.isDead && !isPressed ? AnyShapeStyle(.orange) : AnyShapeStyle(.foreground)
                    )
                    .opacity(0.7)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.leading, unit * 0.12)
                    .padding(.top, unit * 0.07)
                    .transition(.opacity)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .animation(.easeOut(duration: 0.12), value: legend)
        .animation(.easeOut(duration: 0.12), value: shiftLegend)
    }
}

private struct SymbolLabel: View {
    let name: String
    let unit: CGFloat

    var body: some View {
        Image(systemName: name)
            .font(.system(size: unit * 0.32, weight: .medium))
    }
}

extension PhysicalKey.Direction {
    fileprivate var symbolName: String {
        switch self {
        case .left: "arrowtriangle.left.fill"
        case .right: "arrowtriangle.right.fill"
        case .up: "arrowtriangle.up.fill"
        case .down: "arrowtriangle.down.fill"
        }
    }
}

extension PhysicalKey.ModifierKey {
    fileprivate func symbolName(isOn: Bool) -> String {
        switch self {
        case .capsLock: isOn ? "capslock.fill" : "capslock"
        case .shift: isOn ? "shift.fill" : "shift"
        case .function: "globe"
        case .control: "control"
        case .option: "option"
        case .command: "command"
        }
    }
}
