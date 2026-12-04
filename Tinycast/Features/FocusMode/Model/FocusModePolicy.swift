import CoreGraphics
import Foundation

enum FocusModePolicy {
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

    static func plan(windows: [Window], activePID: Int32, screens: [Screen]) -> Plan? {
        guard let window = windows.first(where: {
            $0.pid == activePID && $0.layer == 0 && $0.alpha > 0 && !$0.frame.isEmpty
        }), let screen = screens.max(by: {
            area($0.frame.intersection(window.frame)) < area($1.frame.intersection(window.frame))
        }), area(screen.frame.intersection(window.frame)) > 0 else { return nil }
        let covered = screen.frame.insetBy(dx: 1, dy: 1)
        guard !window.frame.contains(covered) else { return nil }
        return Plan(windowID: window.id, frame: screen.visibleFrame)
    }

    private static func area(_ rect: CGRect) -> CGFloat {
        rect.isNull || rect.isEmpty ? 0 : rect.width * rect.height
    }
}
