import Carbon
import Foundation
import Observation

/// The keyboard layouts enabled in macOS and the one in use, kept up to date.
@MainActor
@Observable
public final class InputSourceStore {
    public private(set) var sources: [InputSource] = []
    public private(set) var current: InputSource?

    @ObservationIgnored private var observers: [SystemNotificationObserver] = []

    public init() {
        refresh()
        let names = [
            kTISNotifySelectedKeyboardInputSourceChanged,
            kTISNotifyEnabledKeyboardInputSourcesChanged,
        ]
        observers = names.compactMap(\.self).map { name in
            SystemNotificationObserver(Notification.Name(name as String)) { [weak self] in
                self?.refresh()
            }
        }
    }

    public func refresh() {
        let sources = Self.installedSources(includingDisabled: false)
        if sources != self.sources { self.sources = sources }

        let current = Self.currentSource()
        if current != self.current { self.current = current }
    }

    /// Switches macOS to another enabled layout. The change comes back as a notification.
    public func select(_ source: InputSource) {
        guard
            let match = Self.tisSources(includingDisabled: false).first(where: {
                $0.property(kTISPropertyInputSourceID) == source.id
            })
        else { return }
        TISSelectInputSource(match)
    }

    /// Opens the Emoji & Symbols viewer for the app being typed in.
    public static func showCharacterPalette() {
        let filter = [kTISPropertyInputSourceID as String: "com.apple.CharacterPaletteIM"] as CFDictionary
        let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource]
        if let palette = list?.first { TISSelectInputSource(palette) }
    }

    private static func currentSource() -> InputSource? {
        guard let current = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
            var source = InputSource(current)
        else { return nil }
        if source.layoutData == nil { source.layoutData = currentLatinLayout()?.layoutData }
        return source
    }

    /// The layout that Pinyin, Romaji and the like are typed with.
    ///
    /// An input method picks it a moment after it is selected, and macOS then sends another
    /// notification. Until then the layout can still be the one from the last input method, such
    /// as kana, so use the last Latin one instead.
    private static func currentLatinLayout() -> InputSource? {
        let layouts = [
            TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
            TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
        ]
        return layouts.compactMap { $0.flatMap(InputSource.init) }.first(where: \.isLatin)
    }

    /// Keyboard layouts known to macOS. Pass `true` to include those not turned on in Settings.
    public static func installedSources(includingDisabled: Bool) -> [InputSource] {
        tisSources(includingDisabled: includingDisabled).compactMap(InputSource.init)
    }

    private static func tisSources(includingDisabled: Bool) -> [TISInputSource] {
        let filter =
            [
                kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
                kTISPropertyInputSourceIsSelectCapable as String: true,
            ] as CFDictionary
        let list = TISCreateInputSourceList(filter, includingDisabled)?.takeRetainedValue()
        return list as? [TISInputSource] ?? []
    }
}
