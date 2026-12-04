import Foundation

@Observable
final class WindowSpaceSelection {
    enum Direction {
        case previous
        case next
    }

    struct Destination: Identifiable, Equatable {
        let id: UInt64
        let number: Int
    }

    let destinations: [Destination]
    var selectedID: UInt64

    static func neighbor(in desktopIDs: [UInt64], sourceID: UInt64, direction: Direction) -> UInt64? {
        guard let index = desktopIDs.firstIndex(of: sourceID) else { return nil }
        let destination = index + (direction == .next ? 1 : -1)
        guard desktopIDs.indices.contains(destination) else { return nil }
        return desktopIDs[destination]
    }

    init?(desktopIDs: [UInt64], sourceID: UInt64) {
        guard desktopIDs.contains(sourceID) else { return nil }
        destinations = desktopIDs.enumerated().compactMap { index, id in
            id == sourceID ? nil : Destination(id: id, number: index + 1)
        }
        guard let first = destinations.first else { return nil }
        selectedID = first.id
    }

    func step(_ delta: Int) {
        guard let index = destinations.firstIndex(where: { $0.id == selectedID }) else { return }
        let next = min(max(index + delta, 0), destinations.count - 1)
        selectedID = destinations[next].id
    }

    func contains(_ id: UInt64, in currentIDs: [UInt64]) -> Bool {
        destinations.contains { $0.id == id } && currentIDs.contains(id)
    }
}
