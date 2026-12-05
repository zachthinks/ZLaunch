import AppKit
import Carbon
import Foundation
import Testing

@testable import Tinycast

extension HotKeyTests {
    static func persistedLaunchDeckShortcut() {
        let data = Data(#"{"combo":{"_0":{"carbonModifiers":6912,"carbonKeyCode":49}}}"#.utf8)
        let binding = try? JSONDecoder().decode(HotKeyBinding.self, from: data)
        let expected = HotKeyBinding.combo(
            KeyShortcut(carbonKeyCode: kVK_Space, carbonModifiers: controlKey | optionKey | shiftKey | cmdKey))
        #expect(binding == expected, "existing LaunchDeck Hyper–Space decodes unchanged")
        #expect(binding?.conflicts(with: expected) == true, "Hyper–Space clashes remain detectable")
        let spelling = HotKeySpelling(characters: [kVK_Space: " "], hyperModifiers: controlKey | optionKey | shiftKey | cmdKey)
        #expect(spelling.binding(from: "hyper+space") == expected, "settings mirror recognizes Hyper–Space")
    }

    @Test @MainActor func customPersistedLaunchDeckShortcut() { Self.persistedLaunchDeckShortcut() }
}
