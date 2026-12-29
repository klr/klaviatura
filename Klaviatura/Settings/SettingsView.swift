import KlaviaturaCore
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    let preferences: Preferences
    let inputSources: InputSourceStore
    let access: AccessibilityAccess

    var body: some View {
        Form {
            if !access.isGranted { AccessSection(access: access) }
            LayoutsSection(preferences: preferences, inputSources: inputSources)
            AppearanceSection(preferences: preferences)
            SuggestionsSection(preferences: preferences)
            GeneralSection()
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct AccessSection: View {
    let access: AccessibilityAccess

    var body: some View {
        Section {
            LabeledContent {
                Button("Allow…") { access.request() }
            } label: {
                Text("Accessibility access is off")
                Text(
                    "Klaviatura needs it to show pressed keys and suggest words. What you type stays on this Mac and is never saved."
                )
            }
        }
    }
}

private struct LayoutsSection: View {
    @Bindable var preferences: Preferences
    let inputSources: InputSourceStore

    var body: some View {
        Section("Show the keyboard for") {
            ForEach(inputSources.sources) { source in
                Toggle(source.name, isOn: $preferences.layoutVisibility[source])
            }
        }
    }
}

extension LayoutVisibility {
    fileprivate subscript(source: InputSource) -> Bool {
        get { isShown(for: source) }
        set { setShown(newValue, for: source) }
    }
}

private struct AppearanceSection: View {
    @Bindable var preferences: Preferences

    var body: some View {
        Section {
            Picker("Style", selection: $preferences.style) {
                Text("Glass").tag(OverlayStyle.glass)
                Text("Translucent").tag(OverlayStyle.translucent)
            }
            .pickerStyle(.segmented)
            Slider(value: $preferences.opacity, in: Preferences.opacities) {
                Text("Opacity")
            } minimumValueLabel: {
                Image(systemName: "circle.dotted").accessibilityLabel("See-through")
            } maximumValueLabel: {
                Image(systemName: "circle.fill").accessibilityLabel("Solid")
            }
            Slider(value: $preferences.keySize, in: Preferences.keySizes) {
                Text("Size")
            } minimumValueLabel: {
                Image(systemName: "keyboard").imageScale(.small).accessibilityLabel("Small")
            } maximumValueLabel: {
                Image(systemName: "keyboard").imageScale(.large).accessibilityLabel("Large")
            }
        } header: {
            Text("Appearance")
        } footer: {
            Text("Translucent has no blur, so you can read what is behind the keyboard.")
        }
    }
}

private struct SuggestionsSection: View {
    @Bindable var preferences: Preferences

    var body: some View {
        Section {
            Toggle("Suggest words while typing", isOn: $preferences.showsSuggestions)
        }
    }
}

private struct GeneralSection: View {
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var hidesSystemMenu = !SystemInputMenu.isVisible

    private static let appActivations = NotificationCenter.default.publisher(
        for: NSApplication.didBecomeActiveNotification
    )

    var body: some View {
        Section {
            Toggle("Open at login", isOn: $opensAtLogin)
                .onChange(of: opensAtLogin) { setOpensAtLogin(opensAtLogin) }
            Toggle(isOn: $hidesSystemMenu) {
                Text("Hide the macOS input menu")
                Text("Klaviatura’s menu bar icon can switch layouts too.")
            }
            .onChange(of: hidesSystemMenu) { SystemInputMenu.isVisible = !hidesSystemMenu }
        }
        // Both can also be changed in System Settings.
        .onReceive(Self.appActivations) { _ in
            opensAtLogin = SMAppService.mainApp.status == .enabled
            hidesSystemMenu = !SystemInputMenu.isVisible
        }
    }

    private func setOpensAtLogin(_ isOn: Bool) {
        let service = SMAppService.mainApp
        guard isOn != (service.status == .enabled) else { return }
        // Whether or not this works, the switch goes on to show what macOS decided.
        try? isOn ? service.register() : service.unregister()
        opensAtLogin = service.status == .enabled
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
}
