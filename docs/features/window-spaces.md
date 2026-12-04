# Move Window to Space

ZLaunch's **Move Window to Space…** command moves the selected window to an existing
regular macOS desktop on its current monitor and follows it there. Assign its hotkey
under Settings → Window Management → Spaces, or find the command in the launcher.
Choose a desktop with the mouse or arrow keys, then Return; Escape cancels.

**Move Window to Previous Space** and **Move Window to Next Space** carry the window through macOS’s animated Space transition
and follow it, without a picker. Each has its own configurable
shortcut in the same Settings section and a launcher command. They select the
neighboring regular desktop in Mission Control order on the window's monitor,
skipping fullscreen Spaces. At either end, or with only one desktop, they do nothing:
there is no wrapping, desktop creation or move to another monitor.

The picker excludes the source desktop. It does not create desktops, move windows
between monitors, or move full-screen windows. With only one desktop, it asks the
user to create another in Mission Control. Numbering follows Mission Control order.

## Ownership and upstream integration

The custom implementation lives in `Features/WindowSpaces/`. `AppCore` owns its
coordinator, connects the existing dialog controller and message HUD, and cancels
work when Window Management is disabled or the app terminates. The upstream command
catalog has three additional IDs and the window-command coordinator delegates them.
There is no separate hotkey registry, theme branch, or settings persistence format.

The picker reuses the existing Window Layouts mover, `WindowSpaceAccess`. Its display
snapshot additionally exposes the complete Space order so following can traverse
full-screen Spaces without mistaking them for numbered desktops. `SpaceSwitcher`
adds an awaited, cancellable step with a destination-monitor event location.
The picker is a small feature-owned accessory in the existing dialog surface.

The direct commands use `WindowSpaceDragRunner`, adapting Hammerspoon MoveSpaces’
hold-titlebar → native Space shortcut → release sequence to Swift. They hit-test the captured window before pressing and restore the pointer afterward.
Like MoveSpaces, they pause 1 ms after mouse-down, hold the generated Space key for
200 ms, and poll the active Space every 10 ms. They release as soon as the destination
is active, without activating apps, rewriting window positions, waiting for physical
modifier release, or performing the layout mover's two 300 ms stability checks.
The native Control–Arrow chord matches the default Mission Control bindings; the
upstream Spoon uses Command–Control–Arrow for its configured bindings. Each transition is bounded and cancellation releases
both the synthetic key and mouse button. The existing layout mover is unchanged.
Control–Left/Right Arrow must be enabled for Mission Control; macOS controls the
animation, including Reduce Motion. Unsupported/custom title bars fail without clicking
unrelated controls. No user-facing attribution or new Hammerspoon dependency is added.

## Safety and limits

- The exact window and its native Space IDs are captured before choosing a destination.
  The code never retargets whatever happens to become frontmost later.
- A closed window, removed destination, changed membership, disabled feature, or
  cancellation prevents subsequent work. Reordered desktops retain their native IDs.
- Repeated shortcuts cannot stack operations. Closing the picker makes no changes.
- Moving and following are verified separately. If macOS refuses to follow, the
  message says the window moved instead of reporting complete success.
- Desktop discovery and verification still use the existing private Space inventory.
  The picker uses the existing direct mover; animated commands generate ordinary input.
- The animated path checks window membership between steps and restores its position
  after arrival. Timeouts release the mouse and report failure instead of retrying forever.

## Verification

`WindowCommandTests` checks command discovery through the shared catalog.
`WindowSpaceSelectionTests` checks existing destinations, source exclusion, bounded
keyboard selection, neighboring desktops, nonwrapping boundaries, reordered IDs,
missing source and removed destinations.

VM/manual checks: move a normal window between two desktops, verify the active Space
and window membership, repeat through the global hotkey and launcher in each theme,
cancel, try one desktop and a full-screen window, close the target while choosing,
and remove a destination before confirming. The window must keep its size and monitor.
For each direct command, verify no picker opens, fullscreen destinations are skipped,
the moved window is followed, and the first/last desktop boundary makes no changes.
