#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="TodoNotch"
VERSION="1.0.0"
APP_BUNDLE="$ROOT_DIR/dist/${APP_NAME}.app"
DMG_PATH="$ROOT_DIR/dist/${APP_NAME}-${VERSION}.dmg"

cd "$ROOT_DIR"

# Build app bundle if needed
if [[ ! -d "$APP_BUNDLE" || "${REBUILD_APP:-0}" == "1" ]]; then
    "$ROOT_DIR/scripts/build_app.sh"
fi

echo "Preparing DMG staging directory..."
STAGING_DIR="$(mktemp -d /tmp/todonotch-dmg.XXXXXX)"
trap 'rm -rf "$STAGING_DIR"' EXIT

cp -R "$APP_BUNDLE" "$STAGING_DIR/${APP_NAME}.app"
ln -s /Applications "$STAGING_DIR/Applications"

rm -f "$DMG_PATH"
echo "Creating ${DMG_PATH}..."
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    -imagekey zlib-level=9 \
    "$DMG_PATH"

echo "Done! Installer DMG created at: $DMG_PATH"
ls -lh "$DMG_PATH"
