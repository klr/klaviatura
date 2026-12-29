/// Which layouts bring up the keyboard. Only explicit choices are stored, so layouts added
/// later still get a sensible default.
public struct LayoutVisibility: Equatable, Sendable {
    public private(set) var choices: [String: Bool]

    public init(choices: [String: Bool] = [:]) {
        self.choices = choices
    }

    /// Unfamiliar letters are where an overview helps most, so those are on by default.
    public func isShown(for source: InputSource) -> Bool {
        choices[source.id] ?? !source.hasLatinKeys
    }

    public mutating func setShown(_ isShown: Bool, for source: InputSource) {
        choices[source.id] = isShown
    }

    /// With only Latin keys nothing would ever appear, so turn on the one in use.
    public mutating func applyFirstLaunchDefaults(sources: [InputSource], current: InputSource?) {
        guard choices.isEmpty, let current, sources.allSatisfy(\.hasLatinKeys) else { return }
        choices[current.id] = true
    }
}
