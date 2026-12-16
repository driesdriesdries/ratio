#!/bin/zsh
# Build Ratio in Release and install it to ~/Applications, then relaunch it.
# Note: builds are ad-hoc signed until we have an Apple Developer ID, so macOS
# may ask for Accessibility access again after each install.
set -euo pipefail
cd "$(dirname "$0")/.."

xcodegen generate --quiet
xcodebuild -project Ratio.xcodeproj -scheme Ratio -configuration Release \
  -derivedDataPath build -quiet build

# Re-sign with a stable local certificate (if present) so macOS keeps the
# Accessibility grant across rebuilds. Ad-hoc signatures change every build.
APP=build/Build/Products/Release/Ratio.app
if security find-identity -p codesigning | grep -q "Ratio Local Signing"; then
  codesign --force --deep --sign "Ratio Local Signing" "$APP"
else
  echo "warning: no 'Ratio Local Signing' certificate; Accessibility may need re-granting"
fi

pkill -x Ratio 2>/dev/null || true
mkdir -p ~/Applications
rm -rf ~/Applications/Ratio.app
cp -R build/Build/Products/Release/Ratio.app ~/Applications/
open ~/Applications/Ratio.app
echo "Installed ~/Applications/Ratio.app"
