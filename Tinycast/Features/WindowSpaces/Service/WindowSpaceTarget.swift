import AppKit
@preconcurrency import ApplicationServices

@MainActor
struct WindowSpaceTarget {
    private enum Surface {
        case external(NSRunningApplication, AXUIElement, AXUIElement)
        case own(NSWindow)
    }

    private let surface: Surface
    let windowID: UInt32
    let displayUUID: String
    let sourceID: UInt64
    let gestureLocation: CGPoint
    let originalFrame: CGRect

    init?(_ target: WindowTarget) {
        let frame: CGRect
        switch target {
        case .own(let window):
            guard !window.styleMask.contains(.fullScreen), window.windowNumber > 0 else { return nil }
            surface = .own(window)
            windowID = UInt32(window.windowNumber)
            frame = AXGeometry(screens: NSScreen.screens).flip(window.frame)
        case .external(let app):
            let application = AXWindowAccess.application(for: app.processIdentifier)
            guard let window = AXWindowAccess.targetWindow(in: application) else { return nil }
            AXUIElementSetMessagingTimeout(window, AXWindowAccess.messagingTimeout)
            guard !AXWindowAccess.isFullScreen(window),
                let id = AXWindowAccess.windowID(of: window),
                let rect = AXWindowAccess.frame(of: window)
            else { return nil }
            surface = .external(app, application, window)
            windowID = id
            frame = rect
        }
        let geometry = AXGeometry(screens: NSScreen.screens)
        let screens = AXScreens.layoutScreens(geometry: geometry)
        guard let host = WindowPlacementEngine.screen(containing: frame, in: screens.map(\.screen)),
            let screen = screens.first(where: { $0.screen.id == host.id }),
            let source = WindowSpaceAccess.spaces(of: windowID).only,
            screen.desktopIDs.contains(source)
        else { return nil }
        displayUUID = screen.display.uuid
        originalFrame = frame
        sourceID = source
        gestureLocation = CGPoint(x: host.visibleFrame.midX, y: host.visibleFrame.midY)
    }

    var isAlive: Bool {
        switch surface {
        case .own(let window):
            window.isVisible && window.windowNumber > 0 && UInt32(window.windowNumber) == windowID
                && !window.styleMask.contains(.fullScreen)
        case .external(let app, _, let window):
            !app.isTerminated && AXWindowAccess.windowID(of: window) == windowID
                && AXWindowAccess.frame(of: window) != nil && !AXWindowAccess.isFullScreen(window)
        }
    }

    func focus() {
        switch surface {
        case .own(let window): window.makeKeyAndOrderFront(nil)
        case .external(let app, let application, let window):
            AXWindowAccess.focus(window, in: application, of: app)
        }
    }

    var dragPoint: CGPoint? {
        let buttonFrame: CGRect?
        switch surface {
        case .own(let window):
            guard window.isMovable, let button = window.standardWindowButton(.zoomButton) else { return nil }
            buttonFrame = AXGeometry(screens: NSScreen.screens).flip(
                window.convertToScreen(button.convert(button.bounds, to: nil)))
        case .external(_, _, let window):
            buttonFrame = AXWindowAccess.element(window, kAXZoomButtonAttribute).flatMap(AXWindowAccess.frame)
        }
        guard let buttonFrame else { return nil }
        let point = CGPoint(x: buttonFrame.maxX + 5, y: buttonFrame.midY)
        return originalFrame.contains(point) ? point : nil
    }

    func canDrag(at point: CGPoint) -> Bool {
        guard let records = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                       kCGNullWindowID) as? [[String: Any]],
            let front = records.first(where: {
                guard ($0[kCGWindowLayer as String] as? Int) == 0,
                    let bounds = $0[kCGWindowBounds as String] as? NSDictionary,
                    let frame = CGRect(dictionaryRepresentation: bounds) else { return false }
                return frame.contains(point) && ($0[kCGWindowAlpha as String] as? Double ?? 0) > 0
            }), front[kCGWindowNumber as String] as? UInt32 == windowID else { return false }
        if case .own = surface { return true }
        var element: AXUIElement?
        guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y),
                                               &element) == .success, let element,
            let role = AXWindowAccess.string(element, kAXRoleAttribute),
            [kAXWindowRole, kAXToolbarRole, kAXGroupRole].contains(role) else { return false }
        let window = role == kAXWindowRole ? element : AXWindowAccess.element(element, kAXWindowAttribute)
        guard let window else { return false }
        return AXWindowAccess.windowID(of: window) == windowID
    }

    func restorePosition() {
        switch surface {
        case .own(let window):
            window.setFrameOrigin(AXGeometry(screens: NSScreen.screens).flip(originalFrame).origin)
        case .external(_, _, let window):
            _ = AXWindowAccess.setPosition(originalFrame.origin, on: window)
        }
    }
}

private extension Array {
    var only: Element? { count == 1 ? first : nil }
}
