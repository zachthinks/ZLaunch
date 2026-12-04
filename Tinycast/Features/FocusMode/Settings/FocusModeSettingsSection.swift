import SwiftUI

struct FocusModeSettingsSection: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Section {
            Toggle(isOn: $settings.focusModeEnabled) {
                SettingsRowTitle(.windowManagementFocusMode, "Enable Focus Mode")
            }
            Group {
                Picker("Keep clear", selection: $settings.focusModeHighlightApp) {
                    Text("Active window").tag(false)
                    Text("Active app").tag(true)
                }
                if settings.focusModeHighlightApp {
                    appScopeNote
                }
                LabeledContent("Reveal workspace") {
                    ShortcutRecorder(action: .focusModeReveal)
                }
                Text("Hold your shortcut to reveal the workspace; release it to restore Focus Mode.")
                    .foregroundStyle(.secondary)
                Text("Choose a key combination, not a modifier-only shortcut.")
                    .foregroundStyle(.secondary)
                Toggle("Dim without blur", isOn: $settings.focusModeDimOnly)
                Toggle("Separate light and dark settings", isOn: $settings.focusModeSeparateAppearance)
                if settings.focusModeSeparateAppearance {
                    strengthRow("Light strength", value: $settings.focusModeStrength)
                    tintRow("Light tint", value: $settings.focusModeTint)
                    strengthRow("Dark strength", value: $settings.focusModeDarkStrength)
                    tintRow("Dark tint", value: $settings.focusModeDarkTint)
                } else {
                    strengthRow("Effect strength", value: $settings.focusModeStrength)
                    tintRow("Tint", value: $settings.focusModeTint)
                }
            }
            .disabled(!settings.focusModeEnabled)
            Text("Keeps the menu bar clear and affects only the active window’s monitor.")
                .foregroundStyle(.secondary)
            Text("Accessibility enables responsive window tracking.")
                .foregroundStyle(.secondary)
            Button("Open Accessibility Settings…") {
                Permissions.openAccessibilitySettings()
            }
            Text("Reduce Transparency disables blur; dimming remains available.")
                .foregroundStyle(.secondary)
        } header: {
            SettingsSectionHeader(.windowManagementFocusMode)
        }
    }

    private var appScopeNote: some View {
        Text("A single overlay keeps the app’s windows clear; intervening windows from other apps may also remain clear.")
            .foregroundStyle(.secondary)
    }

    private func strengthRow(_ title: LocalizedStringKey, value: Binding<Int>) -> some View {
        LabeledContent {
            Slider(value: Binding(
                get: { Double(value.wrappedValue) },
                set: { value.wrappedValue = Int($0.rounded()) }), in: 0...100, step: 1)
                .accessibilityLabel(Text(title))
            Text("\(value.wrappedValue)%")
                .monospacedDigit()
        } label: {
            Text(title)
        }
    }

    private func tintRow(_ title: LocalizedStringKey, value: Binding<String>) -> some View {
        Picker(selection: value) {
            Text("Neutral").tag("neutral")
            Text("Warm").tag("warm")
            Text("Cool").tag("cool")
        } label: {
            Text(title)
        }
    }
}
