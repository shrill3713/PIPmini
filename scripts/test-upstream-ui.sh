#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/Tests
sources=()
for source in pip/*.m; do
  [[ "$source" == pip/main.m ]] || sources+=("$source")
done
xcrun clang -fobjc-arc -fmodules -mmacosx-version-min=12.3 -I. -Ipip -DNO_AIRPLAY \
  -DCGPreflightScreenCaptureAccess=PiPTestPermission -DCGRequestScreenCaptureAccess=PiPTestRequestPermission \
  -DCGWindowListCopyWindowInfo=PiPTestWindowList -DCGSCopySpacesForWindows=PiPTestSpaces \
  tests/UpstreamUITests.m "${sources[@]}" -F /System/Library/PrivateFrameworks \
  -framework Cocoa -framework AVFoundation -framework CoreImage -framework CoreVideo \
  -framework CoreMedia -framework ApplicationServices -framework ScreenCaptureKit \
  -framework QuartzCore -framework OpenGL -framework Metal -framework MetalKit \
  -framework VideoToolbox -framework AudioToolbox -framework PIP -framework SkyLight \
  -o build/Tests/UpstreamUITests
cp -R pip/*.lproj build/Tests/
for language in en zh-Hans zh-Hant ja ko ru; do
  build/Tests/UpstreamUITests "$language"
done
