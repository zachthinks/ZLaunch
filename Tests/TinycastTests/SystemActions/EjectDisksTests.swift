import Foundation
import Testing

@testable import Tinycast

@MainActor
struct EjectDisksTests {
    struct Busy: Error {}

    /// Stands in for DiskArbitration: each volume refuses its first `busyTries` ejects.
    final class FakeDisks {
        var mounted: Set<URL>
        var busyTries: [URL: Int]
        var pauses = 0

        init(_ volumes: [URL], busyTries: [URL: Int] = [:]) {
            mounted = Set(volumes)
            self.busyTries = busyTries
        }

        func eject(_ url: URL) throws {
            if let left = busyTries[url], left > 0 {
                busyTries[url] = left - 1
                throw Busy()
            }
            mounted.remove(url)
        }
    }

    let backup = URL(fileURLWithPath: "/Volumes/Time Machine")
    let stick = URL(fileURLWithPath: "/Volumes/Stick")

    func run(_ disks: FakeDisks, _ volumes: [URL]) async -> (ejected: Int, failures: [String]) {
        await SystemActionRunner.ejectVolumes(
            volumes, eject: { try disks.eject($0) }, isMounted: { disks.mounted.contains($0) },
            pause: { disks.pauses += 1 })
    }

    @Test func aBusyBackupDiskEjectsOnRetryInOnePress() async {
        let disks = FakeDisks([backup, stick], busyTries: [backup: 2])
        let outcome = await run(disks, [backup, stick])
        #expect(outcome.ejected == 2)
        #expect(outcome.failures.isEmpty)
        #expect(disks.mounted.isEmpty)
        #expect(disks.pauses == 2)
    }

    @Test func aDiskThatStaysBusyIsReportedAfterTheLastTry() async {
        let disks = FakeDisks([backup, stick], busyTries: [backup: 99])
        let outcome = await run(disks, [backup, stick])
        #expect(outcome.ejected == 1)
        #expect(outcome.failures.count == 1)
        #expect(outcome.failures.first?.hasPrefix("Time Machine:") == true)
        #expect(disks.pauses == 3)
    }

    @Test func freeDisksNeverPause() async {
        let disks = FakeDisks([backup, stick])
        let outcome = await run(disks, [backup, stick])
        #expect(outcome.ejected == 2)
        #expect(disks.pauses == 0)
    }
}
