# Animated Space moves — December 4, 2026

Forward/backward commands now use the held-titlebar/native-switch/release sequence in
`WindowSpaceDragRunner`. The destination picker retains the existing direct mover.
No host installation, production shortcut assignment, or release occurred.

## Verification

QA VM `c111a506`, macOS 26.6.2, Xcode 26.6:

- All 123 harnesses passed (`zlaunch-test-20261204-030743.log`). Later safety changes
  affected the service files, which were compiled and exercised through the real app.
- Final Debug build passed (`zlaunch-build-20261204-031347.log`) without compiler warnings.
- String synchronization passed (`pulled/animated-verified-build.log`); both new messages
  are translated in all eight non-English languages.
- Lint passed (`zlaunch-lint-20261204-031210.log`), with only existing unrelated warnings.
  The subsequent one-line normal-window filter change passed compilation and runtime checks.
- Model purity and `git diff --check` passed.

## Real app checks

- Control–Command–Left/Right moved TextEdit window 51 between native Spaces 1 and 11,
  following the same window in both directions. No picker or manual mouse hold was used.
- TextEdit stayed at X=185, Y=80, width=673, height=439.
- Pointer (1000,500) returned exactly after both moves; combined-session left-button state
  was false after each. Repeated checks also restored pointer (864,500).
- Terminal window 219 completed both directions; it retained its settled frame afterward.
- Next at the last desktop was a no-op.
- Quitting ZLaunch 150 ms after starting a move left the mouse released, restored the
  pointer, and removed the app process. The coordinator releases synthetic input synchronously.
- An earlier rejected-keystroke attempt exercised the timeout cleanup: mouse released,
  pointer restored, source window and Space unchanged.
- Recorded native key events exposed the Control/numeric-pad/function flags needed for
  the generated arrow key on this OS. The final app uses those flags with a bounded key hold.
- Final recording `pulled/animated-space-moves.mov` shows the native sliding transition
  in both directions with Focus Mode enabled. Extracted frame at 0.8 seconds was inspected:
  the held foreground remains clear while the outgoing desktop slides beside it.

Evidence root: `/Users/zlink/DEV/.vm-qa/evidence/c111a506/`.

## Review and limits

Review identified stale click targets and missing per-transition window checks. The final
code recomputes and hit-tests the titlebar point immediately before pressing, verifies the
captured window's identity and Space, and checks survival/membership between transitions.
System cursor/Dock layers are excluded from normal-window occlusion checks; external
windows additionally use AX hit testing to reject controls and unrelated windows.

The implementation requires the normal Control–Left/Right Mission Control shortcuts to
remain available. Custom title bars may be rejected. Physical multiple monitors, macOS 27,
Reduce Motion, and traversal past a fullscreen Space were not tested in this VM.
Temporary permission fixtures and key bindings were limited to the disposable Dev app.
