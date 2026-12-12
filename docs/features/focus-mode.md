# Focus Mode (ZLaunch)

Focus Mode is a custom feature under **Settings → Window Management → Focus Mode**.
It blurs the workspace behind the front window on that window's monitor. The menu
bar, open menus, the Dock and the front window remain above the effect. Other monitors
are untouched. Clicks pass through the effect, so clicking a background window still
activates it normally.

**Effect strength** blends the system's live background-blur material from 0% (clear)
to 100%. It controls the effect's opacity, not a custom Gaussian blur radius. macOS
chooses the material's blur and tint. Neutral preserves the original appearance;
Warm and Cool add a subtle tint. **Dim without blur** replaces the material with a
plain translucent color. Reduce Transparency suppresses blur but permits dimming.
Fullscreen windows and apps with no visible ordinary window show no overlay. The
transient panel hides automatically in Mission Control.

**Keep clear** chooses the active window or all of its app's visible windows on that
monitor. App mode places the same single overlay beneath the app's backmost window;
intervening windows from other apps may therefore also remain clear. It never raises
or reorders another app's windows to simulate isolated app-only highlighting.

**Reveal workspace** is an optional, unassigned shortcut. Hold the recorded combination
to hide the overlay; release to restore it. Modifier-only shortcuts are not accepted.
Disabling Focus Mode, changing the binding or recording shortcuts releases any held
reveal state. This Carbon shortcut does not require Accessibility permission.

**Separate light and dark settings** enables independent strength and tint values,
following the app's effective appearance. Existing shared strength remains the light
value. New behavior is opt-in and the original defaults remain unchanged.

## Invariants

- Disabled by default, with no timer or window allocated while disabled.
- Only the monitor containing most of the front window gets an overlay.
- The overlay is a nonactivating, click-through, normal-level panel ordered directly
  behind the target window. It never changes focus or moves another app's windows.
- Its frame is the monitor's `visibleFrame`, excluding the menu bar and Dock. System
  menus also remain above its normal window level.
- No screenshots, window titles or Screen Recording grant are used.
  `CGWindowListCopyWindowInfo` supplies window order, PID and bounds. An existing
  Accessibility grant enables AX focus-window notifications; no automatic prompt is
  shown and polling remains available without permission or for unsupported apps.
  With permission, the focused AX window is matched to CG window order through the
  existing window-management ID helper. Native fullscreen state suppresses the overlay even
  when the reported frame is inset; local windows use their AppKit fullscreen state.
  Monitor selection and the geometric fullscreen fallback use
  its Accessibility frame, so compositor coordinates sliding through a neighboring display
  during a Space animation cannot move the overlay there. A temporarily absent focused window hides
  the effect instead of selecting a different window on another monitor.
- The panel belongs to one Space and moves when ordered behind the new target; it
  does not cover the incoming desktop throughout a Space animation. An unchanged
  target still checks actual window order and repairs an overlay above it.
- Workspace notifications refresh in place; an unchanged target on an unaffected
  monitor is not hidden and re-shown. Only suspension, reveal or an unavailable target
  hides the panel. The panel cannot become key or main.
- App, Space and AX focus notifications refresh promptly. A common-run-loop timer
  repairs window-order drift and follows moves/resizes: 400 ms when focus notifications
  are supported, otherwise 200 ms. AX requests use a bounded messaging timeout. Trust
  changes are picked up by polling; observers detach on app change or disable.
- There is exactly one overlay, with no crossfade pair. The timer, observations,
  appearance observation and panel stop together.
- AppCore owns the controller. Only the main process runs it; the Settings process
  writes preferences through the existing settings synchronization.

## Upstream boundary

All policy, rendering and monitoring lives in `Features/FocusMode/`. The upstream
integration consists of AppCore lifecycle calls, one Settings section, preferences,
their exhaustive settings-file/backup/search bindings, and one standard hold shortcut.
The hotkey manager retains feature-owned allowance and release handling. No existing window mover,
Space switcher, palette theme or shared rendering primitive is changed by Focus Mode.

## Verification

`FocusModeTests` checks active-app selection, ignoring menu windows, monitor selection,
menu-bar/Dock frame exclusion, unavailable targets, fullscreen suppression, transparent
windows, app anchors, window-order drift and appearance bounds. `HotKeyDispatchTests`
checks the hold shortcut's repeat, release, recorder, rebind and disable paths.
`FocusModeControllerProbe` is an explicitly launched AppKit probe, excluded from the
parallel suite; it checks real overlay ordering, reveal, single-panel reuse and stop.
Its `--require-ax` option verifies live focus events; `--hold` logs Space transitions.
`--fullscreen` checks that entering native fullscreen hides the overlay and leaving restores it.
AppKit compositor behavior requires guest UI verification:
activate windows from different apps, click a background window through the overlay,
change strength, open a menu, switch Space, enter fullscreen and disable the feature.
Check light/dark appearance and Reduce Transparency. Physical multi-display behavior
must be checked separately; the pure policy covers monitor selection.

OpenHaze's single-Space placement and order-drift repair informed the Space fix;
its event-driven focus tracking informed the optional AX observer. ZLaunch retains
one panel, its own isolated implementation and unchanged native blur material.
