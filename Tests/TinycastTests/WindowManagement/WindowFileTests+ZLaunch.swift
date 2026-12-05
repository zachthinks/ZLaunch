import AppKit
import Carbon
import Foundation
import Testing

@testable import Tinycast

@MainActor
extension WindowFileTests {
    static func testArrangementFiles() {
        let display = WindowLayoutDisplay(uuid: "external", name: "Monitor")
        var entry = WindowLayoutEntry(bundleID: "com.apple.Terminal", display: display, space: 2, fallbackSpace: 1)
        entry.terminalWindowID = 42
        let arrangement = WindowLayoutArrangement(name: "Docked", displayIDs: ["external"], displays: [], entries: [entry])
        let layout = WindowLayout(name: "Setups", entries: [entry], arrangements: [arrangement])
        let json = WindowManagementFileFormat.json(layout, shortcut: nil, alias: nil)
        let decoded = WindowManagementFileFormat.layouts(from: .array([json]))
        let variant = decoded?.records.first?.arrangements.first
        #expect(variant?.entries.first?.id == entry.id, "settings file retains arrangements and entry identities")
        #expect(variant?.displayIDs == ["external"], "settings file retains exact display matching")
        #expect(variant?.entries.first?.terminalWindowID == nil, "settings file strips arrangement runtime handles")
        #expect(variant?.entries.first?.space == 2
              && variant?.entries.first?.fallbackSpace == 1, "settings file keeps Space and fallback")
        #expect(decoded?.records.first?
            .keepingRuntime(of: layout).arrangements.first?.entries.first?.terminalWindowID == 42,
                "runtime identities reattached only to their arrangement")
    }

    @Test @MainActor func customTestArrangementFiles() { Self.testArrangementFiles() }

    static func testLayoutDestinations() {
        let screen = WindowLayoutDisplay(uuid: "external", name: "Monitor")
        var entry = WindowLayoutEntry(bundleID: "com.apple.Terminal", display: screen,
                                      space: 2, fallbackDisplay: .init(uuid: "builtin", name: "MacBook"),
                                      fallbackSpace: 3)
        entry.terminalWindowID = 42
        entry.terminalSession = Date(timeIntervalSince1970: 100)
        let saved = WindowLayout(name: "Morning", entries: [entry])
        let json = WindowManagementFileFormat.json(saved, shortcut: nil, alias: nil)
        let read = WindowManagementFileFormat.layouts(from: .array([json]))?.records.first
        #expect(read?.entries.first?.space == 2, "settings file preserves preferred Space")
        #expect(read?.entries.first?.fallbackDisplay?.uuid == "builtin" && read?.entries.first?.fallbackSpace == 3,
            "settings file preserves fallback screen and Space")
        #expect(read?.entries.first?.terminalWindowID == nil, "settings file excludes Terminal session identities")
        #expect(read?.keepingRuntime(of: saved).entries.first?.terminalWindowID == 42,
            "file edits retain the existing local Terminal binding")
    }

    @Test @MainActor func customTestLayoutDestinations() { Self.testLayoutDestinations() }
}
