#!/usr/bin/env bash
# Build CodexBarApp and package it as a proper macOS .app bundle, then launch it.
#
# The bundle sets LSUIElement=true so the app runs as a background agent:
# no Dock icon, no Terminal window, and the menu bar status item installs
# reliably. (Running the bare `swift run` executable is unbundled, which opens
# a Terminal window and does not show the menu bar item.) The Agent Loop icon
# is rendered to an .icns and referenced via CFBundleIconFile.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CONFIG="${1:-release}"

echo "[1/4] Building (config: ${CONFIG})..."
swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

echo "[2/4] Generating app icon..."
ICON_DIR="$ROOT/build/icon"
rm -rf "$ICON_DIR"
mkdir -p "$ICON_DIR"
swift "$ROOT/scripts/generate_icon.swift" "$ICON_DIR/icon_1024.png"
ICONSET="$ICON_DIR/AppIcon.iconset"
mkdir -p "$ICONSET"
MASTER="$ICON_DIR/icon_1024.png"
make_size() { sips -z "$1" "$1" "$MASTER" --out "$ICONSET/$2.png" >/dev/null; }
make_size 16   "icon_16x16"
make_size 32   "icon_16x16@2x"
make_size 32   "icon_32x32"
make_size 64   "icon_32x32@2x"
make_size 128  "icon_128x128"
make_size 256  "icon_128x128@2x"
make_size 256  "icon_256x256"
make_size 512  "icon_256x256@2x"
make_size 512  "icon_512x512"
make_size 1024 "icon_512x512@2x"
iconutil -c icns "$ICONSET" -o "$ICON_DIR/AppIcon.icns"

echo "[3/4] Packaging ${ROOT}/build/CodexBar.app..."
APP="$ROOT/build/CodexBar.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/CodexBarApp" "$APP/Contents/MacOS/CodexBarApp"
cp "$ICON_DIR/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>CodexBar</string>
    <key>CFBundleDisplayName</key>
    <string>CodexBar</string>
    <key>CFBundleIdentifier</key>
    <string>com.looluo.CodexBar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleExecutable</key>
    <string>CodexBarApp</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

# Ad-hoc sign so the bundle launches cleanly on the local machine. Non-fatal.
if command -v codesign >/dev/null 2>&1; then
    codesign --force --sign - "$APP" >/dev/null 2>&1 || echo "  (codesign skipped)"
fi
# Nudge Finder to re-read the icon for an existing bundle path.
touch "$APP"

echo "[4/4] Launching..."
open "$APP"
