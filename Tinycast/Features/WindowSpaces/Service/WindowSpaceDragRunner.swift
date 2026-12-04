import AppKit

@MainActor
final class WindowSpaceDragRunner {
    private var releaseMouse: (() -> Void)?
    private var keyUp: CGEvent?

    func stop() {
        keyUp?.post(tap: .cgSessionEventTap)
        keyUp = nil
        releaseMouse?()
        releaseMouse = nil
    }

    func move(_ target: WindowSpaceTarget, to destination: UInt64, isEnabled: () -> Bool) async throws {
        try Task.checkCancellation()
        guard isEnabled(), target.isAlive,
            let pointer = CGEvent(source: nil)?.location,
            let source = CGEventSource(stateID: .privateState),
            let point = target.dragPoint, target.canDrag(at: point),
            WindowSpaceAccess.spaces(of: target.windowID) == [target.sourceID],
            display(target)?.currentID == target.sourceID else { throw Failure.unavailable }
        Self.mouse(.leftMouseDown, at: point, source: source)
        releaseMouse = {
            Self.mouse(.leftMouseUp, at: point, source: source)
            CGWarpMouseCursorPosition(pointer)
        }
        defer { stop() }
        try await Task.sleep(for: .milliseconds(1))
        for _ in 0..<32 {
            try Task.checkCancellation()
            guard isEnabled(), let current = display(target),
                let active = current.currentID, let from = current.spaceIDs.firstIndex(of: active),
                let to = current.spaceIDs.firstIndex(of: destination),
                current.desktops.contains(where: { $0.id == destination }) else { throw Failure.unavailable }
            if active == destination { return }
            guard target.isAlive else { throw Failure.unavailable }
            if current.desktops.contains(where: { $0.id == active }),
                WindowSpaceAccess.spaces(of: target.windowID) != [active] { throw Failure.unavailable }
            try await pressArrow(from < to ? 124 : 123, source: source)
            let deadline = ContinuousClock.now + .seconds(3)
            while display(target)?.currentID == active {
                try Task.checkCancellation()
                guard isEnabled(), ContinuousClock.now < deadline else { throw Failure.timeout }
                try await Task.sleep(for: .milliseconds(10))
            }
        }
        throw Failure.timeout
    }

    private func display(_ target: WindowSpaceTarget) -> WindowSpaceAccess.Display? {
        WindowSpaceAccess.displays().first { $0.uuid == target.displayUUID }
    }

    private static func mouse(_ type: CGEventType, at point: CGPoint, source: CGEventSource) {
        let event = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: point, mouseButton: .left)
        event?.flags = []
        event?.post(tap: .cgSessionEventTap)
    }

    private func pressArrow(_ code: CGKeyCode, source: CGEventSource) async throws {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: true),
            let up = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: false)
        else { throw Failure.unavailable }
        down.flags = [.maskControl, .maskNumericPad, .maskSecondaryFn]
        up.flags = [.maskControl, .maskNumericPad]
        keyUp = up
        down.post(tap: .cgSessionEventTap)
        defer {
            keyUp?.post(tap: .cgSessionEventTap)
            keyUp = nil
        }
        try await Task.sleep(for: .milliseconds(200))
    }

    enum Failure: LocalizedError {
        case unavailable
        case timeout

        var errorDescription: String? {
            switch self {
            case .unavailable:
                String(localized: "This window could not be moved with an animated Space switch.")
            case .timeout:
                String(localized: "macOS did not complete the animated Space move. Check Mission Control keyboard shortcuts.")
            }
        }
    }
}
