#!/bin/zsh
# Builds Glim.app next to this script.
set -e
cd "${0:A:h}"
VERSION=$(cat VERSION)
rm -rf build/app && mkdir -p build/app/Glim.app/Contents/{MacOS,Resources}
B=build/app/Glim.app/Contents
swiftc -O -whole-module-optimization -swift-version 5 -parse-as-library -target "$(uname -m)-apple-macosx15.0" Sources/*.swift -o $B/MacOS/Glim
$B/MacOS/Glim --icon build/app/Glim.iconset
iconutil -c icns build/app/Glim.iconset -o $B/Resources/Glim.icns
cat > $B/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Glim</string>
<key>CFBundleExecutable</key><string>Glim</string>
<key>CFBundleIdentifier</key><string>local.glim.pet</string>
<key>CFBundleIconFile</key><string>Glim</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSAppleEventsUsageDescription</key><string>Glim can play, pause, skip and love songs in the Music app when you ask him to from his menu.</string>
<key>NSAudioCaptureUsageDescription</key><string>Glim listens to how loud the Music app or Cider is, moment to moment, so he can dance to the beat. Nothing is recorded or kept.</string>
</dict></plist>
PLIST
codesign --force --sign - build/app/Glim.app
rm -rf Glim.app && mv build/app/Glim.app Glim.app
echo "Built Glim.app $VERSION"
