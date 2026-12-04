import SwiftUI

struct FocusModeSettingsSection: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Section {
            Toggle(isOn: $settings.focusModeEnabled) {
                SettingsRowTitle(.windowManagementFocusMode, "Enable Focus Mode")
            }
            LabeledContent {
                Slider(value: Binding(
                    get: { Double(settings.focusModeStrength) },
                    set: { settings.focusModeStrength = Int($0.rounded()) }), in: 0...100, step: 1)
                    .accessibilityLabel("Blur strength")
                Text("\(settings.focusModeStrength)%")
                    .monospacedDigit()
            } label: {
                SettingsRowTitle(.windowManagementFocusMode, "Blur strength")
            }
            .disabled(!settings.focusModeEnabled)
            Text("Blurs the workspace behind the front window on its monitor, keeping the menu bar clear.")
                .foregroundStyle(.secondary)
            Text("Reduce Transparency disables the effect.")
                .foregroundStyle(.secondary)
        } header: {
            SettingsSectionHeader(.windowManagementFocusMode)
        }
    }
}
