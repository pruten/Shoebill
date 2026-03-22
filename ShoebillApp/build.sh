#!/bin/bash
set -e

SRCROOT="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SRCROOT")"
BUILD_DIR="$PROJECT_ROOT/build/ShoebillApp"
APP_BUNDLE="$BUILD_DIR/Shoebill.app"
CORE_LIB="$PROJECT_ROOT/intermediates/libshoebill_core.a"
SDK=$(xcrun --show-sdk-path)

if [ ! -f "$CORE_LIB" ]; then
    echo "Core library not found. Building..."
    make -C "$PROJECT_ROOT/core" -j "$(sysctl -n hw.ncpu)"
fi

SWIFT_FILES=(
    "$SRCROOT/ShoebillApp.swift"
    "$SRCROOT/EmulatorViewModel.swift"
    "$SRCROOT/ShoebillBridge.swift"
    "$SRCROOT/KeyboardHandler.swift"
    "$SRCROOT/MouseHandler.swift"
    "$SRCROOT/Views/ContentView.swift"
    "$SRCROOT/Views/EmulatorScreenView.swift"
    "$SRCROOT/Views/MetalRenderer.swift"
    "$SRCROOT/Views/SettingsView.swift"
)

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

echo "Compiling Swift sources..."
swiftc \
    -swift-version 5 \
    -target arm64-apple-macosx14.0 \
    -sdk "$SDK" \
    -import-objc-header "$SRCROOT/Shoebill-Bridging-Header.h" \
    -I "$PROJECT_ROOT/core" \
    -L "$PROJECT_ROOT/intermediates" \
    -lshoebill_core \
    -framework Metal \
    -framework MetalKit \
    -framework AppKit \
    -framework AudioToolbox \
    -framework UniformTypeIdentifiers \
    -framework CoreGraphics \
    -O \
    -o "$APP_BUNDLE/Contents/MacOS/Shoebill" \
    "${SWIFT_FILES[@]}"

cat > "$APP_BUNDLE/Contents/Info.plist" << 'PLISTEOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleExecutable</key>
	<string>Shoebill</string>
	<key>CFBundleIdentifier</key>
	<string>org.shoebill.ShoebillApp</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>Shoebill</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>0.2.0</string>
	<key>CFBundleVersion</key>
	<string>2</string>
	<key>LSMinimumSystemVersion</key>
	<string>14.0</string>
	<key>NSHumanReadableCopyright</key>
	<string>Copyright 2013-2015 Peter Rutenbar, 2026 Contributors. BSD 2-Clause.</string>
	<key>CFBundleIconFile</key>
	<string>AppIcon</string>
	<key>NSHighResolutionCapable</key>
	<true/>
	<key>NSPrincipalClass</key>
	<string>NSApplication</string>
</dict>
</plist>
PLISTEOF

if [ -f "$SRCROOT/AppIcon.icns" ]; then
    cp "$SRCROOT/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

echo "Build successful: $APP_BUNDLE"
echo "Run with: open $APP_BUNDLE"
