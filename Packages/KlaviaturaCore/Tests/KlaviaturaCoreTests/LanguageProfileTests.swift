import Testing

@testable import KlaviaturaCore

@MainActor
struct LanguageProfileTests {
    @Test(arguments: [
        ("com.apple.keylayout.Ukrainian-QWERTY", "uk"),
        ("com.apple.keylayout.ABC", "en"),
        ("com.apple.keylayout.USInternational-PC", "en"),
        ("com.apple.keylayout.British-PC", "en_GB"),
        ("com.apple.keylayout.SwissGerman", "de"),
        ("com.apple.keylayout.CanadianFrench-PC", "fr"),
        ("com.apple.keylayout.Brazilian-ABNT2", "pt_BR"),
    ])
    func variantsUseTheRightDictionary(id: String, language: String) throws {
        #expect(try installedSource(id).profile.spellingLanguage == language)
    }

    @Test func onlySomeScriptsRunFromRightToLeft() throws {
        for id in ["Arabic", "Hebrew", "Persian-ISIRI2901"] {
            #expect(try installedSource("com.apple.keylayout." + id).isRightToLeft)
        }
        for id in ["US", "Ukrainian-PC", "Devanagari", "Thai"] {
            #expect(try !installedSource("com.apple.keylayout." + id).isRightToLeft)
        }
    }

    @Test func badgesFollowTheSystemMenu() throws {
        let swedish = try installedSource("com.apple.keylayout.Swedish-Pro")
        let ukrainian = try installedSource("com.apple.keylayout.Ukrainian-PC")
        let us = try installedSource("com.apple.keylayout.US")

        #expect(swedish.badge(among: [swedish, ukrainian]) == "A")
        #expect(ukrainian.badge(among: [swedish, ukrainian]) == "УК")
        #expect(swedish.badge(among: [swedish, us, ukrainian]) == "SE")
        #expect(us.badge(among: [swedish, us, ukrainian]) == "US")
    }

    @Test func badgeFallsBackToTheLanguageCode() {
        let source = InputSource(id: "test", name: "Test", languages: ["uk"])
        #expect(source.badge(among: [source]) == "UK")
    }
}
