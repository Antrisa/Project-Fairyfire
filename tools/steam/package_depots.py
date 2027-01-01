"""Package only the release game, pinned runtime libraries and GodotSteam license."""
import argparse
from hashlib import sha256
from pathlib import Path
import stat
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

PLUGIN = Path(__file__).resolve().parents[2] / "addons/godotsteam"
DEPOTS = {
    "Windows": (6044271, "Glimmerjack.exe", "win64",
                "libgodotsteam.windows.template_release.x86_64.dll", "steam_api64.dll"),
    "Linux": (6044272, "Glimmerjack.x86_64", "linux64",
              "libgodotsteam.linux.template_release.x86_64.so", "libsteam_api.so"),
}


def package(system, source, output):
    depot, executable, target, lib, api = DEPOTS[system]
    content = {name: (source/name).read_bytes() for name in [executable, lib, api]}
    binary = content[executable]
    if not binary.startswith(b"MZ" if system == "Windows" else b"\x7fELF") or b"GDPC" not in binary[-80:]:
        raise ValueError("Expected a desktop export with an embedded Godot project")
    for name in [lib, api]:
        if content[name] != (PLUGIN/target/name).read_bytes():
            raise ValueError(f"Unexpected {name}. Reinstall the pinned extension and re-export.")
    content["GodotSteam-LICENSE.txt"] = (PLUGIN/"license.md").read_bytes()
    output.mkdir(parents=True, exist_ok=True)
    archive = output/f"Glimmerjack-{system}-Steam.zip"
    with ZipFile(archive, "w") as zip_out:
        for name, data in content.items():
            info = ZipInfo(name)
            info.create_system = 3
            mode = 0o755 if name == executable else 0o644
            info.external_attr = (stat.S_IFREG | mode) << 16
            zip_out.writestr(info, data, ZIP_DEFLATED, 7)
    with ZipFile(archive) as check:
        if set(check.namelist()) != set(content) or any(check.read(n) != data for n, data in content.items()):
            raise ValueError(f"Depot verification failed: {archive}")
        if ((check.getinfo(executable).external_attr >> 16) & 0o777) != 0o755:
            raise ValueError("Missing executable permission")
    print(depot, archive, sha256(archive.read_bytes()).hexdigest(), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--windows", type=Path, required=True)
    parser.add_argument("--linux", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    package("Windows", args.windows, args.out)
    package("Linux", args.linux, args.out)
