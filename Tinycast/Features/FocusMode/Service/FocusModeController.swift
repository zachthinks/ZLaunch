import AppKit

@MainActor
final class FocusModeController {
    private var panel: NSPanel?
    private var timer: Timer?
    private var observations: [NotificationToken] = []
    private var lastPlan: FocusModePolicy.Plan?
    private var strength = 65

    func update(enabled: Bool, strength: Int) {
        self.strength = FocusModePolicy.strength(strength)
        guard enabled, self.strength > 0 else {
            stop()
            return
        }
        guard timer == nil else {
            panel?.alphaValue = CGFloat(self.strength) / 100
            refresh()
            return
        }
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification] {
            let token = workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.hide()
                    self?.refresh()
                }
            }
            observations.append(NotificationToken(token, center: workspace))
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer?.tolerance = 0.05
        refresh()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        observations.removeAll()
        hide()
        panel = nil
    }

    private func refresh() {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency,
            let application = NSWorkspace.shared.frontmostApplication,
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
        guard let plan = FocusModePolicy.plan(windows: windows, activePID: application.processIdentifier,
                                              screens: choices) else {
            hide()
            return
        }
        guard plan != lastPlan || self.panel?.isVisible != true else { return }
        let panel = self.panel ?? makePanel()
        self.panel = panel
        panel.alphaValue = CGFloat(strength) / 100
        panel.setFrame(flip(plan.frame), display: true)
        panel.order(.below, relativeTo: Int(plan.windowID))
        lastPlan = plan
    }

    private func hide() {
        panel?.orderOut(nil)
        lastPlan = nil
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.level = .normal
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle]
        panel.animationBehavior = .none
        let effect = NSVisualEffectView()
        effect.material = .underWindowBackground
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.autoresizingMask = [.width, .height]
        panel.contentView = effect
        return panel
    }
}
