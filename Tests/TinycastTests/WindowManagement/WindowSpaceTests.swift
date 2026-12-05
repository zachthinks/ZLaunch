import Foundation
import Testing

@testable import Tinycast

@MainActor
struct WindowSpaceTests {
    @Test(arguments: [[3], [1], [], [1, 3]] as [[UInt64]])
    func membershipMustSettleOnOnlyTheDestination(_ membership: [UInt64]) async {
        do {
            try await WindowSpaceAccess.verify(windowID: 42, on: 3) { id in
                #expect(id == 42)
                return membership
            }
            #expect(membership == [3])
        } catch {
            #expect(membership != [3])
        }
    }

    @Test func transientMembershipIsRejected() async {
        var reads = 0
        await #expect(throws: (any Error).self) {
            try await WindowSpaceAccess.verify(windowID: 42, on: 3) { _ in
                reads += 1
                return reads < 3 ? [3] : [1]
            }
        }
    }

    @Test func cancellationStopsVerification() async {
        let cancelled = Task {
            try await WindowSpaceAccess.verify(windowID: 42, on: 3) { _ in [3] }
        }
        cancelled.cancel()
        await #expect(throws: CancellationError.self) { try await cancelled.value }
    }
}
