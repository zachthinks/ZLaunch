# Tinycast 0.22.0 integration

ZLaunch 0.1.31 merges upstream v0.22.0 (9b36e135d26c1a3c446012e0ca9d372408fa0c94)
into the 0.1.30 fork. Custom launcher themes, LaunchDeck, Secure Items, Store,
window layouts with Terminal and Space placement, Focus Mode and the custom
updater remain available.

Upstream adds launcher widgets (including Flight Tracker), per-app control
permission checks, paste to the app that held the caret at summon time, retried
sequential pastes, fractional custom window sizes and macOS 27.3 permission names.

## Fork decisions

- The updater accepts only `ZLaunch-<version>.zip`. Upstream now matches the exact
  `Tinycast-<version>.zip` asset name, which would have stopped ZLaunch updates.
- Upstream's Raycast-extension removal notice is hidden (`RaycastBackupNotice.isShown`):
  ZLaunch keeps Raycast extensions. The component and its tests are unchanged.
- New user-facing strings use the ZLaunch name, with their translations carried over.
  The hidden notice keeps upstream wording. User-Agent headers are unchanged.
- The palette keeps the shortcut palette's captured paste target across
  `preserveFocusForNextShow`, alongside upstream's summon-time target.
- Upstream's `release.yml` and new `macos-fallback.yml` run only in upstream's repository.
- `Localizable.xcstrings` was merged key by key and now uses Xcode's own JSON layout,
  which makes the file diff large once.

## Validation

QA VM session e14a6101 (Xcode 26.6): the full suite passed 3,024 tests, lint was
clean except for existing force-cast warnings, and the generated project, Debug bundle
identity and custom node checks passed. Probes passed Secure Items, Store, 376
extension-runtime checks and 150 installed-AI checks (fish case skipped, not installed).
Probes were updated for upstream's removed helpers (`isRunning`, `firstDescendant`,
`CommandProbe`). No interactive UI, signing or installed-app check was run.
