"""Glimmerjack charm slot icons (12 Dec): the middle 56 x 56 of each charm tile (art/arcade/tiles/charm_<id>.png,
Z's art), halved to 28 x 28 for the side panel's charm boxes. Stand-ins until real 28 x 28 icons are drawn."""
import glob, os
from PIL import Image

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
out = os.path.join(root, "art", "arcade", "charm_icons")
os.makedirs(out, exist_ok=True)
for path in sorted(glob.glob(os.path.join(root, "art", "arcade", "tiles", "charm_*.png"))):
    # These two use the playing card symbols at native size.
    if os.path.basename(path) in {"charm_even.png", "charm_odd.png"}:
        continue
    tile = Image.open(path).convert("RGBA")
    icon = tile.crop((31, 1, 87, 57)).resize((28, 28), Image.BOX)
    icon.save(os.path.join(out, os.path.basename(path)[6:]))
