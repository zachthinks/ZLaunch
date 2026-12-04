import Foundation

@main
@MainActor
struct WindowSpaceSelectionTests {
    static func main() {
        let desktops: [UInt64] = [10, 30, 50]
        precondition(WindowSpaceSelection.neighbor(in: desktops, sourceID: 30, direction: .previous) == 10)
        precondition(WindowSpaceSelection.neighbor(in: desktops, sourceID: 30, direction: .next) == 50)
        precondition(WindowSpaceSelection.neighbor(in: desktops, sourceID: 10, direction: .previous) == nil)
        precondition(WindowSpaceSelection.neighbor(in: desktops, sourceID: 50, direction: .next) == nil)
        precondition(WindowSpaceSelection.neighbor(in: [10], sourceID: 10, direction: .next) == nil)
        precondition(WindowSpaceSelection.neighbor(in: [], sourceID: 10, direction: .previous) == nil)
        precondition(WindowSpaceSelection.neighbor(in: desktops, sourceID: 20, direction: .next) == nil)
        precondition(WindowSpaceSelection.neighbor(in: [50, 10, 30], sourceID: 10, direction: .previous) == 50)
        precondition(WindowSpaceSelection.neighbor(in: [50, 10, 30], sourceID: 10, direction: .next) == 30)
        precondition(WindowSpaceSelection(desktopIDs: [10], sourceID: 10) == nil)
        precondition(WindowSpaceSelection(desktopIDs: [10, 20], sourceID: 99) == nil)
        let selection = WindowSpaceSelection(desktopIDs: [10, 20, 30], sourceID: 20)!
        precondition(selection.destinations.map(\.id) == [10, 30])
        precondition(selection.destinations.map(\.number) == [1, 3])
        precondition(selection.selectedID == 10)
        selection.step(-1)
        precondition(selection.selectedID == 10)
        selection.step(1)
        selection.step(1)
        precondition(selection.selectedID == 30)
        precondition(!selection.contains(30, in: [10, 20, 40]))
        precondition(!selection.contains(40, in: [10, 20, 40]))
        precondition(selection.contains(30, in: [30, 10, 20]))
        print("Window Space selection checks passed")
    }
}
