# Build PIPmini

PIPmini uses bundle identifier **org.pipmini.app**, with preferences and macOS permissions separate from the original PiP app.

## Build

With Xcode selected as the command-line developer tools:

```sh
xcodebuild -alltargets
open build/Release/PIPmini.app
```

The project retains upstream's macOS 11 deployment target. On newer Xcode versions that reject it, use the command-line override documented in [docs/LOCALIZATION.md](LOCALIZATION.md). Intel and Apple Silicon builds are supported. `run.sh` and CMake retain upstream's command-line build behavior; the no-CMake fallback builds without AirPlay, as upstream does.

Screen Recording and camera access must be granted to **PIPmini** when needed. Grants for the original PiP app belong to that app. AirPlay/HLS behavior and upstream's experimental sender status remain unchanged. Private macOS APIs inherited from upstream may be affected by OS updates.

`bash package.sh` builds and verifies a universal macOS 12.3+ DMG in `build/` using Xcode and macOS tools. The DMG is the sole installer for new macOS releases, previews, and test downloads. GitHub's automatic source archives are separate from the installer. Upstream's downloads and Homebrew cask install PiP.

## macOS build privacy policy

All macOS builds, including Debug and Release, must exclude developer-identifying information and build-machine paths. Apply this to the app, nested code, DMG contents, bundled files, metadata, debug information, and app diagnostics. Exclude personal signing identities, developer account and team identifiers, build-machine usernames, and absolute source, Xcode project, or build output paths. Keep build provenance and symbols in private records outside the app and DMG.

Use ad hoc signing for direct-download DMGs, the app, and any nested code. Before publishing, inspect the finished DMG for developer identity and build paths, then verify installation and first launch on a separate Mac using Apple's per-app **Open Anyway** flow where permitted. Confirm that Screen Recording and camera permissions work with the installed app.

The Release app disables Xcode's automatic injection of base entitlements. The DMG verifier rejects `com.apple.security.get-task-allow` when enabled in any architecture of the packaged code.

## Localization and tests

See [docs/LOCALIZATION.md](LOCALIZATION.md) for resources, validation results, and remaining hardware checks.

```sh
./scripts/test-localization.sh
./scripts/test-upstream-ui.sh
```

The upstream MIT license and original copyright notices are retained.
