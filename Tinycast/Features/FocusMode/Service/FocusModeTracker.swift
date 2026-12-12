import AppKit
@preconcurrency import ApplicationServices

@MainActor
final class FocusModeTracker {
    var onChange: (() -> Void)?
    private(set) var receivesFocusChanges = false
    private var observer: AXObserver?
    private var observedPID: pid_t?
    private var trusted = false
    private var running = false

    var requiresFocusedWindow: Bool { trusted }

    func focusedWindow(anchorHeight: CGFloat) -> (id: UInt32, frame: CGRect, isFullScreen: Bool)? {
        guard trusted, let observedPID else { return nil }
        if observedPID == ProcessInfo.processInfo.processIdentifier {
            guard let window = NSApp.keyWindow, window.canBecomeMain else { return nil }
            let frame = window.frame
            return (UInt32(window.windowNumber),
                    CGRect(x: frame.minX, y: anchorHeight - frame.maxY,
                           width: frame.width, height: frame.height),
                    window.styleMask.contains(.fullScreen))
        }
        let application = AXWindowAccess.application(for: observedPID, timeout: 0.05)
        guard let window = AXWindowAccess.element(application, kAXFocusedWindowAttribute) else { return nil }
        AXUIElementSetMessagingTimeout(window, 0.05)
        guard let id = AXWindowAccess.windowID(of: window),
            let frame = AXWindowAccess.frame(of: window), !frame.isEmpty else { return nil }
        return (id, frame, AXWindowAccess.isFullScreen(window))
    }

    func update(pid: pid_t?) {
        running = true
        let trusted = AXIsProcessTrusted()
        if pid != observedPID || trusted != self.trusted {
            detachObserver()
            observedPID = pid
            self.trusted = trusted
            if trusted, let pid { attachObserver(pid: pid) }
        }
    }

    func stop() {
        running = false
        detachObserver()
        observedPID = nil
        trusted = false
    }

    private func attachObserver(pid: pid_t) {
        var observer: AXObserver?
        let result = AXObserverCreate(pid, { observer, element, notification, context in
            FocusModeTracker.received(observer: observer, element: element,
                                      notification: notification, context: context)
        }, &observer)
        guard result == .success, let observer else { return }
        let application = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(application, 0.05)
        let names = [kAXFocusedWindowChangedNotification, kAXMainWindowChangedNotification,
                     kAXWindowCreatedNotification, kAXWindowMiniaturizedNotification,
                     kAXWindowDeminiaturizedNotification, kAXUIElementDestroyedNotification]
        for (index, name) in names.enumerated() {
            let result = AXObserverAddNotification(observer, application, name as CFString,
                                                  Unmanaged.passUnretained(self).toOpaque())
            if index < 2, result == .success { receivesFocusChanges = true }
        }
        self.observer = observer
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
    }

    private func detachObserver() {
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        receivesFocusChanges = false
    }

    private nonisolated static func received(
        observer: AXObserver, element: AXUIElement, notification: CFString, context: UnsafeMutableRawPointer?
    ) {
        guard let context else { return }
        let tracker = Unmanaged<FocusModeTracker>.fromOpaque(context).takeUnretainedValue()
        Task { @MainActor [weak tracker] in
            guard let tracker, tracker.running else { return }
            tracker.onChange?()
        }
    }

}
