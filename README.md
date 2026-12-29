# Klaviatura

A see-through keyboard that rests above the Dock and shows what each key types in the current layout. Made for writing in a language whose letters are not printed on your keys.

- Follows the active input source, shift, caps lock and option.
- Lights up keys as you press them.
- Suggests words, using the same source as the macOS Keyboard Viewer.
- Appears only for the layouts you choose.
- Replaces the macOS input menu: its menu bar icon shows the current layout and switches between them.

Requires macOS 26 or later.

## Install

```bash
Scripts/install.sh
```

This builds the app with the development team set in the Xcode project, copies it to `/Applications` and opens it.

Klaviatura asks for **Accessibility** access, which it needs to see key presses, read the word being typed and insert a suggestion. Without it, the keyboard still follows the layout, shift and caps lock. It listens to keys only while the keyboard is showing, and nothing you type is saved or sent anywhere. Suggestions and highlights pause while a password field is active.

## Adding a language

Any layout turned on in System Settings works as it is. Characters come from macOS, so there are no key tables to write.

Add an entry to `LanguageProfile.builtIn` in [LanguageProfile.swift](Packages/KlaviaturaCore/Sources/KlaviaturaCore/LanguageProfile.swift) only when a layout needs a particular spelling dictionary or menu bar badge:

```swift
LanguageProfile(
    inputSourceIDs: ["com.apple.keylayout.British"],
    spellingLanguage: "en_GB"
),
```

Swedish, Ukrainian and US English have entries.

## Code

| Where | What |
| --- | --- |
| `Packages/KlaviaturaCore` | Layouts, key positions, suggestions and text handling, with tests |
| `Klaviatura/Overlay` | The keyboard, its window and its animation |
| `Klaviatura/System` | Key presses, the Dock, other apps' text, and private macOS functions |
| `Klaviatura/MenuBar`, `Klaviatura/Settings` | The menu bar icon and the settings window |

Run the tests:

```bash
swift test --package-path Packages/KlaviaturaCore
```

Format the code, following `.swift-format`:

```bash
xcrun swift-format format --in-place --recursive Klaviatura Packages/KlaviaturaCore
```

Debug builds take two launch arguments: `-KeyboardShape ansi` (or `iso`) draws another key arrangement, and `-AnimationSpeed 0.1` slows the show and hide animation down.

## Private macOS functions

The Dock's exact position, full-screen detection and the menu bar labels come from undocumented functions, so the app cannot go on the App Store. Each is looked up while the app runs and has a fallback if it goes missing. All but one are in [PrivateAPI.swift](Klaviatura/System/PrivateAPI.swift); the label lookup is in [InputSource.swift](Packages/KlaviaturaCore/Sources/KlaviaturaCore/InputSource.swift).
