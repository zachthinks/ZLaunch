import Testing
@testable import Tinycast
import Foundation

@MainActor
struct WindowSpaceSelectionTests {
    @Test func customBehavior() {
        let desktops: [UInt64] = [10, 30, 50]
        #expect(WindowSpaceSelection.neighbor(in: desktops, sourceID: 30, direction: .previous) == 10)
        #expect(WindowSpaceSelection.neighbor(in: desktops, sourceID: 30, direction: .next) == 50)
        #expect(WindowSpaceSelection.neighbor(in: desktops, sourceID: 10, direction: .previous) == nil)
        #expect(WindowSpaceSelection.neighbor(in: desktops, sourceID: 50, direction: .next) == nil)
        #expect(WindowSpaceSelection.neighbor(in: [10], sourceID: 10, direction: .next) == nil)
        #expect(WindowSpaceSelection.neighbor(in: [], sourceID: 10, direction: .previous) == nil)
        #expect(WindowSpaceSelection.neighbor(in: desktops, sourceID: 20, direction: .next) == nil)
        #expect(WindowSpaceSelection.neighbor(in: [50, 10, 30], sourceID: 10, direction: .previous) == 50)
        #expect(WindowSpaceSelection.neighbor(in: [50, 10, 30], sourceID: 10, direction: .next) == 30)
        #expect(WindowSpaceSelection(desktopIDs: [10], sourceID: 10) == nil)
        #expect(WindowSpaceSelection(desktopIDs: [10, 20], sourceID: 99) == nil)
        let selection = WindowSpaceSelection(desktopIDs: [10, 20, 30], sourceID: 20)!
        #expect(selection.destinations.map(\.id) == [10, 30])
        #expect(selection.destinations.map(\.number) == [1, 3])
        #expect(selection.selectedID == 10)
        selection.step(-1)
        #expect(selection.selectedID == 10)
        selection.step(1)
        selection.step(1)
        #expect(selection.selectedID == 30)
        #expect(!selection.contains(30, in: [10, 20, 40]))
        #expect(!selection.contains(40, in: [10, 20, 40]))
        #expect(selection.contains(30, in: [30, 10, 20]))

    }
}
