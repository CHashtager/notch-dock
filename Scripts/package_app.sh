#!/usr/bin/env bash
set -euo pipefail

CONFIGURATION="${1:-debug}"
MODE="${2:-}"
VERSION="${NOTCHDOCK_VERSION:-${3:-0.1.0}}"
VERSION="${VERSION#v}"
BUILD_NUMBER="${NOTCHDOCK_BUILD_NUMBER:-${GITHUB_RUN_NUMBER:-1}}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$ROOT_DIR/.build/NotchDock.app"
MACOS_DIR="$APP_DIR/Contents/MacOS"

if [[ -z "$MODE" ]]; then
    if [[ "$CONFIGURATION" == "release" ]]; then
        MODE="menu"
    else
        MODE="dev"
    fi
fi

if [[ "$MODE" != "dev" && "$MODE" != "menu" ]]; then
    echo "Usage: bash Scripts/package_app.sh [debug|release] [dev|menu]"
    exit 2
fi

BUILD_DIR="$(swift build -c "$CONFIGURATION" --show-bin-path)"
swift build -c "$CONFIGURATION"

ICNS_PATH="$ROOT_DIR/Resources/AppIcon.icns"
if [[ ! -f "$ICNS_PATH" ]]; then
    echo "Generating app icon..."
    swift "$ROOT_DIR/Scripts/generate_app_icon.swift" "$ROOT_DIR/.build/AppIcon.iconset"
    mkdir -p "$ROOT_DIR/Resources"
    iconutil -c icns "$ROOT_DIR/.build/AppIcon.iconset" -o "$ICNS_PATH"
fi

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$APP_DIR/Contents/Resources"
cp "$BUILD_DIR/NotchDock" "$MACOS_DIR/NotchDock"
cp "$ICNS_PATH" "$APP_DIR/Contents/Resources/AppIcon.icns"

if [[ "$MODE" == "menu" ]]; then
    LSUIELEMENT_VALUE="<true/>"
else
    LSUIELEMENT_VALUE="<false/>"
fi

cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>NotchDock</string>
    <key>CFBundleIdentifier</key>
    <string>dev.deviant.notchdock</string>
    <key>CFBundleName</key>
    <string>NotchDock</string>
    <key>CFBundleDisplayName</key>
    <string>NotchDock</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$BUILD_NUMBER</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    $LSUIELEMENT_VALUE
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

codesign --force --deep --sign - --identifier dev.deviant.notchdock "$APP_DIR"

echo "Created $APP_DIR ($MODE mode)"
