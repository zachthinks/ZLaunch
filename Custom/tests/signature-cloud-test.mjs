import assert from "node:assert/strict";
import { chmodSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { spawnSync } from "node:child_process";

const root = mkdtempSync(join(tmpdir(), "zlaunch-signature-cloud-"));
const app = join(root, "ZLaunch.app");
const bin = join(root, "bin");
const id = "com.zachthinks.zlaunch";
const xml = (value) => Array.isArray(value)
  ? `<array>${value.map(xml).join("")}</array>` : `<string>${value}</string>`;
const plist = (values) => `<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>${Object.entries(values)
  .map(([key, value]) => `<key>${key}</key>${xml(value)}`).join("")}</dict></plist>`;
const entitlements = join(root, "entitlements.plist");
try {
  mkdirSync(join(app, "Contents/Helpers/ZLaunch Dictation.app/Contents"), { recursive: true });
  mkdirSync(bin);
  writeFileSync(join(app, "Contents/Info.plist"), plist({ CFBundleIdentifier: id }));
  writeFileSync(join(app, "Contents/Helpers/ZLaunch Dictation.app/Contents/Info.plist"),
    plist({ CFBundleIdentifier: `${id}.dictation` }));
  writeFileSync(join(bin, "codesign"), `#!/bin/bash
if [ "$1" = -d ]; then cat "$FIXTURE_ENTITLEMENTS"; exit; fi
if [ "$1" = -dv ]; then
  printf '%s\\n' 'Identifier=com.zachthinks.zlaunch.dictation' 'flags=0x10000(runtime)' 'Authority=Developer ID Application: Fixture' 'Timestamp=Fixture' >&2
fi
exit 0
`);
  chmodSync(join(bin, "codesign"), 0o755);
  const check = (values, expected) => {
    writeFileSync(entitlements, plist(values));
    const result = spawnSync("bash", [resolve("Scripts/verify-signature.sh"), app], {
      encoding: "utf8", env: { ...process.env, PATH: `${bin}:${process.env.PATH}`, FIXTURE_ENTITLEMENTS: entitlements }
    });
    assert.equal(result.status, expected, result.stdout + result.stderr);
  };
  check({}, 0);
  const cloud = {
    "com.apple.developer.icloud-services": ["CloudKit"],
    "com.apple.developer.icloud-container-identifiers": [`iCloud.${id}`],
    "com.apple.developer.icloud-container-environment": "Production",
    "com.apple.developer.aps-environment": "production"
  };
  check(cloud, 1);
  writeFileSync(join(app, "Contents/embedded.provisionprofile"), "synthetic profile-presence fixture");
  check(cloud, 0);
  for (const key of Object.keys(cloud)) {
    const missing = { ...cloud }; delete missing[key]; check(missing, 1);
  }
  check({ ...cloud, "com.apple.developer.icloud-container-identifiers": ["iCloud.com.abueammar.tinycast"] }, 1);
  check({ ...cloud, "com.apple.developer.icloud-container-identifiers": [`iCloud.${id}`, "iCloud.com.abueammar.tinycast"] }, 1);
  check({ ...cloud, "com.apple.developer.icloud-container-environment": "Development" }, 1);
  check({ ...cloud, "com.apple.developer.aps-environment": "development" }, 1);
  console.log("Signature policy accepts local-only builds and rejects incomplete or foreign cloud entitlements.");
} finally { rmSync(root, { recursive: true, force: true }); }
