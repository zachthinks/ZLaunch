import Foundation
import Testing
@testable import Tinycast

extension PaletteFilterTests {
    @Test func storeOwnsItsCategoryFilter() {
        #expect(PaletteFilterAction.resolve(collapsed: false, mode: .extensionStore,
            commandHasAccessory: false) == .extensionStoreCategory)
        #expect(PaletteFilterAction.resolve(collapsed: false, mode: .extensionStoreDetail,
            commandHasAccessory: false) == .ignored)
    }
}
