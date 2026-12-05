import AppKit
@preconcurrency import ApplicationServices

@main
@MainActor
struct SpaceMoveLiveProbe {
    static func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return value
    }

    static func tree(_ element: AXUIElement, depth: Int = 0, press: Bool = false) {
        guard depth < 12 else { return }
        let role = attribute(element, kAXRoleAttribute) as? String ?? ""
        let description = attribute(element, kAXDescriptionAttribute) as? String ?? ""
        let title = attribute(element, kAXTitleAttribute) as? String ?? ""
        print(String(repeating: " ", count: depth), role, description, title)
        if press && description.lowercased().contains("add desktop") {
            print("PRESS", AXUIElementPerformAction(element, kAXPressAction as CFString).rawValue)
        }
        for child in attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
            tree(child, depth: depth + 1, press: press)
        }
    }

    static func main() async throws {
        let mode = CommandLine.arguments.dropFirst().first ?? "monitor"
        if mode == "dock" || mode == "add" {
            let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first!
            tree(AXUIElementCreateApplication(dock.processIdentifier), press: mode == "add")
            return
        }
        if let editor = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.TextEdit").first {
            AXUIElementSetAttributeValue(AXUIElementCreateApplication(editor.processIdentifier),
                                         kAXFrontmostAttribute as CFString, kCFBooleanTrue)
            editor.activate()
        }
        let code: CGKeyCode = mode == "left" ? 123 : 124
        let start = ContinuousClock.now
        var previous = ""
        for i in 0..<400 {
            if i == 50 && mode != "monitor" {
                let source = CGEventSource(stateID: .privateState)
                for down in [true, false] {
                    let event = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down)!
                    event.flags = down ? [.maskControl, .maskCommand, .maskNumericPad, .maskSecondaryFn] : []
                    event.post(tap: .cghidEventTap)
                    try await Task.sleep(for: .milliseconds(40))
                }
                print("HOTKEY", start.duration(to: .now))
            }
            let front = NSWorkspace.shared.frontmostApplication
            let menu = NSWorkspace.shared.menuBarOwningApplication
            let spaces = WindowSpaceAccess.displays().map { "\($0.currentID ?? 0)/\($0.desktops.map(\.id))" }
            let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
            let normal = windows.filter { ($0[kCGWindowLayer as String] as? Int) == 0 }
            let visible = normal.map {
                "\($0[kCGWindowOwnerName as String] ?? ""):\($0[kCGWindowNumber as String] ?? 0)"
            }
            let text = "front=\(front?.localizedName ?? "nil") menu=\(menu?.localizedName ?? "nil")"
                + " spaces=\(spaces) windows=\(visible)"
                + " held=\(CGEventSource.buttonState(.combinedSessionState, button: .left))"
            if text != previous {
                print(start.duration(to: .now), text)
                fflush(nil)
                previous = text
            }
            try await Task.sleep(for: .milliseconds(10))
        }
    }
}
