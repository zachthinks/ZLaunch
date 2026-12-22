# Window Layouts

A **Window Layout** is a saved, declarative arrangement: these apps, at these sizes, at these
positions, on these displays and regular macOS Spaces. Running it from the launcher or a global shortcut opens whatever isn't
running and places every window in one pass.

It rides on Window Management's switch, its Accessibility grant and its gap setting, and adds no
dependency and no permission. Sizes are stored as fractions of `visibleFrame`, so a layout is
resolution-independent by construction.

## Invariants

- **`WindowLayoutGeometry.resolve` is the only thing that decides where a window goes**, and its
  inverse `describe` lives beside it so the two cannot drift. The editor's preview calls the same
  `resolve` the runner does; a view that derived a rect itself would draw a lie.
- **`resolve(describe(frame)) == frame` for any whole-point frame inside the box.** That identity is
  what makes Capture trustworthy, and `WindowLayoutTests` sweeps it over three displays and three
  gaps. The converse does **not** hold (`resolve` clamps and floors), so only idempotence
  (`resolve(describe(resolve(e))) == resolve(e)`) is asserted for degenerate entries.
- **A display is matched by `CGDisplayCreateUUIDFromDisplayID` and nothing else.** No name fallback,
  no ordinal guess, no fall-back-to-primary: an entry whose display is absent is _skipped_. Guessing
  would pile a three-monitor layout onto the laptop, which is worse than doing nothing.
- **The runner never touches `WindowActionMemory`.** Recording a layout's writes would make the next
  Left Half press read as "the user moved it", and would overwrite the single-level restore point.
  The visible consequence: Restore after a layout run returns the frame from before the last _window
  command_, not from before the layout.
- **At most one entry ends a run frontmost, by construction.** The mark is
  `WindowLayout.frontmostEntryID`, never a per-entry flag, so no sanitising can find two. A mark
  whose entry is gone is cleared, and a duplicate carries it to the copy's entry by position.
- **Capture always writes `usesPreferredGap: false` and describes against the raw `visibleFrame`.**
  Capturing against the gapped box would bake the current gap into every fraction and residual, so
  changing `windowGap` in Settings would move every window in every captured layout.
- **`Model/` stays Foundation + CoreGraphics.** `CGDisplayCreateUUIDFromDisplayID` lives in
  ColorSync, so the UUID string is produced in `Service/AXScreens` and injected. `WindowLayoutAnchor`
  maps onto `WindowPlacementEngine.Anchor` rather than doing its own arithmetic; its SwiftUI
  `Alignment` lives in the view, not the model, or the purity lint rule would catch it.

## Layout

| File                               | Imports                      | Role                                                   |
| ---------------------------------- | ---------------------------- | ------------------------------------------------------ |
| `Model/WindowLayout.swift`         | Foundation + CoreGraphics    | **Pure.** The record, its entry, and their sanitising  |
| `Model/WindowLayoutAnchor.swift`   | CoreGraphics                 | **Pure.** The 3×3 grid's persisted spelling            |
| `Model/WindowLayoutDisplay.swift`  | Foundation                   | **Pure.** The stored display identity                  |
| `Model/WindowLayoutGeometry.swift` | Foundation + CoreGraphics    | **Pure.** `resolve` and its inverse                    |
| `Model/WindowLayoutPlan.swift`     | Foundation + CoreGraphics    | **Pure.** What a run will do, decided before any write |
| `Model/WindowLayoutStore.swift`    | Foundation                   | The library, as JSON in `UserDefaults`                 |
| `Model/WindowLayoutDraft.swift`    | Foundation + CoreGraphics    | One in-flight edit, owned by the panel                 |
| `Service/AXWindowAccess.swift`     | AppKit + ApplicationServices | Every `AXUIElement` call, shared with the mover        |
| `Service/AXScreens.swift`          | AppKit + ColorSync           | `AXGeometry`, and displays with their UUIDs            |
| `Service/WindowInventory.swift`    | AppKit + ApplicationServices | What is on screen, read once per gesture               |
| `Service/WindowLayoutRunner.swift` | AppKit                       | Applies a plan; opens what isn't running               |
| `UI/WindowLayoutCoordinator.swift` | AppKit                       | The one run funnel, the library, the editor handoff    |
| `Settings/WindowLayout*.swift`     | SwiftUI                      | The pane's section and the editor panel                |

The first seven are what `WindowLayoutTests` drives, so none of them may gain an AppKit, SwiftUI
or `NSScreen` dependency.

## Geometry

An entry is a fraction of a **box**, then a 3×3 anchor, then a point offset. The box is the display's
`visibleFrame`, or `WindowPlacementEngine.canvas(visibleFrame, gap:)` when the layout opts into the
global gap; one expression covers both, since `sanitizedGap` returns 0 for a zero gap.

`resolve` composes, in this order and for these reasons:

1. Fractions clamp into 0…1; a non-finite one reads as full.
2. The size floors at **1 pt**, not at `WindowPlacementEngine`'s `max(200×150, 15%)`. That floor is
   tuned for _repeated_ shrinking; a one-shot authored fraction is a different job, and a 120 pt floor
   would break the round trip for any genuinely small window.
3. `anchor.place(size, in: box)`. The size has to exist before it can be anchored.
4. The offset is added **before** the clamp: the nudge is intent, the clamp only a safety net.
   Clamping first would let the offset push the window back off the display.
5. `clamped` pins the leading edge without resizing, then `rounded` snaps the four edges.

`describe` is the inverse. It clamps the size into the box **before** taking the ratio, so a stored
fraction is always one `resolve` can reproduce. The anchor is chosen **per axis**: `place` derives x
from the horizontal axis alone and y from the vertical alone, so the nearest of nine collapses to
3 + 3, and a tie prefers `center` (then `min`, then `max`) so the choice is deterministic.

**The residual offset is kept exact, never rounded.** A centred anchor on an odd free space lands on
a half point; rounding the residual there moves the window by a whole point on the way back, which is
the one bug the round-trip sweep caught.

## Running

`WindowLayoutCoordinator.runWindowLayout(id:)` is the one funnel for a palette row, a global shortcut
and the pane's Run button alike, so the feature switch cannot be bypassed. It hides the palette with
`restoreFocus: false`: an app the layout opens activates itself, and handing focus back first
pulls a different app forward mid-pass.

`WindowLayoutRunner.run` then:

1. Prompts for Accessibility once for the whole pass.
2. Reads connected displays, native Desktops and available windows; creates missing owned terminals
   and refreshes the inventory. Each sweep takes **one** `AXGeometry` snapshot. Mixing two anchors inside one
   run shears every rect, exactly as it would inside one command.
3. Builds the plan, which is pure and therefore the tested half.
4. Places every window that already exists, in one go with no `await` between them, so a
   multi-window layout lands in one visible step.
5. Opens what is missing, then waits for each window and places it. Moves bound windows into their
   requested Spaces, verifies membership and corrects geometry.
6. Focuses the frontmost entry's window, if the layout names one and the plan placed it.

A failed window listing or denied target skips that app, including entries with arguments. An
authorized app reporting an empty list still follows the normal launch path. Only successful opens
enter the wait. Placement and focus recheck the running app.

**Binding non-Terminal windows to entries** is greedy nearest-centre: among the app's unclaimed windows, the one
whose centre is closest to the entry's target wins. An already-correct desktop is then a no-op and
nothing swaps displays, which reading order alone would not give. An entry carrying an **argument**
always opens rather than claiming an existing window; that is the only reliable way to get another
window out of most apps, and it is what the user asked for. Two entries naming the same app _and_
argument describe one window, so the second is reported as `duplicateTarget`.

**Terminal windows belong to their entries.** Capture records the window number and Terminal's
launch date. A run reuses only that exact window in that same Terminal process; missing windows are
created individually with Terminal's AppleScript `do script`, even when Terminal is already running.
Unrelated terminals are never matched by proximity or title. Repeated runs reuse the replacements;
duplicating a layout clears its Terminal bindings. A Terminal argument is an existing folder path.
Changing it clears the binding so the next run opens a fresh window in that folder. Automation denial
is reported with the permission setting to change. Old entries lacking a session binding create their
own replacements on first run, or can be recaptured to adopt selected existing windows.

**Screen and Space** in the entry inspector selects its monitor and regular Desktop number (local to
that monitor, excluding full-screen app Spaces). Current Space preserves ordinary placement. Capture
records each window's current Desktop and enables a Space 1 fallback on the built-in screen. Space
numbers follow Mission Control's order; turn off automatic Space rearrangement for stable numbering.

**Fallback is per window.** Enable it and choose a fallback monitor and Space. With the preferred
monitor disconnected, geometry is recomputed against the fallback monitor using the same fractions,
anchor and offsets. An absent fallback monitor selects the built-in screen, or the first available
screen on a desktop Mac. Reconnecting the preferred monitor restores the original destination. A
missing Desktop skips that entry and names the missing Space; no Desktop is created automatically.
The original record is never overwritten with the fallback monitor's geometry.

`WindowSpaceAccess` reads native Spaces and executes the asynchronous bridged move operation used
by [yabai](https://github.com/asmvik/yabai/issues/2788). SIP stays enabled; no Dock injection or scripting
addition is installed. These are private SkyLight APIs, resolved at runtime. An unavailable capability
or unconfirmed move reports a failure. After the move, geometry is corrected once on its destination.
The saved file stores Desktop numbers; native Space IDs are resolved afresh on every run.

`AXEnhancedUserInterface` is suppressed **per application**, not per window, and restored in a
`defer`: the flag is application-scoped, and restoring per group means a long launch wait never
leaves it off.

**Focus comes last, once.** Every opened app activates itself on launch, so focusing any earlier
lets a later launch take the front back; focusing each app in turn would flicker across displays
and Spaces. The cost is that a layout waiting on a slow launch focuses only when that wait ends,
up to the deadline below. A cancelled run focuses nothing, and neither does a run whose frontmost
app, when the wait ends, is neither the one it started with nor one it opened; the user has moved
on. `AXWindowAccess.focus` is the same raise-and-activate sequence Switch Windows uses.

### The launch wait

Opening an app does not give you a window, and AX has no window-created notification without an
`AXObserver`. So the runner polls `WindowInventory` every 200 ms up to a 10 s deadline, inside the
gesture's own `Task`, honouring cancellation and storing nothing.

This is not the polling the feature rules out; that constraint is about **steady state**. Between
runs the feature holds no timer, no observer, no registration on any foreign process. Both
alternatives are worse: an `AXObserver` needs a registration per app _including apps not yet
running_, a run-loop source and teardown; and `didLaunchApplication` fires before any window exists,
so it would still need this same wait after it. The deadline is a `ContinuousClock` instant, so a
clock step or a sleep cannot shorten it.

**The plan is never recomputed mid-run.** A display appearing during the wait is ignored until the
next run: the honest reading of "no auto-apply on display change", and what keeps the single-snapshot
invariant true for every frame in the pass.

## Capture

**Create Layout from Current Windows** is `describe` applied to the desktop. It reads every window
that is `AXStandardWindow`, not minimized, not natively fullscreen, reports geometry, and is
positionable, a stricter filter than the mover's, because a Save panel must never become an entry.
Candidates come from `AppLauncher.quitAllTargets()`'s rule, excluded **by pid** rather than by
activation policy, since opening About flips Tinycast itself to `.regular`.

Only Accessibility is needed: `AXPosition` and `AXSize` are AX attributes. Screen Recording gates
window _titles_, which nothing here reads.

The frontmost app's focused window, when it is one of the captured windows, is marked **Bring to
front**. Capturing from Settings marks nothing, because Tinycast itself is frontmost then.

Capture never saves silently; the draft opens in the editor so it can be seen, trimmed and named.

## The editor

A Settings editor panel at `Theme.Size.layoutEditorSheet`, presented from Window Management so the
two launcher commands can open it too. Two columns split two to one: a selectable preview, and the
inspector. Both the width and the height are stated — the inspector reveals four field groups the
moment an app is picked, and a panel sized to its content would resize under the pointer.

- **The preview is handed its screens once** by the panel and re-reads them only on
  `didChangeScreenParameters`. Resolving displays inside `body` would cost an AX round trip per
  keystroke.
- **The map preserves display arrangement and relative size** through one affine transform of
  AX frames. Connected displays use live geometry; disconnected displays use explicitly saved
  snapshots and appear faded. Legacy displays without snapshots are listed as offline with unknown
  geometry rather than assigned an invented position.
- **No coordinate flip in the view.** `resolve` works in AX space (top-left origin, +Y down) and
  SwiftUI's y also points down. This is the one place the two conventions agree.
- **Clicking a preview window selects that entry in the inspector and dropdown.** Selection uses
  the entry's ID, so multiple windows from the same app keep their own settings. Each window is an
  accessible button; the selected window stays above overlapping entries.
- **Space tabs scope app tiles across the map.** Selecting an entry follows its assigned Space.
  Space counts are read per selected display, and unavailable stored destinations remain visible.
  The entry picker remains unfiltered so an offline or other-Space entry can always be edited.
- **Dragging and corner resizing edit the draft.** The inverse geometry is described through
  `WindowLayoutGeometry` and clamped to the destination display's box. No real window moves until Run.
- **The entry dropdown is a button and a popover, not a `Menu`.** A menu label stretches an
  `NSImage` out of aspect, so the app icon beside it smeared; `AppPickerPopover` is the pattern the
  rest of the app already uses to name an app.
- **A position cell is wider than its glyph, and carries the `contentShape`.** The glyph is a stroke,
  and a stroke is hittable only on the line. Each anchor's block spans half a pinned axis and all of
  a spanned one, so the nine cells read as nine distinct silhouettes.
- **Every field commits as it is typed**, so the preview moves with the keystroke and Save can
  never write behind a value the field still holds; `⌘↵` blurs nothing. A number field still
  never holds a bad value: out of range clamps and shows the clamped number on ↵ or focus loss,
  nonsense reverts. The inline error slot is therefore only for what a field cannot prevent: an
  empty or duplicate name, or a refused write.
- **Save is `⌘↵`, not `.defaultAction`.** Plain ↵ belongs to whichever field has focus. The footer
  draws the cap because here the cap and the behaviour come from one `.keyboardShortcut`, so the
  drift `docs/ui.md`'s no-caps-on-buttons rule guards against cannot happen.

**Bring to front** is a switch on the selected entry. Turning it on for a second entry moves the
mark rather than refusing, because the draft holds one ID, not a flag per entry.

A **quicklink argument is copied as its link text, not referenced.** A run is one non-interactive
pass, so a quicklink that later grows a `{placeholder}` would have nothing to prompt with; copying
also removes a whole failure class and any run-time dependency on `QuicklinkStore`.

## Wiring

- **`AppEntry.Kind.windowLayout`**: entries are `window-layout:<uuid>`, published by
  `AppIndex.setWindowLayouts(_:)` immediately **before** the window-command slice.
  `LauncherList.rows` mirrors that position; the slice order is the flat-selection invariant, and its
  `assert` proves membership but **not** order, so the two arrays must move together.
- **`HotKeyAction.windowLayout(id:)`**: persisted under `hotkey.windowLayout.<uuid>` with a
  `boundWindowLayoutIDs` index, the shape quicklinks and custom commands use. `WindowLayoutStore`
  decodes in `init`, so its live IDs are known by the time `hotKeys.load` prunes.
- **Settings**: one new key, `windowLayoutsShowInLauncher` (on). Its own flag rather than sharing
  `windowManagementShowInLauncher`: 34 command rows and three named layouts are different amounts of
  launcher noise, and wanting the layouts without the commands is the likelier preference. Layouts
  and their bindings ride in settings backups. A layout's row carries an alias field, dimmed with
  this switch or the row's own launcher checkbox.
- **Two commands**: `Create Window Layout` and `Create Layout from Current Windows`, both dropped
  from the launcher with the feature.

## Testing

`WindowLayoutTests` covers the record and its entry id, the anchor grid and the
AX-orientation lock, exact resolver frames, off-origin and negative-coordinate displays, offsets and
their clamping, degenerate fractions, gap arithmetic, `describe` at every anchor, the round-trip
identity, per-axis anchor independence, absent-display skipping, window binding and its determinism,
Codable round trips including a minimal hand-written payload, the frontmost mark surviving the
plan only when its entry is placed, store CRUD including a duplicate's remapped mark, validation,
sanitisation and persistence, and a fuzz sweep over every anchor × fraction × offset × gap ×
display.

`AXWindowAccess`, `AXScreens`, `WindowInventory` and `WindowLayoutRunner` have no automated
coverage, exactly as `WindowMover` and `SpaceSwitcher` do not. They need the manual sweep in
[testing.md](../testing.md#manual-regression-sweep).

## Destination and deletion verification

A preferred Space belongs to its selected display. When that display is disconnected,
the saved fallback Space is used instead; it can intentionally differ from the preferred
Space. For example, preferred BenQ Space 2 with built-in fallback Space 1 places the
window on the built-in display's Space 1. Changing the preferred Space does not change
an existing fallback choice.

Click a window in the preview and press Delete to remove that entry from the draft.
The preview owns the delete command; text fields retain normal text deletion. Cancel
leaves the saved layout unchanged. Removing the final entry disables Save.

After geometry and optional activation, the runner rechecks the requested native Space,
reapplies the move if needed, and checks membership over 300 milliseconds. Membership
in multiple Spaces does not count as placement on one requested Desktop. This check
cannot guarantee that another app or a later user action never moves the window again.

`WindowLayoutTests` also covers draft removal and selection across displays.
`WindowSpaceTests` covers stable, missing, incorrect, multiple, transient membership,
and cancellation through an injected read boundary. These are regression tests, not
proof of physical movement; native-window movement still needs a live macOS check.

### Space-scoped editor preview

The map shows assignments for one Space across the displayed monitors. Selecting an entry or
changing its destination follows that Space; the Preview Space menu inspects other
assignments. Current Space is its own assignment category. Displays are named on the map so a display cannot be mistaken for a desktop number. New and
existing layouts share this preview. Editing and Save do not move real windows;
run the saved layout using its play button, launcher entry, or shortcut.

## Display arrangements

The default entries remain the legacy/default arrangement. Optional named arrangements contain an
exact connected display UUID set, their own entries/frontmost identity, and last authored display
snapshots. Add display setup copies the active entries for the currently connected displays; selecting an
existing setup for the same display set avoids ambiguous matches. Arrangement switching preserves
unsaved edits in every variant. Names can be edited and variants removed without deleting Default.

At runtime, an explicit coordinator Run selects an exact connected-display set (case/order independent).
No match, or an ambiguous imported set, uses Default. The existing runner still resolves per-entry
Space IDs, window matching, and fallbacks. Runtime Terminal bindings are reconciled into the variant
that actually ran only if the original saved record is unchanged across the await.

Old JSON missing these optional fields decodes without migration. Copy/sanitize and settings-file
export/import preserve arrangements and snapshots; exported data omits runtime Terminal handles.
Older app versions discard unknown fields when saving, so retain a preference backup before rolling
back after authoring arrangements. Opening an editor never writes preferences; Cancel discards all
draft changes. The editor observes displays for drawing only and never runs a layout on connection.

## Pointer editing and setup clarity

The editor initially selects a unique arrangement matching the connected display UUID set; if
none matches, it opens Default. This is a one-time editor choice. Display connection changes while
editing refresh geometry without switching arrangements or moving real windows. Existing names
and all saved records remain unchanged. Add display setup asks for a name, copies the current
arrangement into the draft, and explains that the footer Save persists it. Existing display sets
cannot be duplicated through that action. Arrangement options contains Rename and Remove.

The map retains keyboard focus for Delete while suppressing the system's outer focus effect.
Selected tiles and displays retain their custom outlines. Any edge or corner resizes a tile, with
macOS frame-resize cursor feedback. The body moves it. Opposite edges stay anchored; minimum sizes
and display bounds still apply. Pointer previews and commits share the same geometry policy.

Collision constraints apply only to other entries on the same preferred display and assigned
Space. They stop at the first collision across the full pointer path, including fast drags through
thin tiles. Neighboring tiles never move. Existing overlaps remain untouched when loading, and a
gesture may reduce but never increase the area of an existing overlap. A corner stops as a whole
at first contact; use an individual edge to adjust the other dimension. Cross-display drops into
occupied space are rejected. Numeric inspector fields remain available for intentional stacking.

An offline monitor without a saved snapshot stays listed by name instead of receiving invented
geometry. Connect it while the editor is open, then Save to retain geometry for the active
arrangement. A per-window fallback handles a disconnected preferred monitor; display-matched
arrangements choose the whole layout only at explicit Run.
