#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
fixture=$(mktemp -d "${TMPDIR:-/tmp}/pip-localization-tests.XXXXXX")
trap 'rm -rf "$fixture"' EXIT
app="$fixture/LocalizationTests.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp -R pip/*.lproj "$app/Contents/Resources/"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>org.pip.localization-tests</string>
<key>CFBundleExecutable</key><string>LocalizationTests</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
</dict></plist>
PLIST
/usr/libexec/PlistBuddy -c 'Delete :OK' "$app/Contents/Resources/ru.lproj/Localizable.strings"
xcrun clang -fobjc-arc -fmodules -mmacosx-version-min=12.3 -Ipip \
  tests/LocalizationTests.m pip/Localization.m pip/preferences.m \
  -framework Cocoa -framework ScreenCaptureKit -o "$app/Contents/MacOS/LocalizationTests"
testbin="$app/Contents/MacOS/LocalizationTests"
"$testbin" en Preferences
"$testbin" zh-Hans 设置
"$testbin" zh-Hant 設定
"$testbin" ja 設定
"$testbin" ko 설정
"$testbin" ru Настройки
"$testbin" system:zh-TW 設定
"$testbin" system:fr Preferences
"$testbin" invalid-code Настройки
# Exercise the non-app-bundle lookup used by upstream's command-line builds.
cp "$testbin" "$fixture/LocalizationCLI"
cp -R "$app/Contents/Resources/"*.lproj "$fixture/"
"$fixture/LocalizationCLI" zh-Hant 設定
python3 tests/check_localization.py
