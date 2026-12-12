import AppKit

@MainActor
final class FocusModeController {
    var onSuspend: (() -> Void)?
    private var panel: NSPanel?
    private var timer: Timer?
    private var observations: [NotificationToken] = []
    private var appearanceObservation: NSKeyValueObservation?
    private var lastPlan: FocusModePolicy.Plan?
    private var options = FocusModePolicy.Options()
    private let tracker = FocusModeTracker()
    private var isRevealed = false
    private var isRunning = false
    private var suspensionReasons: Set<Notification.Name> = []

    func setRevealed(_ revealed: Bool) {
        guard isRunning, suspensionReasons.isEmpty else { return }
        isRevealed = revealed
        refresh()
    }

    func update(options: FocusModePolicy.Options) {
        self.options = options
        guard options.enabled else {
            stop()
            return
        }
        guard timer == nil else {
            refresh()
            return
        }
        isRunning = true
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification,
                     NSWorkspace.didHideApplicationNotification, NSWorkspace.didUnhideApplicationNotification,
                     NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
                     NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,
                     NSWorkspace.sessionDidResignActiveNotification,
                     NSWorkspace.sessionDidBecomeActiveNotification] {
            let token = workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.workspaceChanged(name)
                }
            }
            observations.append(NotificationToken(token, center: workspace))
        }
        appearanceObservation = NSApp.observe(\.effectiveAppearance) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self, self.options.enabled else { return }
                self.refresh()
            }
        }
        tracker.onChange = { [weak self] in self?.refresh() }
        configureTimer(interval: 0.2)
        refresh()
    }

    private func configureTimer(interval: TimeInterval) {
        guard timer?.timeInterval != interval else { return }
        timer?.invalidate()
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = 0.05
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        isRunning = false
        onSuspend?()
        timer?.invalidate()
        timer = nil
        tracker.stop()
        isRevealed = false
        suspensionReasons.removeAll()
        tracker.onChange = nil
        observations.removeAll()
        appearanceObservation = nil
        hide()
        panel = nil
    }

    private func refresh() {
        guard isRunning, suspensionReasons.isEmpty else { return }
        let application = NSWorkspace.shared.frontmostApplication
        tracker.update(pid: application?.processIdentifier)
        configureTimer(interval: tracker.receivesFocusChanges ? 0.4 : 0.2)
        let isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let appearance = options.appearance(isDark: isDark)
        guard appearance.strength > 0, !isRevealed,
            options.dimOnly || !NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency,
            let application,
            let records = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                     kCGNullWindowID) as? [[String: Any]]
        else {
            hide()
            return
        }
        let windows = records.compactMap { record -> FocusModePolicy.Window? in
            guard let id = record[kCGWindowNumber as String] as? UInt32,
                Int(id) != self.panel?.windowNumber,
                let pid = record[kCGWindowOwnerPID as String] as? Int32,
                let layer = record[kCGWindowLayer as String] as? Int,
                let bounds = record[kCGWindowBounds as String] as? NSDictionary,
                let frame = CGRect(dictionaryRepresentation: bounds),
                let alpha = record[kCGWindowAlpha as String] as? CGFloat
            else { return nil }
            return FocusModePolicy.Window(id: id, pid: pid, layer: layer, frame: frame, alpha: alpha)
        }
        let screens = NSScreen.screens
        let anchorHeight = (screens.first { $0.frame.origin == .zero } ?? screens.first)?.frame.height ?? 0
        func flip(_ frame: CGRect) -> CGRect {
            CGRect(x: frame.minX, y: anchorHeight - frame.maxY, width: frame.width, height: frame.height)
        }
        let choices = screens.map {
            FocusModePolicy.Screen(frame: flip($0.frame), visibleFrame: flip($0.visibleFrame))
        }
        let focusedWindow = tracker.focusedWindow(anchorHeight: anchorHeight)
        guard let plan = FocusModePolicy.plan(windows: windows, activePID: application.processIdentifier,
                                              screens: choices, highlightApp: options.highlightApp,
                                              focusedWindowID: focusedWindow?.id,
                                              requiresFocusedWindow: tracker.requiresFocusedWindow,
                                              focusedWindowFrame: focusedWindow?.frame,
                                              focusedWindowIsFullScreen: focusedWindow?.isFullScreen ?? false) else {
            hide()
            return
        }
        let windowIDs = records.filter { ($0[kCGWindowLayer as String] as? Int) == 0 }
            .compactMap { $0[kCGWindowNumber as String] as? UInt32 }
        let overlayID = self.panel.map { UInt32($0.windowNumber) }
        panel?.alphaValue = CGFloat(appearance.strength) / 100
        (panel?.contentView as? FocusModeBackdropView)?.update(dimOnly: options.dimOnly, tint: appearance.tint)
        guard plan != lastPlan || self.panel?.isOnActiveSpace != true
            || !FocusModePolicy.isDirectlyBelowTarget(overlayID: overlayID, targetID: plan.windowID,
                                               windowIDs: windowIDs) else { return }
        let panel = self.panel ?? makePanel()
        self.panel = panel
        panel.alphaValue = CGFloat(appearance.strength) / 100
        (panel.contentView as? FocusModeBackdropView)?.update(dimOnly: options.dimOnly, tint: appearance.tint)
        panel.setFrame(flip(plan.frame), display: true)
        panel.order(.below, relativeTo: Int(plan.windowID))
        lastPlan = plan
    }

    private func hide() {
        panel?.orderOut(nil)
        lastPlan = nil
    }

    private func workspaceChanged(_ name: Notification.Name) {
        guard isRunning else { return }
        if name == NSWorkspace.willSleepNotification || name == NSWorkspace.sessionDidResignActiveNotification {
            suspensionReasons.insert(name)
            isRevealed = false
            onSuspend?()
            hide()
        } else if name == NSWorkspace.didWakeNotification {
            suspensionReasons.remove(NSWorkspace.willSleepNotification)
        } else if name == NSWorkspace.sessionDidBecomeActiveNotification {
            suspensionReasons.remove(NSWorkspace.sessionDidResignActiveNotification)
        }
        refresh()
    }

    private func makePanel() -> NSPanel {
        let panel = FocusModePanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.level = .normal
        panel.collectionBehavior = [.moveToActiveSpace, .transient, .ignoresCycle]
        panel.animationBehavior = .none
        panel.contentView = FocusModeBackdropView(frame: .zero)
        return panel
    }
}

@MainActor
private final class FocusModePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
