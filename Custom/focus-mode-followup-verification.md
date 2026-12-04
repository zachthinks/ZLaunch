# Focus Mode and direct Space moves — December 4, 2026

The direct-move results below describe the earlier implementation. The forward/backward
commands were subsequently changed to animated moves; see `animated-space-moves-verification.md`.

Base release: 0.1.25 build 74, source `59745b47b242b716429c44b4dc5a6158a9ee2368`.
These follow-up changes are not released or installed on the host.
Existing user edits to AGENTS.md and Custom/README.md were preserved.

## Automated checks

QA VM `cd7fb11c`, macOS 26.6.2, Xcode 26.6:

- All 123 harnesses passed in 96 seconds: `zlaunch-test-20261204-023629.log`.
- Final lint passed: `zlaunch-lint-20261204-024049.log`; unrelated existing warnings remain.
- Debug build and string synchronization passed: `pulled/focus-direct-final-build.log`.
  No Swift compiler warnings; the existing Xcode run-destination diagnostic remains.
- All new strings have translations in the eight non-English languages.
- Model import purity and `git diff --check` passed.

Evidence root: `/Users/zlink/DEV/.vm-qa/evidence/cd7fb11c/`.

## Focus Mode

- The shipped controller probe passed overlay order repair, reveal/release, single-panel reuse,
  session suspension and teardown checks, with and without Accessibility access.
- AX notification probe observed two events within approximately 13 ms.
- Real Mission Control and Control-arrow switches between native Spaces 1 and 11 moved the
  same overlay behind the incoming window. One sampled slide placed it correctly approximately
  23 ms after the incoming app became active. This is a VM observation, not a hardware benchmark
  or a promise to remove macOS's own transition animation.
- Actual app settings exposed the new controls. Dim-only and separate-appearance toggles
  persisted; separate appearance exposed light/dark strength and tint controls.
- Guest-configured Command–Shift–G removed overlay 390 while held and restored that same
  overlay after release. Calculator remained the foreground target.
- Changing system appearance applied warm light/cool dark tint without relaunching.
- Screenshots: `focus-split.png`, `focus-hold-during.png`, `focus-hold-after.png`,
  `focus-dark-cool.png`, `focus-light-warm.png` under `pulled/`.
- Automated interaction with the shared shortcut recorder did not enter capture reliably;
  actual hold behavior was verified with a guest preference fixture. Recorder UI assignment
  remains a manual check.

## Direct Space moves

- Real TextEdit window 192 moved from native Space 1 to 11 and back through the new global
  next/previous commands. The active Space followed its membership in both directions.
- No destination picker appeared. Frame stayed X=185, Y=80, width=673, height=439.
- Next on the last desktop and previous on the first desktop made no changes.
- Rebound the guest shortcuts to Control–Command–Right/Left, avoiding Option entirely.
  Both moves passed again with Raycast Classic enabled; the first run used Original Glass.
- Focus Mode's single overlay followed the same window on both desktops.
- Screenshots: `direct-next-confirmed.png`, `direct-previous-confirmed.png` under `pulled/`.
- Desktop ordering, missing source, singleton, empty list and nonwrapping boundaries have
  pure-model coverage. Fullscreen destination exclusion uses the existing regular-desktop list.

The ad-hoc Dev app needed its disposable Accessibility permission refreshed after rebuilding.
All permission and shortcut fixtures were confined to the guest. No production settings changed.
Physical multi-monitor arrangements, macOS 27 gestures, and a live fullscreen-destination skip
were not tested in this session. No memory or CPU improvement is claimed from measurements.

## Source comparison

- Spectacle's `SpectacleWindowAction.h` lists display/third moves, not Space moves.
- Hammerspoon's `MoveSpaces.spoon` simulates title-bar mouse-down, a Space-switch chord, and
  mouse-up, then restores the pointer.
- `PaperWM.spoon` similarly uses a held-window drag for newer macOS versions and verifies
  destination membership. ZLaunch retains its existing direct mover and verified follow path,
  avoiding simulated mouse grabs or an additional Space-moving implementation.

Sources: https://github.com/eczarny/spectacle/blob/master/Spectacle/Sources/SpectacleWindowAction.h,
https://github.com/Hammerspoon/Spoons/blob/master/Source/MoveSpaces.spoon/init.lua,
https://github.com/Hammerspoon/Spoons/blob/master/Source/PaperWM.spoon/init.lua.
