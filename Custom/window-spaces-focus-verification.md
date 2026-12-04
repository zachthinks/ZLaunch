# Space moves and Focus Mode verification — December 3, 2026

Base: ZLaunch 0.1.24 source `f19dd1f69a975c2284ba706fd8dc98f78a6dc2a0`.
The working checkout was fast-forwarded to that already-installed release; existing
AGENTS.md and Custom/README.md edits were preserved. No production install or release.

## Shared checks

QA VM 75ecf790, macOS 26.6.2, Xcode 26.6:

- All 123 harnesses passed (`zlaunch-test-20261203-225137.log`).
- Final Debug build passed (`zlaunch-build-20261203-225349.log`), with no Swift compiler
  warnings. Existing helper App Intents metadata notices remain.
- Final lint passed (`zlaunch-lint-20261203-225336.log`); existing unrelated lint warnings remain.
- `Scripts/sync-strings.sh` completed with all new strings translated into the eight
  non-English locales. Generated catalog and XcodeGen project were pulled from the guest.
- Model import purity and `git diff --check` passed.
- Independent review found one pre-presentation cancellation race; fixed before final build.
  Started Dock gestures finish their bounded phase sequence before cancellation returns.

Evidence root: `/Users/zlink/DEV/.vm-qa/evidence/75ecf790/`.

## Space moves

- Added a second desktop via Mission Control inside the disposable guest.
- Real app command opened the picker for TextEdit window 140, initially on native Space 1.
- Return moved the window to Space 33 (Desktop 2) and switched the active Space to 33.
- The frame remained X=185, Y=80, width=603, height=505.
- Assigned Control–Option–M in the guest Dev profile; it opened the same picker.
- Escape left membership and current Space unchanged.
- Closing the captured TextEdit window while the picker was open produced the changed-window
  message; no replacement window moved and the current Space stayed 1.
  Screenshot: `pulled/closed-target-result.png`.
- With Raycast Classic and Focus Mode enabled, the hotkey moved the same window back
  to Space 1 and the active Space became 1; frame stayed unchanged.
- Original Glass and Raycast Classic therefore both exercised the shared command path.
- Screenshots: `pulled/actual-picker.png`, `pulled/moved.png`, `pulled/hotkey-picker.png`.

The guest used an ad-hoc signed Dev app with disposable Accessibility/PostEvent
permissions. Those permission fixtures and the hotkey do not affect the host app.
Physical multi-monitor arrangements and macOS 27 gesture behavior were not tested here.

## Focus Mode

Separate VM ee67225e verified the exact controller with a standalone AppKit probe:

- 65% and 100% live material blur; foreground window remains clear.
- Menu bar, open File menu, and Dock remain clear.
- Clicking through to another TextEdit window brings it forward and clears it.
- Switching to Calculator updates the clear foreground window.
- Mission Control hides the overlay and shows clear window previews.
- Disabling the controller removes the overlay.

Evidence root: `/Users/zlink/DEV/.vm-qa/evidence/ee67225e/pulled/`.

The combined app was then checked in VM 75ecf790: settings show the toggle and strength
slider, the Space picker works over the blur, and toggling Focus Mode off in the actual
Settings process immediately removes it in the main app. Screenshots:
`pulled/settings-focus.png` and `pulled/focus-disabled-settings.png`.

Strength changes the opacity of Apple's blur material, not a custom blur radius.
Physical multiple monitors, fullscreen and Reduce Transparency remain manual checks.
