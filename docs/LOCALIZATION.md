# PIPmini UI localization

This fork starts at upstream `5d48a2f271abe0041a12783221b1369d8e8b751d` and adds UI localization only. The app now uses the distinct name PIPmini and bundle identifier org.pipmini.app, with independent preferences and macOS permission entries. PIPmini 3.1 introduced the additional UI languages. The macOS minimum, capture/permission flow, AirPlay, HLS, and camera discovery retain upstream behavior; packaging targets the renamed app. There is no network restriction, new updater, or camera filter.

## Language selection

Choose **PIPmini → Language…** in the macOS menu bar. This opens Preferences, scrolls to the language picker even if the table was previously scrolled down, and focuses it. The same **UI language (restart required)** selector is the first row of **PIPmini → Settings…** (Preferences on older macOS). Choices are System Default, English, Simplified Chinese, Traditional Chinese, Japanese, Korean, and Russian. A localized **Restart Now / Later** prompt appears when the saved selection changes. Restart Now saves the choice, shuts down normally, and reopens this exact build after the old process exits. Later keeps the running UI language and applies the saved choice on the next launch. Restarting closes active previews and AirPlay sessions; these are not restored automatically. Selecting the already-saved choice does not prompt again. System Default follows macOS language preferences, including macOS's per-app language selection. Missing translations fall back to English.

Only presentation is translated: app/window/device names, user URLs, codec names, resolutions, protocol identifiers, stored preference keys, option indices, and HLS quality dictionaries retain their upstream values. Known AirPlay backend error messages are translated at the alert boundary; unknown/system-provided errors retain their own descriptions.

Each locale has `Localizable.strings` and `InfoPlist.strings`. When adding a UI string, use `L(@"English source text")`, add matching entries to all six locales, and preserve formatting placeholders. Keep model values untranslated. The language setting stores a code, and existing popup selections store the original numeric index, independent of displayed text. Preference columns and HLS buttons size to fit translations while retaining the existing controls.

## Build

Use upstream's build instructions. The Xcode project includes the localization helper and bundled resources; CMake and `run.sh` copy `.lproj` directories next to the command-line executable. Packaging is still the original `package.sh`.

On this machine, Xcode 27.2 refuses upstream's configured macOS 11 deployment target. The app was verified with a **command-line override only**:

```sh
xcodebuild -project pip.xcodeproj -alltargets -configuration Release build \
  MACOSX_DEPLOYMENT_TARGET=12.3 SYMROOT="$PWD/build" OBJROOT="$PWD/build/obj"
```

The checked-in target stays macOS 11.0. The resulting review app is `build/Release/PIPmini.app`; it is a universal Intel/Apple Silicon build. Testing an override build does not establish runtime compatibility on macOS 11.

## Automated validation

```sh
./scripts/test-localization.sh
./scripts/test-upstream-ui.sh
```

Verified on 2026-12-10:

- Six locales with 126 matching, nonempty keys and matching placeholders; shipped resources match source.
- Explicit language selection, System Default, `zh-TW` matching Traditional Chinese, unsupported-language English fallback, invalid saved-code handling, and a missing-entry English fallback.
- Actual Preferences controls retain original AirPlay scale/quality indices and untranslated model values. Translated labels fit their table columns. The language selection persists and does not change the running session.
- Both app-bundle and command-line resource lookup work.
- Display/window menu construction follows upstream's permission flow with deterministic granted/denied fixtures. A granted fixture produces Display and Window choices; user source names remain unchanged. Permission prompts and the system-settings destination are preserved.
- HLS input controls remain functional and translated, with nonoverlapping buttons; HLS quality model identifiers stay unchanged.
- Automated upstream-diff checks verify that networking/AirPlay implementations, HLS playback, receiver/camera-related source, assets, identity/version metadata, and packaging targets the renamed app. Display/window enumeration and permission logic are identical after removing localization wrappers.
- Xcode builds both architectures. Default CMake and the upstream no-CMake inline build also succeed and copy language resources. CMake was installed in a temporary environment for verification, not added as a project dependency.

The UI test harness substitutes OS permissions/window enumeration and captures modal/menu presentation. It uses `NO_AIRPLAY` for isolation; the production app is built with upstream's full AirPlay targets and sources.

## Runtime smoke checks and remaining coverage

Verified on this Mac:

- App launch, English and Russian Preferences layouts, full AirPlay preferences, language persistence across relaunch, and restoring System Default.
- Russian HLS input labels and buttons.
- Actual HLS video playback from an eight-second generated local test stream, including decoded frames, playback position, duration, and restored playback controls. The test server was bound to loopback and stopped afterward.
- The original localized Screen Recording permission prompt appears when attempting source selection without permission. No macOS permissions were granted or changed by these checks.

Still requires permissions/hardware or other systems:

- Live display/window capture and camera preview; Display/Window menu behavior after a real permission grant and relaunch.
- AirPlay sender/receiver sessions with another device, including pairing/audio. Those backends are unchanged, but compilation and UI checks do not establish device interoperability.
- Runtime execution on Intel hardware and macOS 11.
- Independent fluent-speaker review of the initial translations.

Existing upstream private APIs, experimental AirPlay sender behavior, and SDK/deprecation warnings are unchanged.

## Distinct identity and the Language shortcut

The original app at `/Applications/PiP.app` has no localization bundles. It is a separate application from this build. PIPmini's app menu, About window, Preferences title, default preview title, camera usage description, Screen Recording guidance, and AirPlay receiver name identify **PIPmini**. Localized InfoPlist display names keep that spelling in every language.

The new bundle ID uses its own defaults domain. Existing PiP permissions are not migrated; macOS should display PIPmini as the app requesting access. No system permission is granted by the build or tests.

The automated tests cover the Language shortcut scrolling/focusing its picker, named permission guidance, and the packaged name/bundle identifier. The direct menu item and focused selector were also verified in the running PIPmini app. The source-menu and upstream feature tests remain in place.

## Language restart prompt

Live rebuilding of all app/system-owned UI is not implemented. Existing localized strings remain stable for the current process. The restart prompt uses the current UI language, saves the choice before relaunch, and offers manual quit/reopen guidance if its helper cannot start. The helper receives the exact app path as a separate argument and waits for normal termination before opening the next instance, allowing existing AirPlay cleanup to finish. Command-line builds relaunch the same executable instead.

Behavior tests cover both prompt choices, saved values, unchanged-choice suppression, System Default, localized dialog text, and keeping the old UI language when Later is chosen.

Runtime verification on 2026-12-10 confirmed the localized prompt, Later preserving the current UI, and Restart Now automatically reopening the exact build in the selected language. A second automatic restart restored the original Simplified Chinese choice. Active-preview restoration remains outside scope; the prompt explicitly warns that previews and AirPlay sessions close.
