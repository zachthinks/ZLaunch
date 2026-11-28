# Tinycast v0.17.0 integration candidate — November 27, 2026

Status: local candidate validation complete, subject to the scope and limitations below.
Hosted checks, protected signing and release publication are separate delivery stages.

## Scope and provenance

This candidate integrates Tinycast v0.17.0 (`c2690533874e22df6bef89e8288b2e4e246bc258`)
into ZLaunch `custom/main` at `b3fe24f110ebd9ad1011d849874a1668579d98df`, in the isolated
`custom/integration-v0.17.0` worktree at `/private/tmp/zlaunch-integration-20261127`.
The triggering hosted sync run is
<https://github.com/zachthinks/ZLaunch/actions/runs/46074202025>.

The approved scope preserves ZLaunch customizations, existing user data, Secure Items,
LaunchDeck, launcher themes, window layouts, extension discovery, identities, signing and updater
behavior while integrating upstream changes, including the separate Settings process and icon styles.
The user approved promotion after checks pass. Protected signing/release gates remain in force.
The installed application is outside this candidate's validation scope.

## Cloud decision

The user's later instruction supersedes the initial request to remove all iCloud code: retain the
upstream implementation while leaving the fork's cloud capability disabled. The current project uses
`Tinycast/Tinycast.entitlements`, which grants no CloudKit capability. The optional cloud entitlement
file is not selected for this distribution. Any future cloud enablement requires separately configured
ZLaunch containers, entitlements and provisioning; upstream credentials and provisioning are not used.

The synchronization preference defaults to off and is excluded from backup import and the settings-file
schema. A pure identity policy permits container construction only for the exact release or Dev bundle
identifier, a CloudKit service entitlement and the corresponding `iCloud.<bundle identifier>` container
entitlement. It rejects upstream identities, missing entitlements and cross-channel containers before
constructing a CloudKit container. This guards the retained code without activating synchronization.

Secure Items have no cloud source. Their Keychain records remain non-synchronizable and device-only;
secure clipboard copies remain current-host-only with concealed/transient markers. Secure Items timing
preferences and custom palette/filter preferences are excluded from cloud settings synchronization.

## Integration corrections

- Restore palette style and file-search filter gathering and application in the relocated backup store
  extension, preserving their existing persisted data fields.
- Adopt palette style, file-search filter and Secure Items timeout preferences when the separate
  Settings process reloads changes.
- Route the custom extension-store action from Settings to the main process and mark it as presenting
  a window.
- Use ZLaunch wording in new cloud and relaunch UI. The seven cloud and two relaunch catalog keys
  already contain all eight translated languages. Retain upstream attribution and persisted schema
  identifiers where they identify upstream material or existing data.

## Validation evidence

All builds, tests and app UI checks ran in disposable QA session `acefe0b2`, using Xcode 26.6,
Swift 6.3.3 and macOS 26.6.2. No production app or user data was changed.

- The comprehensive harness run passed 120 of 121 harnesses; its sole remaining failure was a
  Quicklink confirmation assertion still expecting Tinycast branding. The corrected focused harness
  passed all 79 assertions. All 121 harnesses therefore passed across this run and focused follow-up.
- Debug compilation passed. The standard custom arm64 build passed bundle identity, helper,
  architecture and URL-isolation validation. No new Swift compiler warnings; the SDK emits its
  existing AppIntents metadata-extraction warning. A localization-only universal build was unsuitable
  for the arm64 bundle assertion; the standard `Custom/build.sh` output passed without weakening it.
- Lint exited successfully (84 existing/upstream SwiftLint warnings). Model-layer UI-import scan,
  custom configuration/project checks and all custom script tests passed. Generated project verified.
- Localization extraction and all eight translation checks passed. The added cloud release-note
  caveat passed its focused regression test.
- The actual app launched in the guest, and Command-comma opened a distinct Settings process.
  Changing Original Glass to Raycast Classic persisted and appeared after app relaunch. Compact
  Clipboard and Emoji controls were observed in both launcher themes. This is a focused smoke check,
  not exhaustive testing of every launcher feature or real hardware shortcut/TCC behavior.
- Secure Items previews used the actual native row in NSHostingView/NSWindow with synthetic data:
  24 combinations of three sizes, light/dark, selected/unselected and masked/revealed. Coordinator
  harnesses verify reveal reset and locked-state guards. Live authentication with real secrets was
  not exercised. Preview images accompany the separate Secure Items UI change.

Logs remain under `/Users/zlink/DEV/.vm-qa/evidence/acefe0b2/` (30-day runner retention), notably
`zlaunch-integration-20261127-final-20261127-185005.log`,
`zlaunch-integration-20261127-final-remaining-20261127-185240.log`, and
`zlaunch-integration-20261127-release-notes-20261127-185729.log`.

Real iCloud synchronization remains disabled and untested. Production signing, notarization,
updater delivery and installation require their own workflow evidence. No installation is claimed.
