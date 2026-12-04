import Foundation

@main
@MainActor
struct WindowSpaceSelectionTests {
    static func main() {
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
