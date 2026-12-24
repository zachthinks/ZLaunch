# ZLaunch: your launcher, with an upstream safety net

ZLaunch is your separate version of Tinycast. Tinycast remains installed at
`/Applications/Tinycast.app`; nothing here removes it. The working project lives
at `/Users/zlink/DEV/ZLaunch`, and your fork is
https://github.com/zachthinks/ZLaunch. The official source is
https://github.com/abue-ammar/tinycast.

You do not need to learn Git to use this. Ask Codex to change ZLaunch, review the
result, and let the checked workflow prepare updates. Keep this project as the
place where future changes happen.

## Using it today

The regular **ZLaunch 0.1.5 (local build 15)** app is installed at `/Applications/ZLaunch.app`.
Build 15 fixes display switching and retains the approved Launch Key app icon. It retains native macOS clear
Liquid Glass tiles in LaunchDeck.
It retains compact submenu navigation with only the selected menu’s children
in an editable Key/Name/Action table. Row options contain reorder/remove, and batch
addition targets the selected submenu. Keys support letters, digits, punctuation
and two-character sequences, with same-submenu prefix conflicts rejected.
It retains batch additions, category search, stronger contrast, and higher floating placement. The public 0.1.5 release
remains build 6; build 15 was installed locally after Apple notarization.
It is signed with Developer ID and notarized by Apple. Its own setup has been
imported: 59 settings, one shortcut, one favorite, 186 clipboard entries, one
note and eight learning records. Its 28 migrated extensions are enabled, and
Accessibility shows Granted in macOS settings.

**ZLaunch Dev** remains a separate development configuration. Its installed copy
and generated app copies were removed after verification of the 0.1.5 release; saved Dev data is retained.
`Custom/build.sh` can recreate it at
`build/ZLaunchDerivedData/Build/Products/Debug/ZLaunch Dev.app`. Regular ZLaunch,
Dev and Tinycast each have their own settings, extension storage, credentials,
permissions and link handler. Moving between them requires an explicit native
backup/import and, for supported extra configuration, the local migration
utility. None silently borrows another app's preferences.

Both apps can stay installed. After importing matching shortcuts, run one at a
time. In particular, Caps Lock/Hyper Key uses a shared macOS keyboard mapping.
Quit ZLaunch before opening Tinycast for rollback; quit Tinycast before returning
to ZLaunch. Keep launch-at-login off until you choose your daily app. Permissions
such as Accessibility are granted separately in System Settings when you want
pasting, text expansion or Hyper Key. The custom app never registers `raycast://`
or `tinycast://`, so it does not take over the other apps' external links.
OAuth callbacks are routed to the current channel. Providers using native
callbacks must register `zlaunch://oauth` or `zlaunch-dev://oauth`, and the
extension must supply that URI. A provider tied only to Raycast callbacks
cannot work unchanged; HTTPS relays must support the custom scheme. Live
provider/relay compatibility remains unverified.

## What is available in the Store

Open ZLaunch and search for **Store**, or choose **Browse Store…** in Settings →
Extensions. The native Store follows Raycast v1's launcher layout: a compact
keyboard-selectable list, Featured, Trending and All Extensions sections, and a
searchable category picker beside the search field (⌘P). Those sections come
from Raycast's live catalog; category filters use its actual category search.

Return opens an extension's detail page, with screenshots, its description,
commands, author, contributors, update date, README and source links when the
catalog provides them. Return on that page installs it; ⌘Return installs a
selected listing directly. Installation shows progress, reports success or failure,
and offers Configure Extension after success. Installed extensions show a checkmark. Arrow keys
navigate, ⌘K opens actions, and Escape returns to the previous screen. More
results can be loaded without losing the current selection.

Installation reuses Tinycast's prebuilt installer and update tracking. Enable
extensions before installing; the existing consent dialog still applies. No
third-party code runs just from browsing. Compatibility varies: Raycast-only AI,
browser/window services and its OAuth proxy remain unsupported. Raycast's
endpoints are unofficial and may change; folder/GitHub installation remains
available. Dev and release installations stay separate.

This Store revision is included in ZLaunch 0.1.2. Automated checks and manual
verification are recorded in `Custom/store-verification.md`.

ZLaunch also offers **Raycast Classic** under Settings → General →
Appearance → Launcher style. It gives every launcher screen a quieter surface,
smaller corners and search type, and a flat footer. **Original Glass** remains
the default. System/Light/Dark and interface size are independent choices.

## Ask AI About This Window

ZLaunch 0.1.4 adds **Ask AI About This Window** under Settings → AI → Commands.
Enable AI, select an image-capable model, and assign the command a shortcut.
Invoke it over another app to open AI Chat with that window's screenshot staged.
The screenshot stays local until you send your question. macOS may ask for
Screen & System Audio Recording permission for ZLaunch; grant it in System
Settings and relaunch if macOS requests it. AI Chat's ordinary shortcut is unchanged.

## LaunchDeck

ZLaunch 0.1.5 adds LaunchDeck: a global shortcut opens a menu, then letter keys
navigate groups and run existing apps, websites, commands, or workflows. Search
for **Configure LaunchDeck** to arrange the menu. Valid edits autosave; unfinished
edits are protected when closing setup. Menu and Appearance have separate tabs.
List, Grid, Floating Tiles, and Liquid Glass offer different presentations of the same keys.
See [LaunchDeck](shortcut-palette.md) for behavior and verification details.

## How future customization stays maintainable

User-facing app labels, permission descriptions and status messages identify
ZLaunch. About links distinguish this fork from Tinycast's upstream community
and developer; About retains the copyright and license footer without a donation card.
Support entries open the upstream support page directly; ZLaunch does not show support reminders.
The `.tinycast` backup format, internal identifiers and license attribution
retain their original names.

An extension is the first choice for a new command or service that fits the
existing extension API. Keep your own extension source outside the launcher and
install its built folder. Use a native patch only for app-owned capabilities
that extensions cannot provide: Store installation controls, main launcher
layout, global preferences, update identity and host rendering. Keep those
patches narrowly scoped, with one purpose per commit. Do not rebuild the
extension installer or fork all of Raycast's extension collection.

The upstream SwiftUI/AppKit app uses Swift 6 and Xcode 26, targeting macOS 26.
It embeds the clipboard OCR helper and a committed JavaScriptCore runtime.
Building the app does not require Node; changing that runtime does. Its project
file is generated from `project.yml` using XcodeGen. Existing architecture,
performance constraints, AGPL license and attribution remain in place. Shipping
modified binaries should include access to the matching source; releases link
to the exact source commit in this public fork.

## What happens automatically

The fork stays public and normally uses GitHub's standard `ubuntu-latest` and
`macos-26` hosted runners. An explicitly enabled disposable MacBook VM can run
trusted custom/main push checks and the protected release job; see
[VM runner recovery](vm-runner.md). Each custom job is disabled automatically if the
repository becomes private. Custom workflows upload no Actions artifacts and
create no Actions caches. These rules are checked by `Custom/verify-config.mjs`.

GitHub checks for new **stable** upstream releases daily. It merges the released
commit into a candidate branch, keeps the custom changes, increments ZLaunch's
own version, and opens an update proposal. Build, lint, identity-isolation checks
and the complete upstream test suite run against the exact candidate commit.
An existing candidate can be resumed after an interrupted run.

The cloud **ZLaunch update status** monitor checks at **10am and 6pm Eastern**.
It reports actionable changes in its
[monitoring chat](https://chatgpt.com/c/6ae8d274-1c68-83ea-a052-1226ceaed213)
and is configured to stay quiet while nothing needs attention. It uses the
connected GitHub API and does not require this Mac or Codex to be open. The
former local monitor is paused. See
[notifications and approval](automatic-delivery.md#notifications-and-approval)
for scope, verification, and recovery. These checks are separate from GitHub's
daily sync and never approve, merge, publish, or install anything themselves.

Passing candidates are automatically fast-forwarded into `custom/main` after
exact-candidate checks pass, provided the base has not changed. Merge conflicts,
failed checks, or a changed base stop promotion. Changes to Store/UI, permissions,
the runtime, or the updater still need hands-on review before release approval.
AI does not run automatically just because a merge failed.

Hosted publication is enabled. After a successful stable promotion, GitHub runs
release preflight, then waits for `zachthinks` to approve the protected
`zlaunch-release` environment. Approval allows GitHub to build, sign, notarize,
verify, and publish the DMG and signature-preserving ZIP. Publication does not
require this Mac; installation still requires the user's updater-button action.
See [stable delivery](automatic-delivery.md) for approval and failure handling.
No Homebrew tap, upstream website or Discord announcement is touched.

Public release notes explain ZLaunch changes, include the official upstream
fixes with their source links, and link to the exact matching source commits.
A custom patch using the same Tinycast base identifies those upstream fixes as
inherited, rather than claiming them as new changes.

The existing Tinycast updater is reused rather than adding Sparkle. Release
ZLaunch checks **your fork's** GitHub releases. A newer valid version can show an
in-app Update prompt. Before replacement, it checks the bundle identifier,
version and complete signed bundle against your Apple signing team. The Dev
app never updates itself. The custom version starts at 0.1.0 and is independent
of Tinycast's version; `Custom/release.json` records both the upstream tag and
commit so we can always identify its base.

## When something conflicts

A textual merge conflict stops the sync. Automation records the upstream tag,
commit and affected files, aborts the merge, and leaves the last working custom
branch and installed app intact. A failed test or build also prevents release.
GitHub retains the conflict report in the run log and job summary; its normal
Actions notifications apply. The local Codex monitor also reports when update
status needs attention; it does not send a status message for every run.

Tell Codex: “Resolve the latest ZLaunch upstream update while preserving my
Store and customization.” Codex should read the failure, compare the official
change with the custom patch, and propose the smallest integration. For a real
product choice—such as upstream redesigning the same screen—it should show you
the alternatives in plain English. AI then runs tests and builds a separate
Dev app for review. It must never solve conflicts by discarding your feature,
weakening signature checks, sharing Tinycast data, or publishing failing tests.

A change can merge cleanly and still behave differently; that is why tests and
hands-on verification remain necessary. No promise that all future conflicts
will be rare or automatically resolvable is made.

## Publishing and remaining verification

GitHub is the configured publication path. As verified on November 2, 2026,
`ZLAUNCH_HOSTED_RELEASE_ENABLED=true`, signing-only validation is disabled, and
`zlaunch-release` requires approval from `zachthinks` on branch `custom/main`.
Signing secrets belong to that protected environment, never source control.
The trigger verifies exact successful promotion before requesting approval.

Local signing support and the `ZLaunch-Local` Keychain profile are retained for
explicitly coordinated recovery. Do not run a local publisher alongside hosted
publication. See [stable delivery](automatic-delivery.md) for ownership changes.
Installing a published update remains the user's updater-button action.

Historical 0.1.1 verification: the real updater successfully
downloaded, verified, installed and relaunched 0.1.1 from 0.1.0. We then quit
ZLaunch cleanly, restored the retained notarized 0.1.0 app bundle, verified it
ran with the same setup, and used the in-app updater again to return to 0.1.1.
All 78 preference keys remained identical; extension files and settings stayed
intact. Only two SQLite shared-memory bookkeeping files changed during normal
launching. Tinycast remained byte-for-byte unchanged throughout.

Retain the previous signed release and the private backups. Rollback means
quitting ZLaunch and restoring its previous app bundle, while keeping its own
settings in place. The updater intentionally refuses older versions, so it
cannot perform a downgrade. To return to official Tinycast, quit ZLaunch and
open the still-installed Tinycast app; its original settings remain separate.
Older releases may not understand future data formats, so assess that before
rolling back across a major upstream change.

## Settings migration

The native Tinycast backup/import is used, preserving its format and consent
rules. It transfers selected settings, its supported shortcut types, favorites,
clipboard entries, snippets, notes and launcher learning. It deliberately omits
extension payloads/state/sign-ins, AI/MCP configuration and chats, keys, some
feature opt-ins, custom content-folder paths, Quick Actions configuration,
settings-file syncing and some per-extension/snippet/Shortcut bindings.

The separate local extension migration copies payloads and strictly screened
non-secret preferences into ZLaunch's own directories. It never copies OAuth
or Keychain items, executes an extension, or changes the official root. It also
transfers screened AI connection metadata and the saved default model, but
leaves keys and feature consents behind. Sign in again where necessary. Optional
capabilities excluded by native import remain opt-in. Check the migration report
for omitted preferences; do not assume a shortcut counted by import was
successfully registered while another app owns it.

Your pre-import backup contains private data and is stored locally outside the
Git repository. Never attach it to a public issue or commit it. Both the native
backup and extension rollback backup should be retained until you are satisfied.

## Operator reference

- `Custom/migrate-local-setup.py`: preview or apply a local, backed-up copy of
  built extensions and screened preferences between distinct bundle domains.
  Close both apps first. It never copies credentials or feature consents.
- `Custom/build.sh`: signed Dev build; `CONFIGURATION=Release` selects Release.
- `Custom/check.sh`: full tests, lint, project regeneration consistency, clean
  unsigned Debug build, and source identity checks.
- `Custom/sync.mjs`: clean `custom/main` only; released upstream commit into an
  isolated candidate, with rollback on conflicts.
- `Custom/package.sh`: verifies release identity, signature and arm64 app/helper,
  then creates DMG/ZIP and checksums. It does not claim notarization on its own.
- `Custom/publish.sh`: requires clean, pushed custom/main and a notarization
  Keychain profile; checks/builds/notarizes before publishing the exact commit.
- `Custom/signature-test.swift`: real custom bundle accepted, official bundle and
  a tampered copy rejected.

The official remote is `upstream` and its push URL is disabled locally. Your
remote is `origin`. Custom work stays on `custom/main`; the upstream main branch
and tags are retained as reference history. Keep new features and maintenance
changes in distinct commits rather than rewriting upstream history.

## Custom app icons

ZLaunch uses the approved Launch Key artwork: ivory keycap with blue underglow.
Debug builds use an amber keycap and DEV badge. Original masters, prompts and
selection history live in `Custom/Design/LaunchKey/`. `python3 Custom/build-icons.py`
packages them into the two app icon sets in `Custom/Assets.xcassets/`. `project.yml`
selects ZLaunchIcon for production and ZLaunchDevIcon for Debug. Upstream's
`Tinycast/tinycast.icon` and its asset catalog remain untouched.

The icon was installed in local production 0.1.5 build 14 from source `2d47c5d`.
All 85 harnesses, lint, Debug and Release builds passed; Apple notarization and
Gatekeeper accepted it. The installed About screen visibly shows the new icon.
The saved menu was unchanged, including its Liquid Glass selection. The Dev icon
was verified in the compiled Debug bundle; no additional Dev app was installed.
Rollback and verification records are in ignored `build/zlaunch-icon-receipt/`.

The menu-bar label uses `ZLaunchMenuBarIcon`, a separate 18-point template vector
in the custom catalog. It adapts the approved rounded Launch Key and engraved Z
with an inset front bevel for monochrome light/dark rendering; the app icon
masters remain unchanged.

The refined raised-key menu icon (C) is installed locally in 0.1.6 build 21.
It uses build 20’s source baseline plus the icon change, preserving unrelated
working edits. Developer ID signature, Apple notarization and Gatekeeper passed;
all 145 preferences and the saved LaunchDeck menu were unchanged after restart.
Guest Debug/tests were blocked by the suspended VM’s stalled resume.
The prior signed build 20 and verification receipt remain at
`/Users/zlink/Documents/Codex/2026-10-13/task/menu-icon/`.

## Production updates and rollback (October 13, 2026)

Zach authorizes future ZLaunch updates directly in production after the relevant
checks pass. A separate installed Dev app is not required. Use the in-app updater
first; install manually only if the updater fails. A hosted build-runner failure
does not qualify as an updater failure. Always keep a rollback backup. Before replacing the
app, preserve the current signed app and a consistent backup of affected settings
and data, with a recorded recovery path. Verify the replacement signature and
installed version. Preserve user customizations, shortcuts and LaunchDeck data.
Flag any migration that prevents a reliable return to the previous app and data
before installing it; a backup alone does not prove restoration works. This
preference does not waive checks or authorize unrelated publication, credential
changes or irreversible cleanup. Keep the VM testing instructions in effect.

## Preparing GitHub-hosted signing

See [the protected hosted-signing setup](github-hosted-signing.md) for credential
maintenance, environment approval, and publisher ownership rules. Hosted
publication is enabled; changes to credentials or approval rules are separate
authorized operations.

## Efficient validation and release

See [release efficiency](release-efficiency.md) before preparing a release. Use
focused guest checks during iteration, one full hosted check for the final commit,
then reuse its verified promotion in the lightweight release preflight. Keep the
protected signing/notarization job and final installed-app smoke check. Reuse
unchanged UI evidence; do not repeat the entire validation ladder at every step.
