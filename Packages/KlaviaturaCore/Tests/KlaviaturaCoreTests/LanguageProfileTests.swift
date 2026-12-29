import Testing

@testable import KlaviaturaCore

@MainActor
struct LanguageProfileTests {
    @Test(arguments: [
        ("com.apple.keylayout.Swedish-Pro", "sv", true),
        ("com.apple.keylayout.Ukrainian-PC", "uk", false),
        ("com.apple.keylayout.US", "en", true),
        ("com.apple.keylayout.ABC", "en", true),
        ("com.apple.keylayout.German", "de", true),
        ("com.apple.keylayout.Greek", "el", false),
    ])
    func languageAndScript(id: String, language: String, isLatin: Bool) throws {
        let source = try installedSource(id)
        #expect(source.profile.spellingLanguage == language)
        #expect(source.isLatin == isLatin)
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
