"""Stage only the two desktop targets from the pinned Godot Asset Library release."""
import argparse
from hashlib import sha256
from pathlib import Path
from urllib.request import Request, urlopen
from zipfile import ZipFile
from io import BytesIO

# https://godotengine.org/asset-library/asset/2445 · 4.24 (Steamworks SDK 1.65)
URL = "https://codeberg.org/godotsteam/godotsteam/archive/363010b702c34a454178c80ead87f45127608460.zip"
DIGEST = "d21d7b7a85afedf3cc3294d27bdaf0748c1e70c50f443de4926dc5af04679d8c"
ROOT = Path(__file__).resolve().parents[2]


def install(target, archive=None):
    if archive:
        data = archive.read_bytes()
    else:
        request = Request(URL, headers={"User-Agent": "Glimmerjack-build"})
        with urlopen(request, timeout=180) as download:
            data = download.read()
    if sha256(data).hexdigest() != DIGEST:
        raise ValueError("GodotSteam archive does not match the pinned 4.24 asset")
    plugin = target / "addons/godotsteam"
    if not (target / "project.godot").is_file():
        raise ValueError("Expected a Godot project")
    base = "godotsteam/addons/godotsteam/"
    with ZipFile(BytesIO(data)) as z:
        for info in z.infolist():
            if info.is_dir() or not info.filename.startswith(base):
                continue
            name = info.filename[len(base):]
            if not (name.startswith(("win64/", "linux64/")) or name in ("license.md", "godotsteam.gdextension")):
                continue
            content = z.read(info)
            if name.endswith(".gdextension"):
                lines = content.decode("utf8").splitlines()
                content = ("\n".join(line for line in lines if not line or line.startswith(("[","entry_symbol","compatibility_minimum")) or
                       (line.startswith(("windows.","linux.")) and "x86_64" in line)) + "\n").encode("utf8")
            path = plugin/name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(content)
    print("GodotSteam 4.24 x86_64 staged at", plugin)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--archive", type=Path, help="Use an already downloaded, pinned archive")
    parser.add_argument("--project", type=Path, default=ROOT)
    args = parser.parse_args()
    install(args.project, args.archive)
