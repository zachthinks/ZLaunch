# Focus Mode physical-monitor regression verification

On 2026-12-04, installed ZLaunch 0.1.27 (77) reproduced an approximately 403 ms
wrong-monitor overlay during a normal Control-Arrow Space switch. The focused
window ID remained correct, but its CG bounds slid into the adjacent monitor
while the compositor animated the outgoing Space. The policy resized the panel
to that monitor before the focused window disappeared.

The correction uses one bounded AX read of the focused window's ID and physical
frame. Monitor selection and fullscreen suppression use that stable frame;
CG window order still determines visibility and app-mode stacking. A missing
AX frame hides the effect, just as a missing focused window does. No timers,
permissions, settings, overlays, activation calls or window-move logic were added.
Without an Accessibility grant, the existing CG-only fallback remains unchanged.

## Before release

- The new animation regression failed against the previous policy, then passed.
- Tests cover translation in either direction, real monitor movement, and fullscreen
  geometry during animation. All 123 harnesses passed in the QA VM.
- Debug build and lint passed with no new warnings; model import boundary and diff
  whitespace checks passed.
- The corrected controller, tracker and policy were compiled directly from the app
  sources in the QA VM and run on the physical Mac before publication. The installed
  app was temporarily stopped to avoid overlapping overlays; its preferences were
  not changed. A blank TextEdit document was the fixture.
- Three 20-second native-driver traces tested the main BenQ PD2700U alongside the
  left landscape and right portrait BenQ GW2480 displays: two window-highlight runs
  and one app-highlight run matching the saved user setting. Each ordinary Space
  switch went 1 -> 3 -> 1; side Spaces remained 530 and 527. Every observed overlay
  retained the main monitor's 3360x1859 size, never either side monitor's size.
- Menu owners were TextEdit and Finder, never the probe. The existing window-move
  shortcuts are not counted in the standalone run because ZLaunch was stopped.
  Full-app window moves and ordinary switches are checked again after installation.

Local raw evidence is in ignored build/physical-monitor-check/: native-trace.jsonl
is the failing baseline; fixed-controller-trace.jsonl, fixed-controller-repeat.jsonl
and fixed-controller-app-mode.jsonl are the corrected physical runs. These are
sampled window-server metadata, not a video or a guarantee below sample resolution.
