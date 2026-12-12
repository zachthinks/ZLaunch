import CoreGraphics
import Foundation

enum FocusModePolicy {
    struct Options: Equatable, Sendable {
        var enabled = false
        var strength = 65
        var highlightApp = false
        var dimOnly = false
        var separateAppearance = false
        var darkStrength = 65
        var tint = "neutral"
        var darkTint = "neutral"

        func appearance(isDark: Bool) -> Appearance {
            let useDark = separateAppearance && isDark
            let selectedTint = useDark ? darkTint : tint
            return Appearance(strength: FocusModePolicy.strength(useDark ? darkStrength : strength),
                              tint: ["warm", "cool"].contains(selectedTint) ? selectedTint : "neutral")
        }
    }

    struct Appearance: Equatable, Sendable {
        let strength: Int
        let tint: String
    }

    struct Window: Sendable {
        let id: UInt32
        let pid: Int32
        let layer: Int
        let frame: CGRect
        let alpha: CGFloat
    }

    struct Screen: Sendable {
        let frame: CGRect
        let visibleFrame: CGRect
    }

    struct Plan: Equatable, Sendable {
        let windowID: UInt32
        let frame: CGRect
    }

    static func strength(_ value: Int) -> Int { min(100, max(0, value)) }

    static func isDirectlyBelowTarget(overlayID: UInt32?, targetID: UInt32, windowIDs: [UInt32]) -> Bool {
        guard let overlayID, let overlay = windowIDs.firstIndex(of: overlayID),
            let target = windowIDs.firstIndex(of: targetID) else { return false }
        return overlay == target + 1
    }

    static func plan(windows: [Window], activePID: Int32, screens: [Screen],
                     highlightApp: Bool = false, focusedWindowID: UInt32? = nil,
                     requiresFocusedWindow: Bool = false, focusedWindowFrame: CGRect? = nil,
                     focusedWindowIsFullScreen: Bool = false) -> Plan? {
        guard !focusedWindowIsFullScreen else { return nil }
        guard !requiresFocusedWindow || focusedWindowID != nil else { return nil }
        guard let window = windows.first(where: {
            $0.pid == activePID && $0.layer == 0 && $0.alpha > 0 && !$0.frame.isEmpty
                && (focusedWindowID == nil || $0.id == focusedWindowID)
        }) else { return nil }
        let frame = focusedWindowFrame ?? window.frame
        guard let screen = screens.max(by: {
            area($0.frame.intersection(frame)) < area($1.frame.intersection(frame))
        }), area(screen.frame.intersection(frame)) > 0 else { return nil }
        let covered = screen.frame.insetBy(dx: 1, dy: 1)
        guard !frame.contains(covered) else { return nil }
        let anchor = highlightApp ? windows.last(where: {
            $0.pid == activePID && $0.layer == 0 && $0.alpha > 0
                && area($0.frame.intersection(screen.frame)) > 0
        }) ?? window : window
        return Plan(windowID: anchor.id, frame: screen.visibleFrame)
    }

    private static func area(_ rect: CGRect) -> CGFloat {
        rect.isNull || rect.isEmpty ? 0 : rect.width * rect.height
    }
}
