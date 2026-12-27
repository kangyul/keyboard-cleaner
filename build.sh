#!/bin/zsh
# Builds the command-line binary and a double-clickable KeyboardCleaner.app bundle.
set -e
cd "$(dirname "$0")"

swiftc -O -swift-version 5 main.swift -o KeyboardCleaner
echo "빌드 완료: ./KeyboardCleaner"

APP=KeyboardCleaner.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp KeyboardCleaner "$APP/Contents/MacOS/KeyboardCleaner"
mkdir -p "$APP/Contents/Resources"
cp icon/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>KeyboardCleaner</string>
    <key>CFBundleDisplayName</key>
    <string>KeyboardCleaner</string>
    <key>CFBundleIdentifier</key>
    <string>com.github.kangyul.keyboardcleaner</string>
    <key>CFBundleExecutable</key>
    <string>KeyboardCleaner</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

# Ad-hoc sign so macOS can grant Accessibility / Input Monitoring to the app itself.
codesign --force --sign - "$APP"
echo "빌드 완료: ./$APP (더블클릭으로 실행)"
