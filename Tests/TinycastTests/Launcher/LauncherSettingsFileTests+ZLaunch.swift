import AppKit
import Carbon
import Foundation
import Testing

@testable import Tinycast

extension LauncherSettingsFileTests {
    static func testLaunchDeckDictationConflict() throws {
        let scratch = try ScratchDefaults("launchdeck-conflict")
        let hotKeys = HotKeyManager(defaults: scratch.defaults, center: FakeHotKeyCenter())
        let shortcuts = HotKeySettingsFile(hotKeys: hotKeys)
        let launchDeck = HotKeyAction.command(.shortcutPalette)
        let hyperSpace = HotKeyBinding.combo(
            KeyShortcut(carbonKeyCode: kVK_Space, carbonModifiers: cmdKey | controlKey | optionKey | shiftKey))
        hotKeys.setBinding(hyperSpace, for: launchDeck)
        hotKeys.setBinding(chord, for: .dictation)
        let binding = shortcuts.binding(for: .dictationShortcut, action: .dictation, name: "Dictation")
        let issues = binding.write("ctrl+option+shift+cmd+space".settingsJSON) + shortcuts.commit()
        #expect(issues.count == 1, "Dictation cannot take LaunchDeck's Hyper–Space")
        #expect(hotKeys.binding(for: launchDeck) == hyperSpace, "LaunchDeck keeps its existing binding")
        #expect(hotKeys.binding(for: .dictation) == chord, "a conflicting edit restores Dictation's old binding")
        #expect(launchDeck.defaultsKey == "hotkey.command:shortcut-palette", "LaunchDeck keeps its persisted preference key")
    }

    @Test @MainActor func customTestLaunchDeckDictationConflict() throws { try Self.testLaunchDeckDictationConflict() }
}
