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

`package.sh` retains upstream's DMG packaging workflow and targets `PIPmini.app`. Use this fork's build or release artifacts to obtain PIPmini; upstream's downloads and Homebrew cask install PiP.

## Localization and tests

See [docs/LOCALIZATION.md](LOCALIZATION.md) for resources, validation results, and remaining hardware checks.

```sh
./scripts/test-localization.sh
./scripts/test-upstream-ui.sh
```

The upstream MIT license and original copyright notices are retained.
