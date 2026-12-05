import Foundation
import Testing
@testable import Tinycast

extension HotKeyTests {
    @Test func focusRevealRequiresACombination() {
        #expect(HotKeyAction.builtInActions.contains(.focusModeReveal))
        #expect(!HotKeyAction.focusModeReveal.acceptsModifierOnlyBinding)
        #expect(HotKeyAction.dictation.acceptsModifierOnlyBinding)
    }
}
