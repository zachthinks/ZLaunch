import Foundation
import Testing
@testable import Tinycast

extension DeepLinkTests {
    @Test func customCommandsRequireConsentOnlyForCapture() {
        #expect(DeepLinkConsentPolicy.requiresConsent(.command(.askAIAboutWindow)))
        for command in [CommandID.shortcutPalette, .editShortcutPalette, .extensionStore] {
            #expect(!DeepLinkConsentPolicy.requiresConsent(.command(command)))
        }
    }
}
