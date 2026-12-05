import Foundation
import Testing
@testable import Tinycast

extension PaletteEscapeTests {
    @Test func storeEscapePreservesNavigationOrder() {
        for press in [
            Press(testDescription: "details", mode: .extensionStoreDetail, canGoBack: true, expected: .goBack),
            Press(testDescription: "listing", mode: .extensionStore, canGoBack: true, expected: .goBack),
            Press(testDescription: "search", query: "github", mode: .extensionStore, canGoBack: true, expected: .clearQuery),
            Press(testDescription: "menu", menuOpen: true, mode: .extensionStore, canGoBack: true, expected: .closeMenu)
        ] { #expect(press.action == press.expected) }
    }
}
