# Focus Mode (ZLaunch)

Focus Mode is a custom feature under **Settings → Window Management → Focus Mode**.
It blurs the workspace behind the front window on that window's monitor. The menu
bar, open menus, the Dock and the front window remain above the effect. Other monitors
are untouched. Clicks pass through the effect, so clicking a background window still
activates it normally.

**Blur strength** blends the system's live background-blur material from 0% (clear)
to 100%. It controls the effect's opacity, not a custom Gaussian blur radius. macOS
chooses the material's blur and tint. Reduce Transparency suppresses the effect.
Fullscreen windows and apps with no visible ordinary window show no overlay. The
transient panel hides automatically in Mission Control.

## Invariants

- Disabled by default, with no timer or window allocated while disabled.
- Only the monitor containing most of the front window gets an overlay.
- The overlay is a nonactivating, click-through, normal-level panel ordered directly
  behind the target window. It never changes focus or moves another app's windows.
- Its frame is the monitor's `visibleFrame`, excluding the menu bar and Dock. System
  menus also remain above its normal window level.
- No screenshots, window titles, Screen Recording grant, Accessibility grant or private
  API are used. `CGWindowListCopyWindowInfo` supplies window order, PID and bounds.
- App and Space notifications refresh immediately; a 200 ms timer follows window
  changes within one app. The timer, observations and panel stop together.
- AppCore owns the controller. Only the main process runs it; the Settings process
  writes preferences through the existing settings synchronization.

## Upstream boundary

All policy, rendering and monitoring lives in `Features/FocusMode/`. The upstream
integration consists of AppCore lifecycle calls, one Settings section, two preferences,
and their exhaustive settings-file/backup/search bindings. No existing window mover,
Space switcher, palette theme or shared rendering primitive is changed by Focus Mode.

## Verification

`FocusModeTests` checks active-app selection, ignoring menu windows, monitor selection,
menu-bar/Dock frame exclusion, unavailable targets, fullscreen suppression, transparent
windows and strength bounds. AppKit compositor behavior requires guest UI verification:
activate windows from different apps, click a background window through the overlay,
change strength, open a menu, switch Space, enter fullscreen and disable the feature.
Check light/dark appearance and Reduce Transparency. Physical multi-display behavior
must be checked separately; the pure policy covers monitor selection.
