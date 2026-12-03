#!/bin/zsh
# Build Release, ad-hoc re-sign consistently, install to /Applications/MyNotch.app and launch.
set -e
cd "$(dirname "$0")"
./build.sh Release
APP=build/Build/Products/Release/MyNotch.app
# Re-sign inside-out with one (ad-hoc) identity so dyld library validation accepts every framework.
ENT=$(mktemp -t ent).plist
codesign -d --entitlements :- "$APP" > "$ENT" 2>/dev/null || true
find "$APP" -name "*.xpc" -o -name "*.framework" -o -name "*.app" -not -path "$APP" | sort -r | while read -r item; do
  codesign --force --sign - --timestamp=none "$item" 2>/dev/null || true
done
XPC_ENT=BoringNotchXPCHelper/BoringNotchXPCHelper.entitlements
[ -d "$APP/Contents/XPCServices/BoringNotchXPCHelper.xpc" ] && codesign --force --sign - --timestamp=none --entitlements "$XPC_ENT" "$APP/Contents/XPCServices/BoringNotchXPCHelper.xpc"
codesign --force --sign - --timestamp=none --entitlements "$ENT" "$APP"
for p in $(pgrep -x MyNotch); do kill -9 $p; done; sleep 1
rm -rf /Applications/MyNotch.app
cp -R "$APP" /Applications/MyNotch.app
xattr -dr com.apple.quarantine /Applications/MyNotch.app
open /Applications/MyNotch.app
