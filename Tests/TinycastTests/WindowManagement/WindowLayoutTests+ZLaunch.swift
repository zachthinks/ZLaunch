import AppKit
import Carbon
import Foundation
import Testing

@testable import Tinycast

@MainActor
extension WindowLayoutTests {
    static func terminalOwnership() {
        let session = Date(timeIntervalSince1970: 100)
        var first = entry(bundleID: "com.apple.Terminal")
        first.terminalWindowID = 42
        first.terminalSession = session
        let second = entry(bundleID: "com.apple.Terminal")
        let owned = WindowLayoutWindow(handle: 0, bundleID: "com.apple.Terminal",
                                       frame: rightScreen.frame, windowID: 42, terminalSession: session)
        let other = WindowLayoutWindow(handle: 1, bundleID: "com.apple.Terminal",
                                       frame: mainScreen.frame, windowID: 43, terminalSession: session)
        let saved = layout(entries: [first, second])
        let plan = WindowLayoutPlan.make(layout: saved, screens: [target(mainScreen, 1)],
                                         windows: [other, owned], preferredGap: 0)
        #expect(plan.placements[0].source == .existing(handle: 0), "identity beats nearest terminal")
        #expect(plan.opens.count == 1, "missing second terminal creates its own window")
        let missing = WindowLayoutPlan.make(layout: saved, screens: [target(mainScreen, 1)],
                                            windows: [other], preferredGap: 0)
        #expect(missing.opens.count == 2 && missing.skipped.isEmpty,
               "two missing terminals are distinct launches")
        var recycled = owned
        recycled.terminalSession = session.addingTimeInterval(1)
        let relaunched = WindowLayoutPlan.make(layout: saved, screens: [target(mainScreen, 1)],
                                               windows: [recycled], preferredGap: 0)
        #expect(relaunched.opens.count == 2, "relaunch invalidates Terminal window numbers")
        #expect(first.copy.terminalWindowID == nil, "duplicating a layout does not steal its terminals")
        let decoded = try? JSONDecoder().decode(WindowLayout.self, from: JSONEncoder().encode(saved))
        #expect(decoded == saved, "layout Terminal bindings survive persistence")
    }

    @Test @MainActor func customTerminalOwnership() { Self.terminalOwnership() }

    static func spaceDestinations() {
        var laptop = target(mainScreen, 1)
        laptop.desktopIDs = [11, 12, 13]
        laptop.isBuiltin = true
        var external = target(rightScreen, 2)
        external.desktopIDs = [21, 22]
        var window = entry(display: 2, width: 0.5, height: 0.5)
        window.space = 2
        window.fallbackSpace = 3
        let saved = layout(entries: [window])
        let preferred = WindowLayoutPlan.make(layout: saved, screens: [laptop, external], windows: [], preferredGap: 0)
        #expect(preferred.placements.first?.screenID == rightScreen.id, "preferred monitor wins when connected")
        #expect(preferred.placements.first?.spaceID == 22, "preferred Space is resolved on its monitor")
        #expect(preferred.placements.first?.usedFallback == false, "connected target does not use fallback")
        let fallback = WindowLayoutPlan.make(layout: saved, screens: [laptop], windows: [], preferredGap: 0)
        #expect(fallback.placements.first?.spaceID == 13, "missing monitor selects fallback Space")
        #expect(fallback.placements.first?.usedFallback == true, "fallback is reported")
        #expect(fallback.placements.first?.frame.width == mainScreen.visibleFrame.width / 2,
               "fallback geometry scales to the available screen")
        let reconnected = WindowLayoutPlan.make(layout: saved, screens: [external, laptop], windows: [], preferredGap: 0)
        #expect(reconnected.placements.first?.spaceID == 22, "reconnecting restores the original target")
        window.fallbackDisplay = display(2)
        let absentFallback = WindowLayoutPlan.make(layout: layout(entries: [window]), screens: [laptop],
                                                  windows: [], preferredGap: 0)
        #expect(absentFallback.placements.first?.spaceID == 13, "absent explicit fallback uses the built-in screen")
        window.fallbackSpace = 4
        let missing = WindowLayoutPlan.make(layout: layout(entries: [window]), screens: [laptop], windows: [], preferredGap: 0)
        #expect(missing.placements.isEmpty, "unavailable fallback Space never launches into the wrong Desktop")
        #expect(missing.skippedSummary?.contains("Space 4 unavailable") == true, "missing Space is named")
        window.space = 3
        let connectedMissing = WindowLayoutPlan.make(layout: layout(entries: [window]), screens: [external, laptop],
                                                    windows: [], preferredGap: 0)
        #expect(connectedMissing.placements.isEmpty, "a connected monitor with a missing Space is reported")
        window.space = Int.min
        let invalid = WindowLayoutPlan.make(layout: layout(entries: [window]), screens: [external],
                                             windows: [], preferredGap: 0)
        #expect(invalid.placements.isEmpty, "invalid Space input cannot overflow")
        let decoded = try? JSONDecoder().decode(WindowLayout.self, from: JSONEncoder().encode(saved))
        #expect(decoded == saved, "preferred and fallback destinations persist")
        #expect(saved.entries[0].copy.space == 2 && saved.entries[0].copy.fallbackSpace == 3,
               "duplicate layouts retain destination choices")
    }

    @Test @MainActor func customSpaceDestinations() { Self.spaceDestinations() }

    static func draftSpacePreview() {
        let draft = WindowLayoutDraft(layout: nil, displays: [display(1)])
        draft.name = "Code 3 fixture"
        draft.addEntry(bundleID: "com.example.first", on: display(1))
        let firstID = draft.selectedEntryID
        draft.setSpace(1)
        draft.addEntry(bundleID: "com.example.claude", on: display(1))
        let claudeID = draft.selectedEntryID
        draft.setSpace(2)
        #expect(draft.previewSpace == 2, "changing destination follows Space 2 in preview")
        #expect(draft.previewEntries(onDisplay: display(1).uuid).map(\.id) == [claudeID],
               "Space 2 preview excludes Space 1 windows on the same display")
        draft.selectPreviewSpace(1)
        #expect(draft.selectedEntryID == firstID, "Space 1 preview selects only its own entry")
        #expect(draft.previewEntries(onDisplay: display(1).uuid).count == 1,
               "Space 1 preview excludes Claude on Space 2")
        if let claudeID { draft.select(entryID: claudeID) }
        #expect(draft.previewSpace == 2, "entry picker follows the selected entry's Space")
        let value = draft.layout()
        let decoded = try? JSONDecoder().decode(WindowLayout.self, from: JSONEncoder().encode(value))
        #expect(decoded?.entries.last?.space == 2, "new draft saves Claude's Space 2 without loss")
        let edited = WindowLayoutDraft(layout: decoded, displays: [display(1)])
        if let claudeID { edited.select(entryID: claudeID) }
        #expect(edited.previewSpace == 2, "existing layout uses the same Space-scoped preview")
        let screen = WindowLayoutScreen(display: display(1), screen: mainScreen,
                                        desktopIDs: [101, 303], isBuiltin: true)
        let plan = WindowLayoutPlan.make(layout: edited.layout(), screens: [screen], windows: [], preferredGap: 0)
        #expect(plan.placements.last?.spaceID == 303,
               "saved draft's Space 2 becomes native ID 303, not display index 1")
        edited.setSpace(nil)
        #expect(edited.previewEntries(onDisplay: display(1).uuid).count == 1,
               "Current Space assignments have their own preview")
        #expect(value.entries.last?.space == 2, "editing leaves the source layout unchanged")
    }

    @Test @MainActor func customDraftSpacePreview() { Self.draftSpacePreview() }

    static func draftRemoval() {
        let first = entry(display: 1)
        let second = entry(display: 2)
        var saved = layout(entries: [first, second])
        saved.frontmostEntryID = first.id
        let draft = WindowLayoutDraft(layout: saved, displays: [display(1), display(2)])
        draft.removeSelectedEntry()
        #expect(draft.entries == [second], "Delete removes only the selected entry")
        #expect(draft.selectedEntryID == second.id, "Delete selects the remaining entry")
        #expect(draft.selectedDisplayUUID == second.display.uuid, "Delete follows remaining display")
        #expect(draft.layout().frontmostEntryID == nil, "Delete clears removed frontmost identity")
        #expect(saved.entries.count == 2, "Removing a draft entry leaves the saved layout unchanged")
        draft.removeSelectedEntry()
        #expect(draft.entries.isEmpty && draft.selectedEntryID == nil, "Last deletion clears selection")
        #expect(!draft.canSave, "Empty layout cannot be saved")
        draft.removeSelectedEntry()
        #expect(draft.entries.isEmpty, "Delete without selection is a no-op")
    }

    @Test @MainActor func customDraftRemoval() { Self.draftRemoval() }
}
