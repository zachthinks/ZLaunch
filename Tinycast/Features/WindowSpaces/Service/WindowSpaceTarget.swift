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
}

private extension Array {
    var only: Element? { count == 1 ? first : nil }
}
