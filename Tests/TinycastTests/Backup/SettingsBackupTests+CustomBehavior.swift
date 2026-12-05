import Foundation
import Testing
@testable import Tinycast

extension SettingsBackupTests {
    @Test func customPresentationAndFileFilterAreBackedUp() {
        #expect(SettingsBackupCoverage.mirrored["paletteStyle"] == .paletteStyle)
        #expect(SettingsBackupCoverage.mirrored["fileSearchFilter"] == .fileSearchFilter)
    }
}
