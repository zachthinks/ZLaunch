# Tinycast 0.19.1 integration

ZLaunch 0.1.29 merges upstream 01d992663d7dab0f1df6f64e273762d9d843ae27
into the 0.1.28 fork. Custom launcher themes, LaunchDeck, Secure Items, Store,
window layouts, Space movement and Focus Mode remain available. Focus Mode and
window-management production sources are unchanged from the physical-monitor fix.

Upstream adds Quick Look for files and clipboard items, optional Accessibility
onboarding, compact Escape behavior and updated OpenCode discovery. Custom tests
now use upstream's hosted Swift Testing target. Process-bound integration probes
remain separate under Tests/Probes and run through Custom/test-probes.sh.

## Integration validation

The disposable MacBook QA VM used Xcode 26.6 and macOS 26.6.2. The merged Debug
app compiled; generated-project, bundle identity, helper, model-boundary and lint
checks passed. Existing app lint warnings were unchanged.

The first complete hosted run passed 2,936 tests and exposed three Notes mouse
fixture failures, with one upstream skip. After correcting fixture event delivery,
all 81 focused Notes and hotkey tests passed without changing production editor
code or weakening selection assertions. The fixture checks coordinate round trips
and supplies tracking events per window instead of relying on synthetic event
queue coordinate conversion. The final source receives the full custom CI check
before release promotion.

The separate probes passed Secure Items coordinator and Store sequencing checks,
376 extension-runtime checks and 150 installed-AI checks. The optional fish-shell
case was skipped because fish is absent from the QA image. Managed-policy tests
use a scratch existence check; production defaults still inspect the real policy.

Interactive VM checks confirmed that Accessibility can be skipped during onboarding
and that one Escape clears the query and collapses results in both launcher themes.
Quick Look classification, supported file types and shortcuts passed automated tests.

Local logs and screenshots are under build/upstream-0.19.1 and QA evidence session
ae2f749e. Final release and installed-monitor receipts belong to build/release-0.1.29.
