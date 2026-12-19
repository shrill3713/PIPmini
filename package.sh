#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"
BUILD="$ROOT/build"
mkdir -p "$BUILD"
STAGING="$(mktemp -d "$BUILD/.package.XXXXXX")"
trap 'rm -rf "$STAGING"' EXIT

xcodebuild -project pip.xcodeproj -scheme PiP -configuration Release \
    -destination 'generic/platform=macOS' -derivedDataPath "$STAGING/DerivedData" \
    'ARCHS=arm64 x86_64' ONLY_ACTIVE_ARCH=NO ENABLE_CODE_COVERAGE=NO \
    MACOSX_DEPLOYMENT_TARGET=12.3 build

APP="$STAGING/DerivedData/Build/Products/Release/PIPmini.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist")"
[[ "$VERSION" =~ ^[0-9]+(\.[0-9]+)*$ ]]
mkdir "$STAGING/payload"
ditto "$APP" "$STAGING/payload/PIPmini.app"
ln -s /Applications "$STAGING/payload/Applications"
IMAGE="$STAGING/PIPmini-$VERSION.dmg"
hdiutil create -quiet -srcfolder "$STAGING/payload" -volname PIPmini -format UDZO "$IMAGE"
codesign --force --timestamp=none --sign - "$IMAGE"
python3 scripts/macos_privacy.py "$IMAGE" --build-path "$ROOT"
mv "$IMAGE" "$BUILD/"
printf 'Verified %s\n' "$BUILD/${IMAGE##*/}"
