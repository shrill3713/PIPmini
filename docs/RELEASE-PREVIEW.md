# PIPmini 3.2 — release preview

PIPmini 3.2 is a release packaging update. The rebuilt universal macOS installer is staged for review.

## GitHub About

> A lightweight Mac app that shows another display in a resizable, view-only preview window.

This updates the GitHub repository description; the in-app About panel is unchanged.

## Release

- Repository: [shrill3713/PIPmini](https://github.com/shrill3713/PIPmini)
- Title: **PIPmini 3.2**
- Tag: **v3.2**
- Version: **3.2**, build **24**
- Packaged minimum: **macOS 12.3**
- Architectures: **Intel x86_64 and Apple Silicon arm64**
- Signing: **ad hoc**, without a Developer ID signature
[Review the complete README](../README.md) · [Original published release notes in six languages](release-notes/3.1/RELEASE-NOTES.md)

## Release note for upgrades

If display capture stops working after upgrading, quit PIPmini and open
**System Settings → Privacy & Security → Screen & System Audio Recording**
(**Screen Recording** on older macOS versions).

1. Select the existing **PIPmini** entry and click **−** to remove it.
2. Click **+**, add the updated **PIPmini.app** from **Applications**, and turn on its permission.
3. Reopen PIPmini and select your display again.

Switching the existing entry off and back on does not restore capture.

## Current-build assets

| Asset | Size | Purpose |
| --- | ---: | --- |
| `PIPmini-3.2.dmg` | 1,254,406 bytes | Staged universal macOS installer |
| `PIPmini-3.2.dmg.sha256` | 82 bytes | SHA-256 checksum |

The rebuilt Release app verified as ad hoc on Apple Silicon and Intel. Both
signatures omit the debugger entitlement.

On-device testing with build 23 confirmed that removing and re-adding PIPmini restored display capture after upgrading.
Build 24 (PIPmini 3.2) was also confirmed working on-device.

DMG is the sole installer format for new macOS builds. To install, open the DMG
and drag **PIPmini.app** into **Applications**. The [existing GitHub release](https://github.com/shrill3713/PIPmini/releases/tag/v3.1)
and its original release notes describe the earlier package, based on localization
commit `f6ab526` and upstream commit `5d48a2f`.

SHA-256 for the staged candidate:

```text
6e0b584cec6149cbc6a1a0149514f879eee169762bc60dc70f6794949d6e2759  PIPmini-3.2.dmg
```
