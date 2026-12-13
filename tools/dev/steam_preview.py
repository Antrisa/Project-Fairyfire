"""Generate SteamPipe preview scripts for the two Glimmerjack desktop exports.

Run from a checkout with exports in build/windows and build/linux. Nothing
here invokes SteamCMD, changes a release branch or reads credentials.
"""
import argparse
import hashlib
import os
from pathlib import Path
import struct

ROOT = Path(__file__).resolve().parents[2]
WINDOWS = "Glimmerjack.exe"
LINUX = "Glimmerjack.x86_64"


def identifier(value):
    if not value.isascii() or not value.isdecimal() or not 0 < int(value) < 2**32:
        raise argparse.ArgumentTypeError("Use a positive numeric Steam ID")
    return str(int(value))


def validate(path):
    with path.open("rb") as f:
        header = f.read(64)
        if path.name == WINDOWS and header.startswith(b"MZ"):
            f.seek(struct.unpack_from("<I", header, 60)[0])
            valid = f.read(6) == b"PE\0\0\x64\x86"
        else:
            valid = (path.name == LINUX and header.startswith(b"\x7fELF\x02\x01")
                     and header[18:20] == b"\x3e\0")
        if not valid:
            raise ValueError(f"Expected an x86-64 desktop export at {path}")
        # The presets embed the game. Check both ends of the pack before
        # staging an unsigned export, so a bare template cannot pass.
        f.seek(-12, 2)
        size, magic = struct.unpack("<Q4s", f.read(12))
        if magic != b"GDPC" or not 0 < size <= f.tell() - 12:
            raise ValueError(f"Missing embedded Godot pack in {path}")
        f.seek(-12 - size, 2)
        if f.read(4) != magic:
            raise ValueError(f"Invalid Godot pack offset in {path}")
        f.seek(0)
        digest = hashlib.sha256()
        for block in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(block)
    if os.name != "nt" and path.name == LINUX and not os.access(path, os.X_OK):
        raise ValueError(f"Mark the Linux export executable before staging {path}")
    return digest.hexdigest()


def depot_text(depot, relative_path):
    # Explicit filenames prevent a nearby save, other OS or QA file entering a depot.
    return f'''"DepotBuild"
{{
    "DepotID" "{depot}"
    "FileMapping"
    {{
        "LocalPath" "{relative_path}"
        "DepotPath" "."
        "Recursive" "0"
    }}
}}
'''


def stage(app, windows, linux, root):
    if windows == linux:
        raise ValueError("Windows and Linux need distinct depots")
    files = {windows: "windows/" + WINDOWS, linux: "linux/" + LINUX}
    checksums = [f"{validate(root / path)}  {path}" for path in files.values()]
    where = root / "steam-preview"
    where.mkdir(parents=True, exist_ok=True)
    (where / "logs").mkdir(exist_ok=True)
    for depot, path in files.items():
        (where / f"depot_{depot}.vdf").write_text(depot_text(depot, path), encoding="utf-8")
    app_file = where / f"app_{app}_preview.vdf"
    app_file.write_text(f'''"AppBuild"
{{
    "AppID" "{app}"
    "Desc" "Glimmerjack desktop preview"
    "Preview" "1"
    "ContentRoot" ".."
    "BuildOutput" "logs"
    "Depots"
    {{
        "{windows}" "depot_{windows}.vdf"
        "{linux}" "depot_{linux}.vdf"
    }}
}}
''', encoding="utf-8")
    (where / "SHA256SUMS").write_text("\n".join(checksums) + "\n", encoding="utf-8")
    print(f"Local preview scripts created in {where}")
    print(f"SteamCMD preview file {app_file.name}. No upload performed.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", type=identifier, required=True)
    parser.add_argument("--windows-depot", type=identifier, required=True)
    parser.add_argument("--linux-depot", type=identifier, required=True)
    parser.add_argument("--build", type=Path, default=ROOT / "build")
    options = parser.parse_args()
    stage(options.app, options.windows_depot, options.linux_depot, options.build.resolve())
