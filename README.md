# PIPmini

PIPmini is the multilingual fork of [amitv87/PiP](https://github.com/amitv87/PiP), based on upstream commit `5d48a2f`. It retains upstream window/display capture, camera previews, AirPlay sender/receiver, HLS streaming, cropping, resizing, opacity, native PiP, and other controls.

The app is named **PIPmini** and uses bundle identifier **org.pipmini.app**. It has its own preferences and macOS permission entries, separate from the original **PiP** app.

## Choose a language

Open **PIPmini → Language…** in the macOS menu bar. This opens Preferences, scrolls to the language selector, and focuses it. Choose System Default, English, Simplified Chinese, Traditional Chinese, Japanese, Korean, or Russian, then choose **Restart Now** in the prompt. **Later** saves the choice for the next launch. Restarting closes active previews and AirPlay sessions.

The same selector is the first row of **PIPmini → Settings…** (Preferences on older macOS). The upstream PiP app does not include this selector; make sure the active app menu says **PIPmini**.

## Build

With Xcode selected as the command-line developer tools:

```sh
xcodebuild -alltargets
open build/Release/PIPmini.app
```

The project retains upstream's macOS 11 deployment target. On newer Xcode versions that reject it, use the command-line override documented in [docs/LOCALIZATION.md](docs/LOCALIZATION.md). Intel and Apple Silicon builds are supported. `run.sh` and CMake retain upstream's command-line build behavior; the no-CMake fallback builds without AirPlay, as upstream does.

Screen Recording and camera access must be granted to **PIPmini** when needed. Grants for the original PiP app belong to that app. AirPlay/HLS behavior and upstream's experimental sender status remain unchanged. Private macOS APIs inherited from upstream may be affected by OS updates.

`package.sh` retains upstream's DMG packaging workflow and targets `PIPmini.app`. Use this fork's build or release artifacts to obtain PIPmini; upstream's downloads and Homebrew cask install PiP.

## Localization and tests

See [docs/LOCALIZATION.md](docs/LOCALIZATION.md) for resources, validation results, and remaining hardware checks.

```sh
./scripts/test-localization.sh
./scripts/test-upstream-ui.sh
```

The upstream MIT license and original copyright notices are retained.
