#!/bin/sh
# Builds Readora and packs it into build/Readora-<version>.dmg, with a styled window to drag it to Applications.
# Finder lays the window out, so the first run asks to let the terminal control Finder.
set -eu
cd "$(dirname "$0")/.."

xcodegen generate --quiet
mkdir -p build
xcodebuild -project Readora.xcodeproj -scheme Readora -configuration Release -derivedDataPath build/dd \
    -destination 'generic/platform=macOS' -quiet build CODE_SIGN_IDENTITY=-

WORK="$(mktemp -d)"
STAGE="$WORK/stage"
RW="$WORK/rw.dmg"
mkdir "$STAGE"
ditto build/dd/Build/Products/Release/Readora.app "$STAGE/Readora.app"
ln -s /Applications "$STAGE/Applications"
VERSION="$(plutil -extract CFBundleShortVersionString raw "$STAGE/Readora.app/Contents/Info.plist")"
DMG="build/Readora-$VERSION.dmg"

# The art lives inside the app, so the window has only two entries even for someone who shows hidden files.
swift scripts/dmg-background.swift "$WORK"
tiffutil -cathidpicheck "$WORK/background.png" "$WORK/background@2x.png" \
    -out "$STAGE/Readora.app/Contents/Resources/dmg-background.tiff" >/dev/null
# Adding a file breaks the seal, so sign again. This also drops the debug entitlement Xcode adds to local builds.
codesign --force --sign - --options runtime --entitlements App/Readora.entitlements "$STAGE/Readora.app"
codesign --verify --deep --strict "$STAGE/Readora.app"

# Finder only records a layout on a writable volume, and finds disks by name, so use one no mounted image has.
VOLUME="readora-build-$$"
hdiutil create -quiet -volname "$VOLUME" -srcfolder "$STAGE" -fs HFS+ -format UDRW "$RW"
DEVICE="$(hdiutil attach "$RW" -noautoopen | awk '/Apple_HFS/ {print $1; exit}')"
trap 'hdiutil detach "$DEVICE" -force >/dev/null 2>&1 || true' EXIT

# Bounds include the 28 pt title bar, so the content is 600 x 400, the size of the art.
# Icon positions must match the slots in dmg-background.swift.
osascript >/dev/null <<APPLESCRIPT
tell application "Finder"
    set vol to disk "$VOLUME"
    set art to (POSIX file "/Volumes/$VOLUME/Readora.app/Contents/Resources/dmg-background.tiff") as alias
    open vol
    set win to container window of vol
    set current view of win to icon view
    set opts to the icon view options of win
    set arrangement of opts to not arranged
    set icon size of opts to 112
    set text size of opts to 13
    set label position of opts to bottom
    set background picture of opts to art
    set position of item "Readora.app" of vol to {150, 205}
    set position of item "Applications" of vol to {450, 205}
    close win
    -- Reopening resets the toolbar, and Finder records the window it last closed.
    open vol
    set win to container window of vol
    update vol without registering applications
    delay 2
    set toolbar visible of win to false
    set statusbar visible of win to false
    set the bounds of win to {200, 140, 800, 568}
    delay 1
    close win
end tell
APPLESCRIPT
sleep 2
sync
# Finder can report success without saving the layout; a bare record is 6148 bytes.
[ "$(stat -f %z "/Volumes/$VOLUME/.DS_Store")" -gt 8192 ] || { echo "Finder didn't save the layout; run again" >&2; exit 1; }
diskutil rename "$DEVICE" "Readora $VERSION" >/dev/null
hdiutil detach -quiet "$DEVICE"
trap - EXIT

# macOS leaves a .fseventsd folder behind, which shows for anyone who views hidden files. A short mount doesn't bring it back.
SWEEP="$(hdiutil attach "$RW" -nobrowse -noautoopen | grep -o '/Volumes/.*')"
[ ! -d "$SWEEP/.fseventsd" ] || rm -r "$SWEEP/.fseventsd"
hdiutil detach -quiet "$SWEEP"

hdiutil convert -quiet "$RW" -format UDZO -imagekey zlib-level=9 -ov -o "$DMG"
hdiutil verify -quiet "$DMG"
CHECK="$(hdiutil attach "$DMG" -nobrowse -readonly | grep -o '/Volumes/.*')"
CONTENTS="$(ls -A "$CHECK" | sort | tr '\n' ' ')"
hdiutil detach -quiet "$CHECK"
[ "$CONTENTS" = ".DS_Store Applications Readora.app " ] || { echo "unexpected DMG contents: $CONTENTS" >&2; exit 1; }
shasum -a 256 "$DMG"
