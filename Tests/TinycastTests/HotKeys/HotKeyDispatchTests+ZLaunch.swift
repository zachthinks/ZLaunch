import AppKit
import Carbon
import Foundation
import Testing

@testable import Tinycast

extension HotKeyDispatchTests {
    static func focusModeReveal() {
        let domain = "tinycast.focus-reveal-test.\(UUID())"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let (manager, center) = Self.manager(on: defaults)
        var allowed = true
        manager.allowsAction = { $0 != .focusModeReveal || allowed }
        var presses = 0
        var releases = 0
        manager.onFocusModeRevealPressed = { presses += 1 }
        manager.onFocusModeRevealReleased = { releases += 1 }
        manager.activate()
        let action = HotKeyAction.focusModeReveal
        #expect(manager.binding(for: action) == nil, "reveal has no default binding")
        let rejectedBindings: [HotKeyBinding] = [.globe, .doubleGlobe, .modifier(.leftControl), .doubleTap(.shift)]
        for rejected in rejectedBindings {
            manager.setBinding(rejected, for: action)
            #expect(manager.binding(for: action) == nil, "reveal rejects modifier-only bindings")
        }
        guard let stored = try? JSONEncoder().encode(HotKeyBinding.globe) else {
            Issue.record("modifier-only fixture encodes")
            return
        }
        defaults.set(String(data: stored, encoding: .utf8), forKey: action.defaultsKey)
        manager.reloadBindings()
        #expect(manager.binding(for: action) == nil, "stored modifier-only reveal is ignored")
        defaults.removeObject(forKey: action.defaultsKey)
        let binding = HotKeyBinding.combo(KeyShortcut(carbonKeyCode: kVK_ANSI_G, carbonModifiers: cmdKey))
        manager.setBinding(binding, for: action)
        let entry = center.entries[action.defaultsKey]!
        entry.onKeyDown(0)
        entry.onKeyDown(0)
        entry.onKeyUp?()
        #expect(presses == 1 && releases == 1, "reveal deduplicates repeat and releases")
        entry.onKeyDown(0)
        manager.recordingAction = .togglePalette
        #expect(releases == 2, "recording releases reveal")
        entry.onKeyDown(0)
        #expect(presses == 2, "paused reveal cannot restart")
        manager.recordingAction = nil
        entry.onKeyDown(0)
        manager.setBinding(nil, for: action)
        #expect(releases == 3 && center.entries[action.defaultsKey] == nil, "unbinding releases reveal")
        manager.setBinding(binding, for: action)
        center.entries[action.defaultsKey]!.onKeyDown(0)
        allowed = false
        manager.applyAllowance()
        #expect(releases == 4 && center.entries[action.defaultsKey] == nil, "disabling releases and unregisters reveal")
        entry.onKeyDown(0)
        #expect(presses == 4, "disabled reveal cannot restart")
        allowed = true
        manager.applyAllowance()
        #expect(center.entries[action.defaultsKey] != nil, "enabling restores saved reveal shortcut")
        center.entries[action.defaultsKey]!.onKeyDown(0)
        defaults.removeObject(forKey: action.defaultsKey)
        manager.reloadBindings()
        #expect(releases == 5 && manager.binding(for: action) == nil, "cross-process unbinding releases reveal")
        #expect(manager.conflictOwner(of: binding, excluding: .togglePalette) == nil, "reveal participates in conflicts")
        manager.setBinding(binding, for: action)
        #expect(manager.conflictOwner(of: binding, excluding: .togglePalette)
            == manager.displayName(of: action), "reveal reports its conflict name")
    }

    @Test @MainActor func customFocusModeReveal() { Self.focusModeReveal() }

    static func revealRegistrationReplacement() {
        let domain = "tinycast.focus-replacement-test.\(UUID())"
        let defaults = UserDefaults(suiteName: domain)!
        defer { defaults.removePersistentDomain(forName: domain) }
        let (manager, center) = Self.manager(on: defaults)
        var presses = 0
        var releases = 0
        manager.onFocusModeRevealPressed = { presses += 1 }
        manager.onFocusModeRevealReleased = { releases += 1 }
        manager.activate()
        let control = KeyShortcut(carbonKeyCode: kVK_ANSI_G, carbonModifiers: controlKey)
        let chord = KeyShortcut.hyperChord(includesShift: false)
        let hyper = KeyShortcut(
            carbonKeyCode: kVK_ANSI_G, carbonModifiers: KeyShortcut.carbonModifiers(from: chord))
        manager.setBinding(.combo(control), for: .focusModeReveal)
        manager.setBinding(.combo(hyper), for: .togglePalette)
        center.entries[HotKeyAction.focusModeReveal.defaultsKey]!.onKeyDown(0)
        manager.setSecureInputEquivalents(includesShift: false)
        #expect(presses == 1 && releases == 1, "replacing held reveal registration releases it")
        #expect(center.entries[HotKeyAction.focusModeReveal.defaultsKey] == nil,
            "secure route replaces the original reveal registration")
        let routed = center.entries["secureInputEquivalent." + HotKeyAction.togglePalette.defaultsKey]!
        routed.onKeyDown(CGEventFlags.maskControl.rawValue | 1)
        routed.onKeyUp?()
        #expect(presses == 2 && releases == 2, "replacement still routes reveal press and release")
        routed.onKeyDown(CGEventFlags.maskControl.rawValue | 1)
        manager.setSecureInputEquivalents(includesShift: nil)
        #expect(presses == 3 && releases == 3, "removing a held replacement releases reveal")
        let restored = center.entries[HotKeyAction.focusModeReveal.defaultsKey]!
        restored.onKeyDown(0)
        manager.releaseFocusModeReveal()
        restored.onKeyUp?()
        #expect(presses == 4 && releases == 4, "lifecycle cancellation clears hold without duplicate release")
        restored.onKeyDown(0)
        restored.onKeyUp?()
        #expect(presses == 5 && releases == 5, "a fresh hold works after lifecycle cancellation")
    }

    @Test @MainActor func customRevealRegistrationReplacement() { Self.revealRegistrationReplacement() }
}
