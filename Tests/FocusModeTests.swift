import CoreGraphics
import Foundation

@main
@MainActor
struct FocusModeTests {
    static func main() {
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
        precondition(plan?.windowID == 2, "Menus are not the focused surface")
        precondition(plan?.frame == other.visibleFrame, "Only the active monitor's usable area is covered")
        precondition(FocusModePolicy.plan(windows: [background], activePID: 20,
                                          screens: [screen]) == nil, "No fallback to another app")
        let fullscreen = FocusModePolicy.Window(id: 4, pid: 20, layer: 0, frame: screen.frame, alpha: 1)
        precondition(FocusModePolicy.plan(windows: [fullscreen], activePID: 20,
                                          screens: [screen]) == nil, "Fullscreen needs no backdrop")
        let hidden = FocusModePolicy.Window(id: 5, pid: 20, layer: 0, frame: front.frame, alpha: 0)
        precondition(FocusModePolicy.plan(windows: [hidden], activePID: 20,
                                          screens: [screen, other]) == nil, "Transparent windows are ignored")
        precondition(FocusModePolicy.strength(-1) == 0)
        precondition(FocusModePolicy.strength(101) == 100)
        precondition(FocusModePolicy.strength(65) == 65)
        print("PASS: Focus Mode window selection, monitor bounds, fullscreen, missing target, strength bounds")
    }
}
