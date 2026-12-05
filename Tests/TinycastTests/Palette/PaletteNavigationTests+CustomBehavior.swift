import Foundation
import Testing
@testable import Tinycast

extension PaletteNavigationTests {
    @Test @MainActor func reopeningFilesPreservesEverythingSelection() {
        let files = PaletteState()
        #expect(files.fileSearchFilter == .useful)
        files.fileSearchFilter = .all
        files.prepare(mode: .launcher)
        files.prepare(mode: .fileSearch)
        #expect(files.fileSearchFilter == .all)
    }
}
