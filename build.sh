#!/bin/sh
set -eu
cd "$(dirname "$0")"
swift build --build-system native -c release --product CensorBeep
binary_dir=$(swift build --build-system native -c release --show-bin-path)
app="dist/ピー音スイッチ.app"
mkdir -p "$app/Contents/MacOS"
cp "$binary_dir/CensorBeep" "$app/Contents/MacOS/CensorBeep"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>CensorBeep</string>
<key>CFBundleIdentifier</key><string>local.censor-beep</string>
<key>CFBundleName</key><string>ピー音スイッチ</string>
<key>CFBundleDisplayName</key><string>ピー音スイッチ</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
codesign --force --sign - "$app"
printf 'Built: %s\n' "$app"
