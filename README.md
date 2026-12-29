<div align="center">

<img src="Klaviatura/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" height="128" alt="Klaviatura app icon">

# Klaviatura

**See what every key types, right above your Dock.**

A see-through keyboard for macOS that follows your layout, lights up as you type<br>and suggests words in the language you are writing.

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Docs/keyboard-dark.webp">
  <img src="Docs/keyboard-light.webp" width="830" alt="A note being written in Ukrainian. Above the Dock, Klaviatura shows the Ukrainian layout on a glass keyboard with the last pressed key lit up, and a bar above it suggests ways to finish the word.">
</picture>

</div>

<br>

Klaviatura (*клавіатура*) is Ukrainian for “keyboard”. It is for anyone who writes in a language whose letters are not printed on their keys. Switch to that language and the keyboard rises out of the Dock. Switch back and it sinks away again.

## What it does

- **Follows you.** The letters change with the layout, shift, caps lock and option, and pressed keys light up.
- **Suggests words** as you type and after each one, from the same source as the macOS Keyboard Viewer. Click one to put it in.
- **Shows up only when you want it.** You choose which layouts bring up the keyboard. Layouts with other scripts, such as Ukrainian, are on from the start, and Latin ones are off.
- **Stays out of the way.** It never takes focus, and clicks go straight through the keys to the app underneath.
- **Works with any layout** you have turned on in macOS, on both ISO and ANSI keyboards. [30 of them](#languages) are tested one by one.
- **Can replace the macOS input menu.** Its menu bar icon shows the current layout and switches between them.

## Two styles

<table>
  <tr>
    <th width="50%">Glass</th>
    <th width="50%">Translucent</th>
  </tr>
  <tr>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="Docs/style-glass-dark.webp">
        <img src="Docs/style-glass-light.webp" alt="The glass keyboard over a page of text, which is blurred behind the keys">
      </picture>
    </td>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="Docs/style-translucent-dark.webp">
        <img src="Docs/style-translucent-light.webp" alt="The translucent keyboard over the same page, where the text can still be read behind the keys">
      </picture>
    </td>
  </tr>
  <tr>
    <td>Liquid Glass, which blurs and bends what is behind it.</td>
    <td>A plain tint without blur, so you can read the text underneath.</td>
  </tr>
</table>

You can adjust the opacity of either style, and the size of the keyboard, in Settings. Both follow light and dark mode, and respect Reduce Motion and Reduce Transparency.

## Languages

| | Layouts |
| --- | --- |
| **Keys and suggestions** | Arabic, Brazilian Portuguese, British English, Czech, Danish, Dutch, Finnish, French, German, Greek, Hebrew, Hindi, Hungarian, Italian, Latin American Spanish, Norwegian, Polish, Portuguese, Romanian, Spanish, Swedish, Turkish, Ukrainian, U.S. English, Vietnamese |
| **Keys only** | Chinese (Pinyin, Zhuyin and Cangjie), Japanese, Korean, Persian, Thai |

Suggestions need a macOS dictionary, which Persian and Thai do not have. Chinese, Japanese and Korean are typed with an input method, which handles the words itself.

Other layouts work too, with suggestions wherever macOS has a dictionary for the language.

## Install

You need macOS 26 or later.

1. Download the disk image from the [latest release](https://github.com/klr/klaviatura/releases/latest).
2. Open it and drag Klaviatura to Applications.
3. Open Klaviatura and allow **Accessibility** access when it asks. Without it, the keyboard still follows the layout, shift and caps lock, but it cannot light up keys or suggest words.

To build it yourself instead, you need Xcode 27 or later:

```bash
Scripts/install.sh
```

This builds Klaviatura, copies it to `/Applications` and opens it. If you are not on the development team set in the Xcode project, choose your own under **Signing & Capabilities** first.

## Privacy

Klaviatura needs Accessibility access to see key presses, read the word you are typing and put in a suggestion.

- Nothing you type is saved or sent anywhere.
- It listens to keys only while the keyboard is showing.
- Key highlights and suggestions pause while a password field is active.

## Adding a language

Turn on the layout in System Settings, and Klaviatura picks it up. Characters come from macOS, so there are no key tables to write.

There are two exceptions:

- **The wrong dictionary.** Klaviatura uses the first language macOS lists for the layout. Where another dictionary fits better, add a profile to `LanguageProfile.builtIn` in [LanguageProfile.swift](Packages/KlaviaturaCore/Sources/KlaviaturaCore/LanguageProfile.swift):

  ```swift
  LanguageProfile(
      inputSourceIDs: ["com.apple.keylayout.Australian"],
      spellingLanguage: "en_AU"
  ),
  ```

- **An input method with letters of its own.** macOS keeps those letters in a hidden layout. Say which one in [InputMethodLayout.swift](Packages/KlaviaturaCore/Sources/KlaviaturaCore/InputMethodLayout.swift).

To have a layout tested along with the others, add it to `supportedLayouts` in [SupportedLayoutTests.swift](Packages/KlaviaturaCore/Tests/KlaviaturaCoreTests/SupportedLayoutTests.swift).

## Development

Klaviatura is written in Swift 6 with SwiftUI and AppKit, and has no third-party dependencies.

| Where | What |
| --- | --- |
| [`Packages/KlaviaturaCore`](Packages/KlaviaturaCore) | Layouts, key positions, suggestions and text handling, with tests |
| [`Klaviatura/App`](Klaviatura/App) | Startup, preferences, and what connects the parts |
| [`Klaviatura/Overlay`](Klaviatura/Overlay) | The keyboard, its window and its animation |
| [`Klaviatura/System`](Klaviatura/System) | Key presses, the Dock, other apps’ text, and private macOS functions |
| [`Klaviatura/MenuBar`](Klaviatura/MenuBar) | The menu bar icon and its menu |
| [`Klaviatura/Settings`](Klaviatura/Settings) | The settings window |

Run the tests:

```bash
swift test --package-path Packages/KlaviaturaCore
```

Format the code, following `.swift-format`:

```bash
xcrun swift-format format --in-place --recursive Klaviatura Packages/KlaviaturaCore
```

Debug builds take two launch arguments: `-KeyboardShape ansi` (or `iso`) draws another key arrangement, and `-AnimationSpeed 0.1` slows the show and hide animation down.

### Releasing

```bash
Scripts/release.sh 0.1.0 --draft
```

Set the same version as `MARKETING_VERSION` in the Xcode project first, then commit and push. This builds the app, signs it, has Apple check it and puts the finished disk image in a draft release on GitHub. Nobody else sees the draft until you publish it. Without `--draft`, the disk image only ends up in `build/Release`.

It needs two things on your Mac, once:

1. A **Developer ID Application** certificate, made in Xcode under **Settings › Apple Accounts › Manage Certificates**. Only the team’s Account Holder can make one.
2. A sign-in for Apple’s notary service, saved in the keychain. This asks for an Apple ID and an [app-specific password](https://support.apple.com/102654), or an App Store Connect API key:

   ```bash
   xcrun notarytool store-credentials klaviatura
   ```

### Private macOS functions

The Dock’s exact position, full-screen detection and the menu bar labels come from undocumented functions, so Klaviatura cannot go on the App Store. Each one is looked up while the app runs and has a fallback if it goes missing. All but one are in [PrivateAPI.swift](Klaviatura/System/PrivateAPI.swift); the label lookup is in [InputSource.swift](Packages/KlaviaturaCore/Sources/KlaviaturaCore/InputSource.swift).
