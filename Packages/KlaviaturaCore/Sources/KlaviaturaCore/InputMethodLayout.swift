import Carbon
import Foundation

/// The letters that input methods put on the keys.
///
/// An input method turns keys into text on its own, so macOS has no key data for it. For the
/// ones that write with their own letters, macOS does have a layout showing where those letters
/// are, which it leaves out of Settings. Methods that are not listed here, such as Romaji and
/// Telex, are typed with an ordinary Latin layout.
enum InputMethodLayout {
    private static let layouts = [
        "Korean.2SetKorean": "2SetHangul",
        "Korean.3SetKorean": "3SetHangul",
        "Korean.390Sebulshik": "390Hangul",
        "Kotoeri.KanaTyping.Japanese": "KANA",
        "Kotoeri.KanaTyping.Japanese.Katakana": "KANA",
        "Kotoeri.KanaTyping.Japanese.HalfWidthKana": "KANA",
        "SCIM.ITABC": "PinyinKeyboard",
        "TCIM.Pinyin": "TraditionalPinyinKeyboard",
        "TCIM.Zhuyin": "ZhuyinBopomofo",
        "TCIM.ZhuyinEten": "ZhuyinEten",
        "TCIM.Cangjie": "CangjieKeyboard",
        "TCIM.Jianyi": "CangjieKeyboard",
    ]

    /// Key data for an input method, or `nil` if it has no letters of its own.
    static func data(for inputMethodID: String) -> Data? {
        let name = inputMethodID.trimmingPrefix("com.apple.inputmethod.")
        guard let layout = layouts[String(name)] else { return nil }
        let filter =
            [kTISPropertyInputSourceID as String: "com.apple.keylayout." + layout] as CFDictionary
        let matches = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        return matches?.first?.property(kTISPropertyUnicodeKeyLayoutData)
    }
}
