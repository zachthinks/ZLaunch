import AppKit

@main
@MainActor
struct FocusModeControllerProbe {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let window = NSWindow(contentRect: NSRect(x: 150, y: 150, width: 600, height: 400),
                              styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.title = "Focus Mode Space Probe"
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        app.activate()
        let controller = FocusModeController()
        _ = Task { @MainActor in
            var failures = 0
            try await Task.sleep(for: .milliseconds(300))
            controller.update(options: FocusModePolicy.Options(enabled: true))
            if CommandLine.arguments.contains("--require-ax") {
                let tracker = FocusModeTracker()
                var events = 0
                tracker.onChange = { events += 1 }
                tracker.update(pid: ProcessInfo.processInfo.processIdentifier)
                if !tracker.receivesFocusChanges {
                    print("FAIL: Accessibility focus notifications are unavailable")
                    failures += 1
                }
                let second = NSWindow(contentRect: NSRect(x: 350, y: 250, width: 600, height: 400),
                                      styleMask: [.titled, .closable], backing: .buffered, defer: false)
                second.isReleasedWhenClosed = false
                second.title = "Focus Mode Second Window"
                let started = ContinuousClock.now
                second.makeKeyAndOrderFront(nil)
                for _ in 0..<30 where events == 0 { try await Task.sleep(for: .milliseconds(10)) }
                print("AX events: \(events), observed after \(started.duration(to: .now))")
                if events == 0 { failures += 1 }
                tracker.stop()
                second.close()
                window.makeKeyAndOrderFront(nil)
            }
            guard let panel = app.windows.compactMap({ $0 as? NSPanel }).first else {
                let frontPID = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
                print("FAIL: no overlay; front PID \(frontPID), probe PID \(ProcessInfo.processInfo.processIdentifier)")
                exit(1)
            }
            print("Overlay \(panel.windowNumber), target \(window.windowNumber)")
            if panel.canBecomeKey || panel.canBecomeMain {
                print("FAIL: Focus Mode overlay can claim application focus")
                failures += 1
            }
            let focusedWindow = app.keyWindow
            NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.activeSpaceDidChangeNotification,
                                                       object: nil)
            if app.keyWindow !== focusedWindow || !panel.isVisible {
                print("FAIL: unrelated Space notification disturbed focus or hid the overlay")
                failures += 1
            }
            if panel.collectionBehavior.contains(.canJoinAllSpaces) {
                print("FAIL: overlay spans incoming and outgoing Spaces")
                failures += 1
            }
            panel.order(.above, relativeTo: window.windowNumber)
            try await Task.sleep(for: .milliseconds(550))
            let records = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
            let ids = records.compactMap { $0[kCGWindowNumber as String] as? Int }
            if let overlay = ids.firstIndex(of: panel.windowNumber),
               let target = ids.firstIndex(of: window.windowNumber), overlay < target {
                print("FAIL: focused window remains behind blur after window order changes")
                failures += 1
            }
            controller.setRevealed(true)
            if panel.isVisible {
                print("FAIL: reveal did not immediately hide the overlay")
                failures += 1
            }
            controller.setRevealed(false)
            if !panel.isVisible {
                print("FAIL: release did not restore the overlay")
                failures += 1
            }
            controller.update(options: FocusModePolicy.Options(enabled: true, strength: 45,
                                                               dimOnly: true, tint: "warm"))
            if panel.alphaValue != 0.45 || app.windows.compactMap({ $0 as? NSPanel }).count != 1 {
                print("FAIL: appearance update allocated another overlay or lost strength")
                failures += 1
            }
            controller.update(options: FocusModePolicy.Options(enabled: true))
            if CommandLine.arguments.contains("--fullscreen") {
                window.toggleFullScreen(nil)
                let entryDeadline = ContinuousClock.now + .seconds(5)
                while (!window.styleMask.contains(.fullScreen) || panel.isVisible)
                    && ContinuousClock.now < entryDeadline {
                    try await Task.sleep(for: .milliseconds(50))
                }
                try await Task.sleep(for: .seconds(1))
                if !window.styleMask.contains(.fullScreen) || panel.isVisible {
                    print("FAIL: native fullscreen left the overlay visible")
                    failures += 1
                }
                window.toggleFullScreen(nil)
                let exitDeadline = ContinuousClock.now + .seconds(5)
                while (window.styleMask.contains(.fullScreen) || !panel.isVisible)
                    && ContinuousClock.now < exitDeadline {
                    try await Task.sleep(for: .milliseconds(50))
                }
                if window.styleMask.contains(.fullScreen) || !panel.isVisible {
                    print("FAIL: leaving fullscreen did not restore the overlay")
                    failures += 1
                }
                print("Fullscreen entry/exit checked")
            }
            if CommandLine.arguments.contains("--hold") {
                print("Holding for Space transition inspection")
                fflush(nil)
                var previous = ""
                for _ in 0..<15000 {
                    let records = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
                        as? [[String: Any]] ?? []
                    let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? -1
                    let ids = records.filter {
                        ($0[kCGWindowLayer as String] as? Int) == 0
                    }.compactMap { $0[kCGWindowNumber as String] as? Int }
                    let snapshot = "front=\(pid) normalWindows=\(ids) overlay=\(panel.windowNumber)"
                    if snapshot != previous {
                        print("\(ProcessInfo.processInfo.systemUptime): \(snapshot)")
                        fflush(nil)
                        previous = snapshot
                    }
                    try await Task.sleep(for: .milliseconds(20))
                }
            }
            NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.sessionDidResignActiveNotification,
                                                        object: NSWorkspace.shared)
            if panel.isVisible {
                print("FAIL: session resignation left overlay visible")
                failures += 1
            }
            NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.sessionDidBecomeActiveNotification,
                                                        object: NSWorkspace.shared)
            if !panel.isVisible {
                print("FAIL: session activation did not restore overlay")
                failures += 1
            }
            controller.setRevealed(true)
            controller.stop()
            controller.setRevealed(false)
            if panel.isVisible {
                print("FAIL: overlay remains visible after stop")
                failures += 1
            }
            print(failures == 0 ? "PASS: Space behavior, order repair and teardown" : "FAIL: \(failures) checks")
            exit(failures == 0 ? 0 : 1)
        }
        app.run()
    }
}
