# Move Window to Space

ZLaunch's **Move Window to Space…** command moves the selected window to an existing
regular macOS desktop on its current monitor and follows it there. Assign its hotkey
under Settings → Window Management → Spaces, or find the command in the launcher.
Choose a desktop with the mouse or arrow keys, then Return; Escape cancels.

The picker excludes the source desktop. It does not create desktops, move windows
between monitors, or move full-screen windows. With only one desktop, it asks the
user to create another in Mission Control. Numbering follows Mission Control order.

## Ownership and upstream integration

The custom implementation lives in `Features/WindowSpaces/`. `AppCore` owns its
coordinator, connects the existing dialog controller and message HUD, and cancels
work when Window Management is disabled or the app terminates. The upstream command
catalog has one additional ID and the window-command coordinator delegates it.
There is no separate hotkey registry, theme branch, or settings persistence format.

The existing Window Layouts mover, `WindowSpaceAccess`, is reused. Its display
snapshot additionally exposes the complete Space order so following can traverse
full-screen Spaces without mistaking them for numbered desktops. `SpaceSwitcher`
adds an awaited, cancellable step with a destination-monitor event location.
The picker is a small feature-owned accessory in the existing dialog surface.

## Safety and limits

- The exact window and its native Space IDs are captured before opening the picker.
  The code never retargets whatever happens to become frontmost later.
- A closed window, removed destination, changed membership, disabled feature, or
  cancellation prevents subsequent work. Reordered desktops retain their native IDs.
- Repeated shortcuts cannot stack operations. Closing the picker makes no changes.
- Moving and following are verified separately. If macOS refuses to follow, the
  message says the window moved instead of reporting complete success.
- The mover relies on existing undocumented macOS functionality; unsupported builds
  report that it is unavailable. No new private Space-moving implementation is added.

## Verification

`WindowCommandTests` checks command discovery through the shared catalog.
`WindowSpaceSelectionTests` checks existing destinations, source exclusion, bounded
keyboard selection, reordered IDs, missing source and removed destinations.

VM/manual checks: move a normal window between two desktops, verify the active Space
and window membership, repeat through the global hotkey and launcher in each theme,
cancel, try one desktop and a full-screen window, close the target while choosing,
and remove a destination before confirming. The window must keep its size and monitor.
