import Testing
@testable import Tinycast
import CoreGraphics
import Foundation

@MainActor
struct FocusModeTests {
    @Test(arguments: [false, true])
    func nativeFullscreenSuppressesOverlayWithInsetFrame(highlightApp: Bool) {
        let screen = FocusModePolicy.Screen(
            frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
            visibleFrame: CGRect(x: 0, y: 25, width: 1440, height: 825))
        let window = FocusModePolicy.Window(id: 1, pid: 10, layer: 0,
            frame: screen.visibleFrame, alpha: 1)
        let fullscreen = FocusModePolicy.plan(windows: [window], activePID: 10,
            screens: [screen], highlightApp: highlightApp, focusedWindowID: 1,
            requiresFocusedWindow: true, focusedWindowFrame: window.frame,
            focusedWindowIsFullScreen: true)
        #expect(fullscreen == nil)
        let restored = FocusModePolicy.plan(windows: [window], activePID: 10,
            screens: [screen], highlightApp: highlightApp, focusedWindowID: 1,
            requiresFocusedWindow: true, focusedWindowFrame: window.frame,
            focusedWindowIsFullScreen: false)
        #expect(restored?.windowID == 1)
    }

    @Test func customBehavior() {
        let screen = FocusModePolicy.Screen(
            frame: CGRect(x: 0, y: 0, width: 1440, height: 900),
            visibleFrame: CGRect(x: 0, y: 25, width: 1440, height: 825))
        let other = FocusModePolicy.Screen(
            frame: CGRect(x: 1440, y: 0, width: 1920, height: 1080),
            visibleFrame: CGRect(x: 1440, y: 25, width: 1920, height: 1000))
        let background = FocusModePolicy.Window(id: 1, pid: 10, layer: 0,
            frame: CGRect(x: 100, y: 100, width: 800, height: 600), alpha: 1)
        let front = FocusModePolicy.Window(id: 2, pid: 20, layer: 0,
            frame: CGRect(x: 1550, y: 100, width: 800, height: 600), alpha: 1)
        let menu = FocusModePolicy.Window(id: 3, pid: 20, layer: 101,
            frame: CGRect(x: 1450, y: 0, width: 300, height: 400), alpha: 1)
        let plan = FocusModePolicy.plan(windows: [menu, front, background],
                                        activePID: 20, screens: [screen, other])
        #expect(plan?.windowID == 2, "Menus are not the focused surface")
        #expect(plan?.frame == other.visibleFrame, "Only the active monitor's usable area is covered")
        #expect(FocusModePolicy.plan(windows: [background], activePID: 20,
                                          screens: [screen]) == nil, "No fallback to another app")
        let fullscreen = FocusModePolicy.Window(id: 4, pid: 20, layer: 0, frame: screen.frame, alpha: 1)
        #expect(FocusModePolicy.plan(windows: [fullscreen], activePID: 20,
                                          screens: [screen]) == nil, "Fullscreen needs no backdrop")
        let hidden = FocusModePolicy.Window(id: 5, pid: 20, layer: 0, frame: front.frame, alpha: 0)
        #expect(FocusModePolicy.plan(windows: [hidden], activePID: 20,
                                          screens: [screen, other]) == nil, "Transparent windows are ignored")
        #expect(FocusModePolicy.strength(-1) == 0)
        #expect(FocusModePolicy.strength(101) == 100)
        #expect(FocusModePolicy.strength(65) == 65)
        #expect(FocusModePolicy.isDirectlyBelowTarget(overlayID: 9, targetID: 2, windowIDs: [3, 2, 9, 1]))
        #expect(!FocusModePolicy.isDirectlyBelowTarget(overlayID: 9, targetID: 2, windowIDs: [9, 2, 1]),
                     "An unchanged target can drift behind the overlay during a Space transition")
        #expect(!FocusModePolicy.isDirectlyBelowTarget(overlayID: 9, targetID: 2, windowIDs: [2, 1]),
                     "An overlay on another Space must be ordered onto the active Space")
        #expect(!FocusModePolicy.isDirectlyBelowTarget(overlayID: nil, targetID: 2, windowIDs: [2, 1]))
        #expect(!FocusModePolicy.isDirectlyBelowTarget(overlayID: 9, targetID: 2, windowIDs: [2, 1, 9]),
                     "A background window slipping above the overlay must become blurred again")
        let appBack = FocusModePolicy.Window(id: 8, pid: 20, layer: 0,
            frame: CGRect(x: 1600, y: 150, width: 700, height: 500), alpha: 1)
        let appPlan = FocusModePolicy.plan(windows: [menu, front, background, appBack],
            activePID: 20, screens: [screen, other], highlightApp: true)
        #expect(appPlan?.windowID == 8, "App mode orders below the app's backmost window on its monitor")
        #expect(appPlan?.frame == other.visibleFrame)
        let sameAppOtherMonitor = FocusModePolicy.Window(id: 9, pid: 20, layer: 0,
            frame: background.frame, alpha: 1)
        #expect(FocusModePolicy.plan(windows: [sameAppOtherMonitor], activePID: 20,
            screens: [screen, other], focusedWindowID: 2, requiresFocusedWindow: true) == nil,
            "A window disappearing during a Space switch must not redirect blur to another monitor")
        #expect(FocusModePolicy.plan(windows: [sameAppOtherMonitor, front], activePID: 20,
            screens: [screen, other], focusedWindowID: 2)?.windowID == 2,
            "AX focus wins over cross-display CG window ordering")
        #expect(FocusModePolicy.plan(windows: [sameAppOtherMonitor], activePID: 20,
            screens: [screen, other], requiresFocusedWindow: true) == nil,
            "An unresolved focused window must not blur a different window")
        for offset in [-2000.0, 2000.0] {
            let animated = FocusModePolicy.Window(id: front.id, pid: front.pid, layer: 0,
                frame: front.frame.offsetBy(dx: offset, dy: 0), alpha: 1)
            let stable = FocusModePolicy.plan(windows: [animated], activePID: front.pid,
                screens: [screen, other], focusedWindowID: front.id, focusedWindowFrame: front.frame)
            #expect(stable?.frame == other.visibleFrame,
                         "Space animation coordinates must not move the overlay to a neighboring display")
        }
        let moved = FocusModePolicy.plan(windows: [front], activePID: front.pid,
            screens: [screen, other], focusedWindowID: front.id, focusedWindowFrame: background.frame)
        #expect(moved?.frame == screen.visibleFrame, "A real AX window move must still change monitors")
        let slidingFullscreen = FocusModePolicy.Window(id: 4, pid: 20, layer: 0,
            frame: screen.frame.offsetBy(dx: 1500, dy: 0), alpha: 1)
        #expect(FocusModePolicy.plan(windows: [slidingFullscreen], activePID: 20,
            screens: [screen, other], focusedWindowID: 4, focusedWindowFrame: screen.frame) == nil,
            "Fullscreen suppression must use stable geometry during a Space animation")
        var options = FocusModePolicy.Options()
        options.strength = 42
        options.darkStrength = 83
        options.tint = "warm"
        options.darkTint = "cool"
        #expect(options.appearance(isDark: true).strength == 42, "Shared settings preserve existing strength")
        options.separateAppearance = true
        #expect(options.appearance(isDark: true).strength == 83)
        #expect(options.appearance(isDark: true).tint == "cool")
        #expect(options.appearance(isDark: false).tint == "warm")
        options.strength = -10
        options.tint = "invalid"
        #expect(options.appearance(isDark: false).strength == 0)
        #expect(options.appearance(isDark: false).tint == "neutral")

    }
}
