#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
node Custom/verify-config.mjs
node Custom/tests/sync-test.mjs
node Custom/tests/workflow-policy-test.mjs
node Custom/tests/release-state-test.mjs
node Custom/tests/migration-policy-test.mjs
node Custom/tests/signing-validation-test.mjs
node Custom/tests/signature-cloud-test.mjs
node Custom/tests/provisioning-profile-test.mjs
node Custom/tests/release-notes-test.mjs
node Custom/tests/github-release-api-test.mjs
node Custom/tests/check-reuse-test.mjs
node Custom/tests/hosted-release-test.mjs
node Custom/tests/publication-policy-test.mjs
node Custom/tests/delivery-test.mjs
node Custom/verify-project.mjs
git diff --exit-code -- Tinycast.xcodeproj
xcodebuild test -project Tinycast.xcodeproj -scheme Tinycast -destination "platform=macOS,arch=arm64" \
  -derivedDataPath "${DERIVED:-$PWD/build/ZLaunchDerivedData}" \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= PROVISIONING_PROFILE= CODE_SIGN_ENTITLEMENTS= ENABLE_HARDENED_RUNTIME=NO REGISTER_APP_IN_LAUNCH_SERVICES=NO -quiet
bash Custom/test-probes.sh
./Scripts/lint.sh
if rg -l 'import (AppKit|SwiftUI|Cocoa)' Tinycast/Features/*/Model/; then
  echo "Model layer imports UI frameworks" >&2; exit 1
fi
node Custom/verify-bundle.mjs "${DERIVED:-$PWD/build/ZLaunchDerivedData}/Build/Products/Debug/ZLaunch Dev.app" Debug
