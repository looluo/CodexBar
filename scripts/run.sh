#!/usr/bin/env bash
# Build CodexBarApp and package it as a proper macOS .app bundle, then launch it.
#
# The bundle sets LSUIElement=true so the app runs as a background agent:
# no Dock icon, no Terminal window, and MenuBarExtra installs its status item
# reliably. (Running the bare `swift run` executable is unbundled, which opens
# a Terminal window and does not show the menu bar item.)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CONFIG="${1:-release}"

echo "[1/3] Building (config: ${CONFIG})..."
swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

APP="$ROOT/build/CodexBar.app"
echo "[2/3] Packaging ${APP}..."
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_DIR/CodexBarApp" "$APP/Contents/MacOS/CodexBarApp"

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

echo "[3/3] Launching..."
open "$APP"
