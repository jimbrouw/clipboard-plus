#!/bin/bash
set -e

echo "🔨 Building Clipboard+..."
swift build -c release 2>&1

BINARY_PATH=".build/release/ClipboardPlus"
APP_NAME="Clipboard+.app"
APP_DIR="$APP_NAME/Contents/MacOS"
RESOURCES_DIR="$APP_NAME/Contents/Resources"

echo "📦 Creating app bundle..."
rm -rf "$APP_NAME"
mkdir -p "$APP_DIR"
mkdir -p "$RESOURCES_DIR"

cp "$BINARY_PATH" "$APP_DIR/ClipboardPlus"

# Create Info.plist
cat > "$APP_NAME/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>ClipboardPlus</string>
    <key>CFBundleIdentifier</key>
    <string>com.clipboard-plus.app</string>
    <key>CFBundleName</key>
    <string>Clipboard+</string>
    <key>CFBundleDisplayName</key>
    <string>Clipboard+</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

echo ""
echo "✅ Built successfully: $APP_NAME"
echo ""
echo "To launch now:"
echo "  open \"$APP_NAME\""
echo ""
echo "To install permanently:"
echo "  cp -r \"$APP_NAME\" /Applications/"
echo ""
echo "To launch at login:"
echo "  Open System Settings → General → Login Items → Add Clipboard+.app"
