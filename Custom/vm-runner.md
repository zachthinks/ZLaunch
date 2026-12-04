# Disposable MacBook runner recovery

When hosted macOS capacity blocks delivery, set repository variable
`ZLAUNCH_VM_RUNNER_ENABLED=true` for an explicitly coordinated release. Only
push checks on this repository's custom/main and its protected release job use
the fixed `zlaunch-macbook` label. Pull requests and upstream candidate checks
continue using hosted runners. Keep the variable off outside recovery.

Use the QA VM manager and its current template. The template contains the pinned,
checksum-verified official Actions runner. Register a fresh VM with `--ephemeral`
and `--no-default-labels --labels zlaunch-macbook`. Keep no host shares or personal
credentials in the VM. Start it only for the intended reviewed job; inspect queued
jobs before registration. A public repository's runner is not a security boundary
against arbitrary workflow edits. Never approve untrusted workflow runs while the
runner is online. Delete each VM after its single job, preserving diagnostic logs.

Use separate clean VMs for checks and signing. Signing still requires the existing
protected environment, current-main and exact-promotion checks, and temporary
keychain cleanup. GitHub remains the sole publisher, with its existing concurrency
lock; this is a change of compute, not a second local publication path.

When checks pass, promote that exact source using custom-sync.yml. Start a fresh
runner for the approved release job. After publication, remove any leftover runner
registration and restore the variable to false. Back up the installed app and data,
then use its in-app updater. Do not bypass notarization or signature verification.
