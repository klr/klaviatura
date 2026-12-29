import Testing

@testable import KlaviaturaCore

/// A layout Klaviatura promises to get right, with what is expected of it.
struct SupportedLayout: Sendable, CustomTestStringConvertible {
    let name: String
    let id: String
    /// The three letter rows on an ISO keyboard, taken from the published layouts.
    let rows: [String]
    /// The dictionary for suggestions and the start of a word to try it with. Input methods and
    /// languages that macOS has no dictionary for have none.
    var spelling: (dictionary: String, word: String)?
    let badge: String
    var showsByDefault = false

    var testDescription: String { name }
}

/// The 30 layouts listed in the README. Chinese is in three times, once for each way to type it.
let supportedLayouts = [
    SupportedLayout(
        name: "U.S. English", id: "com.apple.keylayout.US",
        rows: ["q w e r t y u i o p [ ]", "a s d f g h j k l ; ' \\", "` z x c v b n m , . /"],
        spelling: ("en", "colo"), badge: "US"),
    SupportedLayout(
        name: "British English", id: "com.apple.keylayout.British",
        rows: ["q w e r t y u i o p [ ]", "a s d f g h j k l ; ' \\", "` z x c v b n m , . /"],
        spelling: ("en_GB", "colo"), badge: "GB"),
    SupportedLayout(
        name: "Swedish", id: "com.apple.keylayout.Swedish-Pro",
        rows: ["q w e r t y u i o p å ¨", "a s d f g h j k l ö ä '", "< z x c v b n m , . -"],
        spelling: ("sv", "kaf"), badge: "SE"),
    SupportedLayout(
        name: "Ukrainian", id: "com.apple.keylayout.Ukrainian-PC",
        rows: ["й ц у к е н г ш щ з х ї", "ф і в а п р о л д ж є ʼ", "ґ я ч с м и т ь б ю ."],
        spelling: ("uk", "добр"), badge: "УК", showsByDefault: true),
    SupportedLayout(
        name: "German", id: "com.apple.keylayout.German",
        rows: ["q w e r t z u i o p ü +", "a s d f g h j k l ö ä #", "< y x c v b n m , . -"],
        spelling: ("de", "Kaff"), badge: "DE"),
    SupportedLayout(
        name: "French", id: "com.apple.keylayout.French",
        rows: ["a z e r t y u i o p ^ $", "q s d f g h j k l m ù `", "< w x c v b n , ; : ="],
        spelling: ("fr", "caf"), badge: "FR"),
    SupportedLayout(
        name: "Spanish", id: "com.apple.keylayout.Spanish-ISO",
        rows: ["q w e r t y u i o p ` +", "a s d f g h j k l ñ ´ ç", "< z x c v b n m , . -"],
        spelling: ("es", "caf"), badge: "ES"),
    SupportedLayout(
        name: "Latin American Spanish", id: "com.apple.keylayout.LatinAmerican",
        rows: ["q w e r t y u i o p ´ +", "a s d f g h j k l ñ { }", "< z x c v b n m , . -"],
        spelling: ("es", "caf"), badge: "LA"),
    SupportedLayout(
        name: "Italian", id: "com.apple.keylayout.Italian-Pro",
        rows: ["q w e r t y u i o p è +", "a s d f g h j k l ò à ù", "< z x c v b n m , . -"],
        spelling: ("it", "caf"), badge: "IT"),
    SupportedLayout(
        name: "Brazilian Portuguese", id: "com.apple.keylayout.Brazilian-Pro",
        rows: ["q w e r t y u i o p [ ]", "a s d f g h j k l ; ' \\", "` z x c v b n m , . /"],
        spelling: ("pt_BR", "caf"), badge: "BR"),
    SupportedLayout(
        name: "Portuguese", id: "com.apple.keylayout.Portuguese",
        rows: ["q w e r t y u i o p º ´", "a s d f g h j k l ç ~ \\", "< z x c v b n m , . -"],
        spelling: ("pt_BR", "autocar"), badge: "PT"),
    SupportedLayout(
        name: "Dutch", id: "com.apple.keylayout.Dutch",
        rows: ["q w e r t y u i o p [ ]", "a s d f g h j k l ; ' \\", "` z x c v b n m , . /"],
        spelling: ("nl", "kof"), badge: "NL"),
    SupportedLayout(
        name: "Polish", id: "com.apple.keylayout.PolishPro",
        rows: ["q w e r t y u i o p [ ]", "a s d f g h j k l ; ' \\", "` z x c v b n m , . /"],
        spelling: ("pl", "kaw"), badge: "PL"),
    SupportedLayout(
        name: "Turkish", id: "com.apple.keylayout.Turkish-QWERTY-PC",
        rows: ["q w e r t y u ı o p ğ ü", "a s d f g h j k l ş i ,", "< z x c v b n m ö ç ."],
        spelling: ("tr", "kahv"), badge: "TR"),
    SupportedLayout(
        name: "Danish", id: "com.apple.keylayout.Danish",
        rows: ["q w e r t y u i o p å ¨", "a s d f g h j k l æ ø '", "< z x c v b n m , . -"],
        spelling: ("da", "kaf"), badge: "DK"),
    SupportedLayout(
        name: "Norwegian", id: "com.apple.keylayout.Norwegian",
        rows: ["q w e r t y u i o p å ¨", "a s d f g h j k l ø æ @", "< z x c v b n m , . -"],
        spelling: ("nb", "kaf"), badge: "NO"),
    SupportedLayout(
        name: "Finnish", id: "com.apple.keylayout.Finnish",
        rows: ["q w e r t y u i o p å ¨", "a s d f g h j k l ö ä '", "< z x c v b n m , . -"],
        spelling: ("fi", "kahv"), badge: "FI"),
    SupportedLayout(
        name: "Czech", id: "com.apple.keylayout.Czech",
        rows: ["q w e r t z u i o p ú )", "a s d f g h j k l ů § ¨", "\\ y x c v b n m , . -"],
        spelling: ("cs", "káv"), badge: "CZ"),
    SupportedLayout(
        name: "Hungarian", id: "com.apple.keylayout.Hungarian",
        rows: ["q w e r t z u i o p ő ú", "a s d f g h j k l é á ű", "í y x c v b n m , . -"],
        spelling: ("hu", "káv"), badge: "HU"),
    SupportedLayout(
        name: "Romanian", id: "com.apple.keylayout.Romanian-Standard",
        rows: ["q w e r t y u i o p ă î", "a s d f g h j k l ș ț â", "\\ z x c v b n m , . /"],
        spelling: ("ro", "caf"), badge: "RO"),
    SupportedLayout(
        name: "Greek", id: "com.apple.keylayout.Greek",
        rows: ["; ς ε ρ τ υ θ ι ο π [ ]", "α σ δ φ γ η ξ κ λ ΄ ' \\", "` ζ χ ψ ω β ν μ , . /"],
        spelling: ("el", "καφ"), badge: "λ", showsByDefault: true),
    SupportedLayout(
        name: "Arabic", id: "com.apple.keylayout.Arabic",
        rows: ["ض ص ث ق ف غ ع ه خ ح ج ة", "ش س ي ب ل ا ت ن م ك ؛ \\", "ـ ظ ط ذ د ز ر و ، . /"],
        spelling: ("ar", "قهو"), badge: "ع", showsByDefault: true),
    SupportedLayout(
        name: "Hebrew", id: "com.apple.keylayout.Hebrew",
        rows: ["/ ׳ ק ר א ט ו ן ם פ ] [", "ש ד ג כ ע י ח ל ך ף , \u{5BF}", "; ז ס ב ה נ מ צ ת ץ ."],
        spelling: ("he", "קפ"), badge: "א", showsByDefault: true),
    SupportedLayout(
        name: "Persian", id: "com.apple.keylayout.Persian-ISIRI2901",
        rows: ["ض ص ث ق ف غ ع ه خ ح ج چ", "ش س ی ب ل ا ت ن م ک گ \\", " ظ ط ز ر ذ د پ و . /"],
        badge: "ف", showsByDefault: true),
    SupportedLayout(
        name: "Hindi", id: "com.apple.keylayout.Devanagari",
        rows: ["ौ ै ा ी ू ब ह ग द ज ड ़", "ो े ् ि ु प र क त च ट ॉ", "₹  ं म न व ल स , . य"],
        spelling: ("hi", "चा"), badge: "हि", showsByDefault: true),
    SupportedLayout(
        name: "Thai", id: "com.apple.keylayout.Thai",
        rows: ["ๆ ไ ำ พ ะ ั ี ร น ย บ ล", "ฟ ห ก ด เ ้ ่ า ส ว ง ฃ", "- ผ ป แ อ ิ ื ท ม ใ ฝ"],
        badge: "ก", showsByDefault: true),
    SupportedLayout(
        name: "Vietnamese", id: "com.apple.keylayout.Vietnamese",
        rows: ["q w e r t y u i o p ư ơ", "a s d f g h j k l ; ' \\", "` z x c v b n m , . /"],
        spelling: ("vi", "ph"), badge: "VI"),
    SupportedLayout(
        name: "Korean", id: "com.apple.inputmethod.Korean.2SetKorean",
        rows: ["ㅂ ㅈ ㄷ ㄱ ㅅ ㅛ ㅕ ㅑ ㅐ ㅔ [ ]", "ㅁ ㄴ ㅇ ㄹ ㅎ ㅗ ㅓ ㅏ ㅣ ; ' \\", "₩ ㅋ ㅌ ㅊ ㅍ ㅠ ㅜ ㅡ , . /"],
        badge: "한", showsByDefault: true),
    SupportedLayout(
        name: "Japanese", id: "com.apple.inputmethod.Kotoeri.KanaTyping.Japanese",
        rows: ["た て い す か ん な に ら せ ゛ む", "ち と し は き く ま の り れ け へ", "` つ さ そ ひ こ み も ね る め"],
        badge: "あ", showsByDefault: true),
    SupportedLayout(
        name: "Chinese, Pinyin", id: "com.apple.inputmethod.SCIM.ITABC",
        rows: ["q w e r t y u i o p 【 】", "a s d f g h j k l ； ' 、", "· z x c v b n m ， 。 /"],
        badge: "拼音"),
    SupportedLayout(
        name: "Chinese, Zhuyin", id: "com.apple.inputmethod.TCIM.Zhuyin",
        rows: ["ㄆ ㄊ ㄍ ㄐ ㄔ ㄗ ㄧ ㄛ ㄟ ㄣ 「 」", "ㄇ ㄋ ㄎ ㄑ ㄕ ㄘ ㄨ ㄜ ㄠ ㄤ ' 、", "· ㄈ ㄌ ㄏ ㄒ ㄖ ㄙ ㄩ ㄝ ㄡ ㄥ"],
        badge: "注音", showsByDefault: true),
    SupportedLayout(
        name: "Chinese, Cangjie", id: "com.apple.inputmethod.TCIM.Cangjie",
        rows: ["手 田 水 口 廿 卜 山 戈 人 心 「 」", "日 尸 木 火 土 竹 十 大 中 ； ' 、", "· 重 難 金 女 月 弓 一 ， 。 /"],
        badge: "倉頡", showsByDefault: true),
]

@MainActor
@Suite(.serialized)
struct SupportedLayoutTests {
    @Test(arguments: supportedLayouts)
    func keysMatchTheLayout(_ layout: SupportedLayout) throws {
        let translator = try #require(KeyTranslator(source: installedSource(layout.id)))
        let keys = PhysicalKeyboard(shape: .iso).keys.filter { $0.role == .character }
        for (row, expected) in layout.rows.enumerated() {
            let letters = keys.filter { Int($0.y) == row + 1 }.map { translator.legend(for: $0.keyCode).text }
            #expect(letters.joined(separator: " ") == expected)
        }
    }

    @Test(arguments: supportedLayouts)
    func badgeAndDefaults(_ layout: SupportedLayout) throws {
        let source = try installedSource(layout.id)
        // With another Latin layout around, so that the label is not just "A".
        let others = try ["US", "Swedish-Pro"].map { try installedSource("com.apple.keylayout." + $0) }
        #expect(source.badge(among: others + [source]) == layout.badge)
        #expect(LayoutVisibility().isShown(for: source) == layout.showsByDefault)
    }

    @Test(arguments: supportedLayouts)
    func completesWords(_ layout: SupportedLayout) async throws {
        let engine = SuggestionEngine()
        let language = try installedSource(layout.id).profile.spellingLanguage
        guard let (dictionary, word) = layout.spelling else {
            #expect(language.flatMap(engine.dictionary) == nil)
            return
        }
        #expect(language.flatMap(engine.dictionary) == dictionary)

        // macOS loads the words of a language after they are first asked for.
        var words: [String] = []
        for _ in 0..<20 {
            words = await engine.suggestions(for: TypedText(word), language: dictionary).map(\.text)
            if words.dropFirst().contains(where: { $0.hasPrefix(word) }) { break }
            try await Task.sleep(for: .milliseconds(250))
        }
        #expect(words.first == word)
        #expect(words.dropFirst().contains { $0.hasPrefix(word) }, "\(words)")
    }

    @Test func latinInputMethodsHaveNoLettersOfTheirOwn() throws {
        for id in ["Kotoeri.RomajiTyping.Japanese", "VietnameseIM.VietnameseTelex"] {
            let source = try installedSource("com.apple.inputmethod." + id)
            #expect(source.isInputMethod && source.hasLatinKeys && source.layoutData == nil)
            #expect(source.profile.spellingLanguage == nil)
        }
    }

    @Test func inputMethodOnAFrenchLayoutStillHasLatinKeys() throws {
        var romaji = try installedSource("com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese")
        romaji.layoutData = try installedSource("com.apple.keylayout.French").layoutData
        #expect(romaji.hasLatinKeys)
    }

    @Test func britishEnglishUsesBritishSpelling() async {
        let typed = TypedText("my favourite colo")
        let words = await SuggestionEngine().suggestions(for: typed, language: "en_GB").map(\.text)
        #expect(words.contains("colour"))
        #expect(!words.contains("color"))
    }
}
