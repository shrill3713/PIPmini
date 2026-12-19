#!/usr/bin/env python3
"""Check macOS build products for local build paths and certificate identities."""

import argparse
import os
from pathlib import Path
import plistlib
import subprocess
import tempfile

IDENTITY_KEYS = {
    "application-identifier", "com.apple.application-identifier",
    "com.apple.developer.team-identifier", "keychain-access-groups",
}
MACH_O = {bytes.fromhex(value) for value in (
    "feedface", "cefaedfe", "feedfacf", "cffaedfe", "cafebabe", "bebafeca", "cafebabf", "bfbafeca",
)}
CHUNK_SIZE = 1024 * 1024


def check_payload(path, build_paths=()):
    roots = ("/Users/", "/home/", "/var/root/", "/var/folders/",
             str(Path.home()), *map(str, build_paths))
    tokens = (*roots, "Developer ID Application:", "Apple Development:", "Apple Distribution:")
    markers = tuple(token.encode(encoding) for token in tokens if len(token) > 1
                    for encoding in ("utf-8", "utf-16-le", "utf-16-be"))
    overlap = max(map(len, markers)) - 1

    def inspect(label, data):
        if any(marker in data for marker in markers):
            raise ValueError(f"Developer identity or local build path in {label}")

    def scan(file, label):
        if file.is_symlink():
            inspect(label, os.readlink(file).encode())
            return
        with file.open("rb") as stream:
            tail = b""
            while block := stream.read(CHUNK_SIZE):
                data = tail + block
                inspect(label, data)
                tail = data[-overlap:]

    if path.is_dir():
        for file in path.rglob("*"):
            relative = file.relative_to(path)
            inspect("payload filename", os.fsencode(relative))
            if file.name.lower().endswith((".provisionprofile", ".mobileprovision")):
                raise ValueError(f"Provisioning profile in {relative}")
            if file.is_symlink() or file.is_file():
                scan(file, relative)
    else:
        scan(path, path.name)


def _codesign(*arguments):
    return subprocess.run(("codesign", *map(str, arguments)), check=True, capture_output=True)


def check_signature(path, architecture=None, *, release=False):
    arguments = ("--arch", architecture) if architecture else ()
    details = _codesign("-dvv", *arguments, path).stderr.decode()
    lines = details.splitlines()
    if ("Signature=adhoc" not in lines or "TeamIdentifier=not set" not in lines
            or any(line.startswith("Authority=") for line in lines)):
        raise ValueError(f"Expected an ad hoc signature without an Apple team on {path.name}")
    if path.suffix.lower() == ".dmg":
        return
    data = _codesign("-d", "--entitlements", "-", "--xml", *arguments, path).stdout
    entitlements = plistlib.loads(data) if data else {}
    if IDENTITY_KEYS.intersection(entitlements):
        raise ValueError(f"Developer account entitlements on {path.name}")
    if release and entitlements.get("com.apple.security.get-task-allow"):
        raise ValueError(f"Debugger entitlement on release code {path.name} ({architecture})")


def is_macho(path):
    with path.open("rb") as stream:
        magic = stream.read(4)
    if magic not in MACH_O:
        return False
    # A Java class and a fat Mach-O can share the same magic.
    return b"Mach-O" in subprocess.check_output(("file", "-b", path))


def check_app(app, build_paths=(), *, release=False):
    subprocess.run(("codesign", "--verify", "--deep", "--strict", "--all-architectures", app), check=True)
    check_payload(app, build_paths)
    for file in app.rglob("*"):
        if file.is_symlink() or not file.is_file() or not is_macho(file):
            continue
        architectures = subprocess.check_output(("lipo", "-archs", file), text=True).split()
        for architecture in architectures:
            check_signature(file, architecture, release=release)


def check_dmg_payload(image, build_paths=()):
    check_payload(image, build_paths)
    with tempfile.TemporaryDirectory(prefix="macos-privacy-") as directory:
        expanded = Path(directory) / "expanded.cdr"
        subprocess.run(("hdiutil", "convert", "-quiet", image, "-format", "UDTO", "-o", expanded), check=True)
        check_payload(expanded, build_paths)


def check_dmg(image, build_paths=()):
    subprocess.run(("codesign", "--verify", "--strict", image), check=True)
    check_signature(image)
    subprocess.run(("hdiutil", "verify", "-quiet", image), check=True)
    check_dmg_payload(image, build_paths)
    with tempfile.TemporaryDirectory(prefix="macos-privacy-") as directory:
        mount = Path(directory) / "mount"
        mount.mkdir()
        subprocess.run(("hdiutil", "attach", "-quiet", "-readonly", "-nobrowse", "-noautoopen",
                        "-mountpoint", mount, image), check=True)
        try:
            apps = list(mount.glob("*.app"))
            if not apps:
                raise ValueError("No app in the DMG")
            for app in apps:
                check_app(app, build_paths, release=True)
        finally:
            subprocess.run(("hdiutil", "detach", "-quiet", mount), check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("artifact", type=Path)
    parser.add_argument("--build-path", type=Path, action="append", default=[])
    parser.add_argument("--xcode-payload", action="store_true", help="Check the app before Xcode signs it")
    args = parser.parse_args()
    if args.xcode_payload:
        check_payload(args.artifact, args.build_path)
    elif args.artifact.suffix.lower() == ".dmg":
        check_dmg(args.artifact, args.build_path)
    elif args.artifact.suffix.lower() == ".app":
        check_app(args.artifact, args.build_path)
    else:
        check_payload(args.artifact, args.build_path)
        check_signature(args.artifact)
