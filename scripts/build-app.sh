#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

ICONSET=build/AppIcon.iconset
APP=build/PostPeak.app

swift build -c release --arch arm64 --arch x86_64
rm -rf "$APP" "$ICONSET"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ICONSET"

if [ ! -f Resources/AppIcon.png ]; then
  swift scripts/make-icon.swift Resources/AppIcon.png
fi
for s in 16 32 128 256 512; do
  sips -z $s $s Resources/AppIcon.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) Resources/AppIcon.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

cp .build/apple/Products/Release/PostPeak "$APP/Contents/MacOS/PostPeak"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>PostPeak</string>
  <key>CFBundleDisplayName</key><string>PostPeak</string>
  <key>CFBundleIdentifier</key><string>com.travelingtice.postpeak</string>
  <key>CFBundleExecutable</key><string>PostPeak</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST
codesign --force --sign - "$APP"
echo "Built $APP"
