#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")/.."

BIN="$(mktemp -d "${TMPDIR:-/tmp}/zlaunch-probes.XXXXXX")"

trap 'rm -rf "$BIN"' EXIT

ONLY="${1:-}"

run() {
    local name="$1"
    shift
    if [[ -n "$ONLY" && "$ONLY" != "$name" ]]; then return; fi
    local bundle="$BIN/$name.app"
    mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
    cp Tinycast/Resources/RaycastRuntime.generated.js "$bundle/Contents/Resources/"
    cat > "$bundle/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict><key>CFBundleExecutable</key><string>$name</string>
<key>CFBundleIdentifier</key><string>com.zachthinks.zlaunch.probe.$name</string>
<key>CFBundlePackageType</key><string>APPL</string></dict></plist>
PLIST
    swiftc -swift-version 6 "$@" "Tests/Probes/$name.swift" -o "$bundle/Contents/MacOS/$name"
    python3 - "$bundle/Contents/MacOS/$name" <<'PYRUN'
import os, signal, subprocess, sys
process = subprocess.Popen([sys.argv[1]], start_new_session=True)
try:
    code = process.wait(timeout=180)
except subprocess.TimeoutExpired:
    os.killpg(process.pid, signal.SIGKILL)
    process.wait()
    raise SystemExit("Probe timed out: " + sys.argv[1])
raise SystemExit(code)
PYRUN
}

E=Tinycast/Features/Extensions

L=Tinycast/Features/Launcher/Model

run SecureItemsCoordinatorTests Tinycast/Features/SecureItems/Model/SecureItem.swift Tinycast/Features/SecureItems/Service/SecureItemsKeychain.swift Tinycast/Features/SecureItems/Service/SecureItemsClipboard.swift Tinycast/Features/SecureItems/UI/SecureItemsCoordinator.swift Tinycast/Platform/NotificationToken.swift Tests/Probes/SecureItemsCoordinatorFixtures.swift


run ext-store-session-test $E/Model/ExtensionListing.swift \
                           $E/Model/ExtensionStoreResponse.swift \
                           $E/Service/ExtensionStoreSession.swift

run ExtensionTests    -parse-as-library \
                           Tests/Probes/ExtensionTests+MenuBar.swift \
                           Tests/Probes/ExtensionFetchTests.swift \
                           $E/Model/ExtensionLaunchError.swift \
                           $E/Model/ExtensionMenuBarSnapshot.swift \
                           $E/Service/ExtensionStorage.swift \
                           $E/Service/ExtensionMenuBarManager.swift \
                           $E/Model/ExtensionCommandMetadata.swift \
                           $E/Service/ExtensionCommandMetadataStore.swift \
                           $E/UI/ExtensionMenuBarController.swift \
                           $E/UI/ExtensionMenuBarImage.swift \
                           Tinycast/Platform/Appearance.swift \
                           Tinycast/Platform/AppDisplayName.swift \
                           Tinycast/Platform/Images/IconCache.swift \
                           Tinycast/Platform/Images/SystemIconTheme.swift \
                           Tinycast/DesignSystem/Theme.swift \
                           Tinycast/DesignSystem/InterfaceMetrics.swift \
                           $E/Model/ExtensionBootConfig.swift \
                           $E/Model/ExtensionDeepLink.swift \
                           $E/Model/ExtensionLaunchType.swift \
                           $E/Model/ExtensionFormField.swift \
                           $E/Model/ExtensionGridLayout.swift \
                           $E/Model/ExtensionSearchState.swift \
                           $E/Model/ExtensionManifest.swift \
                           $E/Model/ExtensionRefreshPolicy.swift \
                           $E/Model/ExtensionRefreshState.swift \
                           $E/Model/RenderNode.swift \
                           $E/Model/ExtensionPickerItem.swift \
                           $E/Model/ExtensionSearchAccessory.swift \
                           $E/Service/ExtensionCatalog.swift \
                           $E/Service/ExtensionFetcher.swift \
                           Tinycast/Platform/ProcessExit.swift \
                           $E/Service/ExtensionIconCache.swift \
                           $E/Service/ExtensionNodeShims.swift \
                           $E/Service/ExtensionOAuthKeychain.swift \
                           $E/Service/ExtensionOAuthSession.swift \
                           $E/Service/ExtensionRuntime.swift \
                           $E/Service/ExtensionNameResolver.swift \
                           $E/Service/ExtensionWebSocketBridge.swift \
                           $E/UI/ExtensionAnimatedImage.swift \
                           $E/UI/ExtensionImage.swift \
                           $E/UI/ExtensionScreen.swift \
                           $L/SearchRelevance.swift \
                           Tinycast/Platform/Compression/Zlib.swift \
                           Tinycast/Features/Clipboard/Model/ColorValue.swift \
                           Tinycast/Features/Clipboard/Model/ColorSpaces.swift \
                           Tinycast/DesignSystem/IconTint.swift

run installed-ai-test Tinycast/Features/AI/Model/*.swift \
    Tinycast/Features/AI/Service/AIProvider.swift \
    Tinycast/Features/AI/Service/AIToolLoopProvider.swift \
    Tinycast/Features/AI/Service/InstalledCLIProvider.swift \
    Tinycast/Features/AI/Service/InstalledAIProbe.swift \
    Tinycast/Features/AI/Service/InstalledAIManager.swift \
    Tinycast/Features/AI/Service/OpenCodeMCPBridge.swift \
    Tinycast/Features/AI/Service/OpenCodeServer.swift \
    Tinycast/Features/AI/Service/OpenCodeCatalogService.swift \
    Tinycast/Platform/ExecutableLocator.swift Tinycast/Platform/ProcessExit.swift \
    Tinycast/Platform/CommandProbe.swift \
    Tinycast/Platform/AppPaths.swift
