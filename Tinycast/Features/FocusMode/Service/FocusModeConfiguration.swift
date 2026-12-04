extension AppSettings {
    var focusModeOptions: FocusModePolicy.Options {
        FocusModePolicy.Options(
            enabled: focusModeEnabled, strength: focusModeStrength,
            highlightApp: focusModeHighlightApp,
            dimOnly: focusModeDimOnly, separateAppearance: focusModeSeparateAppearance,
            darkStrength: focusModeDarkStrength, tint: focusModeTint, darkTint: focusModeDarkTint)
    }
}
