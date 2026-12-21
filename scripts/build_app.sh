#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="TodoNotch"
BUILD_DIR="$ROOT_DIR/.build/release"
APP_BUNDLE="$ROOT_DIR/dist/${APP_NAME}.app"
RESOURCES_DIR="$ROOT_DIR/Resources"
ICON_ICNS="$RESOURCES_DIR/AppIcon.icns"

cd "$ROOT_DIR"

if [[ "${SKIP_SWIFT_BUILD:-0}" != "1" ]]; then
    echo "Building ${APP_NAME} (release)..."
    swift build -c release
fi

# Generate AppIcon.icns if not present
if [[ ! -f "$ICON_ICNS" ]]; then
    echo "Generating AppIcon.icns..."
    mkdir -p "$RESOURCES_DIR"
    swift "$ROOT_DIR/scripts/generate_icon.swift" "$ICON_ICNS"
fi

echo "Assembling ${APP_NAME}.app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
chmod +x "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$ICON_ICNS" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>TodoNotch</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.todonotch</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>TodoNotch</string>
    <key>CFBundleDisplayName</key>
    <string>TodoNotch</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

# Ad-hoc sign so macOS allows running smoothly locally
codesign --force --deep --sign - "$APP_BUNDLE" 2>/dev/null || true

echo "Done! App bundle created at: $APP_BUNDLE"
