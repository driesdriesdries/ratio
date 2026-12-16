#!/bin/zsh
# Build a universal (Apple Silicon + Intel), ad-hoc signed Release and zip it
# into dist/ for GitHub Releases. Not notarized: users approve it once in
# System Settings > Privacy & Security > Open Anyway.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(grep MARKETING_VERSION project.yml | head -1 | sed -E 's/.*"(.*)".*/\1/')
xcodegen generate --quiet
xcodebuild -project Ratio.xcodeproj -scheme Ratio -configuration Release \
  -derivedDataPath build/release ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO -quiet build

APP=build/release/Build/Products/Release/Ratio.app
mkdir -p dist
ZIP=dist/Ratio-$VERSION.zip
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
lipo -archs "$APP/Contents/MacOS/Ratio"
echo "$ZIP"
