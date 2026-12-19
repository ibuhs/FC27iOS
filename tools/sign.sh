#!/bin/bash
# Signs the IPA with your own identity and, with DEVICE set, installs it. It is not opened.
#   IDENTITY="Apple Development: Your Name" PROFILE=my.mobileprovision BUNDLE_ID=com.example.fc27 [DEVICE=<id from: xcrun devicectl list devices>] tools/sign.sh
# The profile needs Increased Memory Limit and Extended Virtual Addressing. Keep about 60 GB free: the app is unpacked beside the IPA, and macOS keeps a copy of its own while it installs.
set -euo pipefail
: "${IDENTITY:?}" "${PROFILE:?}" "${BUNDLE_ID:?}"
profile=$(cd "$(dirname "$PROFILE")" && echo "$PWD/$(basename "$PROFILE")")
cd "$(dirname "$0")/.."; out=local/signed
rm -rf "$out"; mkdir -p "$out"; echo "unpacking"; ditto -x -k local/EaSportsFc27.ipa "$out"
app=$(ls -d "$out"/Payload/*.app | head -1)
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$app/Info.plist"
cp "$profile" "$app/embedded.mobileprovision"
security cms -D -i "$profile" > "$out/profile.plist"; plutil -extract Entitlements xml1 -o "$out/entitlements.plist" "$out/profile.plist"
for e in increased-memory-limit extended-virtual-addressing; do grep -q "$e" "$out/entitlements.plist" || { echo "the profile lacks $e"; exit 1; }; done
xattr -cr "$app"
find "$app" -depth \( -name "*.framework" -o -name "*.dylib" -o -name "*.appex" \) -print0 | while IFS= read -r -d '' f; do codesign --force --sign "$IDENTITY" --timestamp=none "$f"; done
echo "signing"; codesign --force --sign "$IDENTITY" --timestamp=none --entitlements "$out/entitlements.plist" "$app"
codesign --verify --deep --strict "$app"; echo "signed: $app"
if [ -n "${DEVICE:-}" ]; then xcrun devicectl device install app --device "$DEVICE" "$app"; fi
