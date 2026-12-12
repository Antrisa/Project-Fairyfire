"""Stand-in card faces for The Gloaming Table (9 Dec 2026; Zachary: "art needs some work": the playing cards).
One sheet, art/arcade/cards.png, of 30 x 42 cells, 13 across:
  rows 0-3   the four courts (Spring, Summer, Autumn, Winter), ace to king, on ivory
  rows 4-7   the same as shadow cards (they count minus): dark paper, pale ink, a minus before the rank
  row 8      0 the card back, 1 a blank ivory card, 2 a blank shadow card, 3 a gilt frame (laid over a gilded card)
Each face: the rank and a small court mark top left, the mark again bottom right, and in the middle the court's
mark (number cards), a larger one in a frame (the ace), or one of the Folk: a knave, a queen, a king.
Paper is lit from the top left. Straight edges only: no circles.
scripts/arcade_cards.gd draws from the sheet, and falls back to its plain drawn cards if the file is missing.
Finished art (the ChatGPT handoff, tools/dev/gloaming_handoff.py import) goes in art/arcade/card_parts/ and is used
in place of the drawn stand-ins: mark_<0-3>.png (a court's mark, transparent ground), folk_<11-13>_<0-3>.png (knave,
queen, king of each court, transparent ground), back.png (30 x 42). The ranks and the paper stay this script's.
Run: python3 -I tools/dev/gloaming_card_art.py art/arcade/cards.png [preview.png]"""
import os, sys
from PIL import Image, ImageDraw
PARTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "arcade", "card_parts")


def part(name):
    path = os.path.join(PARTS, name + ".png")
    return Image.open(path).convert("RGBA") if os.path.exists(path) else None


def fit(im, w, h, shadow=False):
    """A drawn part shrunk to fit w x h (kept in proportion, hard-edged); shadow cards get it paler."""
    box = im.getbbox()
    if box:
        im = im.crop(box)
    k = min(w / im.width, h / im.height)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    a = im.split()[3].point(lambda v: 255 if v > 120 else 0)
    if shadow:
        im = Image.blend(im.convert("RGB"), Image.new("RGB", im.size, (226, 216, 240)), 0.4).convert("RGBA")
    im.putalpha(a)
    return im


def stamp(card, im, cx, cy):
    card.alpha_composite(im, (round(cx - im.width / 2.0), round(cy - im.height / 2.0)))
CW, CH = 30, 42


def hexc(c):
    c = c.lstrip("#"); return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16))


def mix(a, b, t):
    a, b = hexc(a) if isinstance(a, str) else a, hexc(b) if isinstance(b, str) else b
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


INKS = ["#3f8a4a", "#c7742a", "#a4472f", "#3f6fa8"]
GOLD, GOLD_LT, GOLD_DK = "#d8aa3f", "#fff3c0", "#9a7424"
FONT = {  # 5 x 7
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
    "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
    "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
    "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
    "7": ["11111", "00001", "00010", "00100", "00100", "01000", "01000"],
    "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
    "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
    "1": ["010", "110", "010", "010", "010", "010", "111"],
    "0": ["0110", "1001", "1001", "1001", "1001", "1001", "0110"],
    "J": ["00111", "00010", "00010", "00010", "00010", "10010", "01100"],
    "Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "-": ["000", "000", "000", "111", "000", "000", "000"],
}
RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]


def text(d, x, y, s, col):
    for ch in s:
        g = FONT[ch]
        for r, row in enumerate(g):
            for c, bit in enumerate(row):
                if bit == "1":
                    d.point((x + c, y + r), fill=col)
        x += len(g[0]) + 1
    return x


def paper(shadow):
    """The blank card: cut corners, a lit top and left edge, a shaded bottom and right, a faint grain."""
    im = Image.new("RGBA", (CW, CH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    base, hi, lo = ("#2a2238", "#3d3354", "#1b1528") if shadow else ("#f2efe7", "#fffdf7", "#d6cfbd")
    shape = [(3, 0), (CW - 4, 0), (CW - 1, 3), (CW - 1, CH - 4), (CW - 4, CH - 1), (3, CH - 1), (0, CH - 4), (0, 3)]
    d.polygon(shape, fill=hexc(base))
    d.line([(3, 0), (CW - 4, 0)], fill=hexc(hi)); d.line([(0, 3), (0, CH - 4)], fill=hexc(hi)); d.line([(0, 3), (3, 0)], fill=hexc(hi))
    d.line([(3, CH - 1), (CW - 4, CH - 1)], fill=hexc(lo)); d.line([(CW - 1, 3), (CW - 1, CH - 4)], fill=hexc(lo)); d.line([(CW - 4, CH - 1), (CW - 1, CH - 4)], fill=hexc(lo))
    for x, y in [(7, 30), (22, 9), (12, 37), (25, 22), (5, 22)]:            # grain
        d.point((x, y), fill=mix(base, lo, 0.5))
    return im


def mark(d, s, cx, cy, k, ink, shadow):
    """A court's mark, k pixels from its middle to its tip: lit on its left half, shaded on its right."""
    lt, dk = mix(ink, "#ffffff", 0.3), mix(ink, "#150f24", 0.3)
    ink = hexc(ink)
    def P(pts, col): d.polygon([(cx + x * k / 6.0, cy + y * k / 6.0) for x, y in pts], fill=col)
    if s == 0:        # Spring: a new leaf on its stem
        P([(0, -6), (4, -2), (4, 2), (0, 6), (-4, 2), (-4, -2)], ink)
        P([(0, -6), (0, 6), (-4, 2), (-4, -2)], lt)
        if k >= 5:
            d.line([(cx, cy - k + 2), (cx, cy + k)], fill=dk)
            d.line([(cx, cy + 1), (cx + k // 3, cy - 1)], fill=dk); d.line([(cx, cy + 1), (cx - k // 3, cy - 1)], fill=mix(ink, "#150f24", 0.15))
    elif s == 1:      # Summer: a sun, two squares crossed
        P([(0, -6), (1.6, -1.6), (6, 0), (1.6, 1.6), (0, 6), (-1.6, 1.6), (-6, 0), (-1.6, -1.6)], ink)
        P([(-4, -4), (0, -2.4), (4, -4), (2.4, 0), (4, 4), (0, 2.4), (-4, 4), (-2.4, 0)], ink)
        P([(0, -6), (0, 0), (-6, 0), (-1.6, -1.6)], lt); P([(-4, -4), (0, -2.4), (-2.4, 0)], lt)
        if k >= 5:
            P([(0, -2.2), (2.2, 0), (0, 2.2), (-2.2, 0)], hexc(GOLD_LT) if not shadow else lt)
    elif s == 2:      # Autumn: a three-pointed leaf, turning
        P([(0, -6), (2, -2), (6, -3), (3, 1), (5, 5), (0, 3), (-5, 5), (-3, 1), (-6, -3), (-2, -2)], ink)
        P([(0, -6), (0, 3), (-5, 5), (-3, 1), (-6, -3), (-2, -2)], lt)
        if k >= 5:
            d.line([(cx, cy - k + 2), (cx, cy + k)], fill=dk)
    else:             # Winter: an ice crystal
        P([(-3, -6), (3, -6), (6, 0), (3, 6), (-3, 6), (-6, 0)], ink)
        P([(-3, -6), (0, -6), (0, 6), (-3, 6), (-6, 0)], lt)
        if k >= 5:
            P([(-1.5, -3), (1.5, -3), (3, 0), (1.5, 3), (-1.5, 3), (-3, 0)], mix(ink, "#ffffff", 0.6))
            d.line([(cx, cy - k + 1), (cx, cy + k - 1)], fill=dk)


def folk(d, rank, cx, cy, ink, shadow):
    """A knave (11), a queen (12) or a king (13) of the Folk: head and shoulders, in the court's colour."""
    lt, dk = mix(ink, "#ffffff", 0.3), mix(ink, "#150f24", 0.35)
    skin, skin_dk = ("#cdbfe0", "#a898c4") if shadow else ("#f1dccb", "#d9bca9")
    hair = {11: "#6a4a2a", 12: "#d8cdf0", 13: "#eef4ff"}[rank]
    ink = hexc(ink)
    def P(pts, col): d.polygon([(cx + x, cy + y) for x, y in pts], fill=hexc(col) if isinstance(col, str) else col)
    def R(x0, y0, x1, y1, col): d.rectangle([cx + x0, cy + y0, cx + x1, cy + y1], fill=hexc(col) if isinstance(col, str) else col)
    P([(-8, 11), (-6, 5), (-2, 3), (2, 3), (6, 5), (8, 11)], ink)                # shoulders (inside the frame: 8 either side)
    P([(-8, 11), (-6, 5), (-2, 3), (0, 3), (-3, 11)], lt)
    P([(4, 4), (6, 5), (8, 11), (4, 11)], dk)
    P([(-2, 3), (0, 6), (2, 3)], GOLD)                                            # a collar
    if rank == 12:                                                                # the queen's hair falls past her shoulders
        P([(-5, -6), (5, -6), (6, 6), (3, 8), (-3, 8), (-6, 6)], hair)
        P([(3, -6), (5, -6), (6, 6), (3, 8)], mix(hair, "#150f24", 0.25))
    P([(-5, -2), (-8, -4), (-4, 1)], skin); P([(5, -2), (8, -4), (4, 1)], skin_dk)      # long ears
    P([(-4, -5), (4, -5), (5, -1), (3, 3), (0, 5), (-3, 3), (-5, -1)], skin)              # the face
    P([(3, -1), (5, -1), (3, 3), (0, 5), (1, 2)], skin_dk)
    R(-3, -2, -2, -1, "#150f24"); R(2, -2, 3, -1, "#150f24")
    if rank == 11:      # a cap and a feather
        P([(-5, -5), (-4, -8), (3, -9), (5, -5)], ink); P([(-5, -5), (-4, -8), (0, -8), (-1, -5)], lt)
        P([(3, -8), (7, -12), (8, -10), (5, -6)], GOLD_LT); d.line([(cx + 4, cy - 7), (cx + 7, cy - 11)], fill=hexc(GOLD))
        P([(-5, -5), (-4, -3), (-3, -5)], hair); P([(5, -5), (4, -3), (3, -5)], hair)
    elif rank == 12:    # a tiara
        P([(-5, -4), (-4, -7), (4, -7), (5, -4)], hair)
        P([(-4, -6), (-4, -9), (-2, -7), (0, -11), (2, -7), (4, -9), (4, -6)], GOLD)
        d.point((cx, cy - 8), fill=ink); d.point((cx - 3, cy - 7), fill=hexc(GOLD_LT))
    else:               # a tall crown and a beard
        P([(-5, -4), (-4, -7), (4, -7), (5, -4)], hair)
        P([(-5, -6), (-5, -11), (-3, -8), (-1, -12), (1, -12), (3, -8), (5, -11), (5, -6)], GOLD)
        P([(-5, -6), (-5, -11), (-3, -8), (-1, -12), (-1, -6)], GOLD_LT)
        R(-1, -9, 0, -8, ink)
        P([(-4, 1), (4, 1), (3, 5), (0, 8), (-3, 5)], hair); P([(1, 1), (4, 1), (3, 5), (0, 8)], mix(hair, "#150f24", 0.2))
        R(-1, 2, 1, 2, skin_dk)


# ---------------------------------------------------------------- double-ended courts (10 Dec)
# Zachary, 10 Dec, of the Fae-and-Fool title card: "i think we should have a design simmler to that for all the face
# cards at least. somthing different for each suit so its still obv which suit it is". Each knave, queen and king is
# printed like a real court card: the figure twice, the second turned upside down, split on a gold slant, the rank
# and mark in two corners on the card's own paper (the picture notched round them). Each court has its own sky,
# hair, robe trim and headdress, and holds its mark up by its shoulder:
#   Spring  pale green sky with blossom; chestnut hair; blossom trim; leaf sprig, leaf tiara, crown of leaves
#   Summer  gold sky with sun rays; golden hair; gold trim; sun badge, sun tiara, crown of rays
#   Autumn  rust sky with falling leaves; auburn hair; brown fur trim; turning leaf, garnet tiara, antler crown
#   Winter  ice-blue sky with snow; silver hair; ermine trim; snowflake, ice tiara, crown of icicles
COURT_LOOK = [
    {"sky": ("#d9efc8", "#a8d69a"), "fleck": "#f3b8d0", "hair": "#7a4a2a", "trim": "#f3b8d0", "trim_dk": "#c27896", "gem": "#3f8a4a", "crown": "#4e9c56", "crown_lt": "#8fd08a"},
    {"sky": ("#ffe8a0", "#f5b85a"), "fleck": "#fff6d0", "hair": "#e8c050", "trim": "#e0b546", "trim_dk": "#94691e", "gem": "#c7742a", "crown": "#e0b546", "crown_lt": "#fff0b0"},
    {"sky": ("#f0b888", "#c8704a"), "fleck": "#8a3a22", "hair": "#a0402a", "trim": "#8a5a3a", "trim_dk": "#5a3622", "gem": "#a4472f", "crown": "#7a5236", "crown_lt": "#b08060"},
    {"sky": ("#e0ecfa", "#9cbce4"), "fleck": "#ffffff", "hair": "#e8eef8", "trim": "#f8f8f4", "trim_dk": "#b8c0d0", "gem": "#3f6fa8", "crown": "#bfe0f8", "crown_lt": "#ffffff"},
]
INKD = (28, 18, 48, 255)


def _outline(layer):
    px = layer.load(); w, h = layer.size
    edge = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] > 0:
                        edge.append((x, y)); break
    for q in edge:
        px[q] = INKD


def _painted(name, shadow):
    """A painted court half from the ChatGPT handoff (art/arcade/card_parts/<name>.png, 24 x 20), dimmed for shadow."""
    im = part(name)
    if im is None:
        return None
    im = im.resize((24, 20), Image.NEAREST)
    if shadow:
        px = im.load()
        for y in range(20):
            for x in range(24):
                r_, g_, b_, a_ = px[x, y]
                px[x, y] = (int(r_ * 0.5 + 30), int(g_ * 0.42 + 20), int(b_ * 0.5 + 52), a_)
    return im


def _half(rank, suit, shadow):
    """One end of a court card: 24 x 20, the figure from the chest up."""
    got = _painted("court_top_%d_%d" % (rank, suit), shadow)
    if got is not None:
        return got
    L = COURT_LOOK[suit]
    ink = INKS[suit]
    hw, hh = 24, 20
    bg = Image.new("RGBA", (hw, hh), (0, 0, 0, 255)); d = ImageDraw.Draw(bg)
    for y in range(hh):
        d.line([(0, y), (hw, y)], fill=mix(L["sky"][0], L["sky"][1], y / (hh - 1)) + (255,))
    if suit == 1:                                        # sun rays from the top right
        for k in range(4):
            d.line([(hw, 0), (hw - 26, 4 + k * 6)], fill=mix(L["sky"][0], "#ffffff", 0.45) + (255,))
    for i, (x, y) in enumerate([(2, 3), (20, 2), (4, 12), (21, 11), (1, 17), (22, 17), (6, 1)]):
        if suit == 2:
            d.point((x, y), fill=hexc(L["fleck"]) + (255,)); d.point((x + 1, y + 1), fill=hexc(L["fleck"]) + (255,))
        elif suit == 0:
            d.point((x, y), fill=hexc(L["fleck"]) + (255,)); d.point((x + 1, y), fill=hexc("#ffffff") + (255,))
        else:
            d.point((x, y), fill=hexc(L["fleck"]) + (255,))
    fig = Image.new("RGBA", (hw, hh), (0, 0, 0, 0)); f = ImageDraw.Draw(fig)
    def C(c): return (hexc(c) if isinstance(c, str) else tuple(c[:3])) + (255,)
    robe, robe_lt, robe_dk = C(ink), C(mix(ink, "#ffffff", 0.3)), C(mix(ink, "#150f24", 0.35))
    skin, skin_dk = C("#f4e0cc"), C("#d8b8a0")
    hair, hair_dk = C(L["hair"]), C(mix(L["hair"], "#150f24", 0.3))
    cx = 12
    # hair behind (the queen's long; the others a little at the nape)
    if rank == 12:
        f.polygon([(cx - 6, 4), (cx + 5, 4), (cx + 6, 16), (cx - 7, 16)], fill=hair)
    # robe and shoulders
    f.polygon([(2, hh), (4, 15), (cx - 3, 13), (cx + 3, 13), (hw - 4, 15), (hw - 2, hh)], fill=robe)
    f.polygon([(2, hh), (4, 15), (cx - 3, 13), (cx - 1, 13), (6, hh)], fill=robe_lt)
    f.polygon([(cx + 5, 14), (hw - 4, 15), (hw - 2, hh), (cx + 7, hh)], fill=robe_dk)
    # the trim: a collar across the shoulders (ermine dots for Winter)
    f.polygon([(4, 15), (cx - 3, 13), (cx + 3, 13), (hw - 4, 15), (hw - 4, 16), (cx + 3, 15), (cx - 3, 15), (4, 16)], fill=C(L["trim"]))
    if suit == 3:
        for x in (6, 10, 14, 18):
            f.point((x, 15), fill=INKD)
    # neck, ears, face
    f.rectangle([cx - 1, 11, cx + 1, 13], fill=skin_dk)
    f.polygon([(cx - 4, 7), (cx - 7, 5), (cx - 4, 9)], fill=skin)
    f.polygon([(cx + 4, 7), (cx + 7, 5), (cx + 4, 9)], fill=skin_dk)
    f.polygon([(cx - 4, 4), (cx + 4, 4), (cx + 4, 9), (cx + 2, 11), (cx - 2, 11), (cx - 4, 9)], fill=skin)
    f.polygon([(cx + 2, 5), (cx + 4, 5), (cx + 4, 9), (cx + 2, 11)], fill=skin_dk)
    # fringe
    f.polygon([(cx - 4, 4), (cx + 4, 4), (cx + 4, 6), (cx + 1, 5), (cx - 2, 6), (cx - 4, 6)], fill=hair)
    # eyes, mouth, cheeks
    f.point((cx - 2, 7), fill=INKD); f.point((cx + 2, 7), fill=INKD)
    f.point((cx - 3, 9), fill=C("#e89a9a")); f.point((cx + 3, 9), fill=C("#e89a9a"))
    if rank == 13:                                     # the king's beard
        f.polygon([(cx - 4, 8), (cx + 4, 8), (cx + 3, 12), (cx, 14), (cx - 3, 12)], fill=hair)
        f.polygon([(cx + 1, 8), (cx + 4, 8), (cx + 3, 12), (cx, 14)], fill=hair_dk)
        f.line([(cx - 1, 10), (cx + 1, 10)], fill=C("#8e3a3a"))
    else:
        f.line([(cx - 1, 10), (cx + 1, 10)], fill=C("#a04a5a"))
    gold, gold_lt = C(GOLD), C(GOLD_LT)
    cr, cr_lt = C(L["crown"]), C(L["crown_lt"])
    if rank == 11:                                     # a cap, and the court's badge on it
        f.polygon([(cx - 5, 5), (cx - 4, 2), (cx + 4, 1), (cx + 6, 4), (cx + 5, 5)], fill=robe)
        f.polygon([(cx - 5, 5), (cx - 4, 2), (cx, 1), (cx - 1, 5)], fill=robe_lt)
        if suit == 0:
            f.polygon([(cx + 4, 2), (cx + 8, -2), (cx + 7, 2)], fill=C("#8fd08a"))
        elif suit == 1:
            f.polygon([(cx + 4, 1), (cx + 6, 3), (cx + 4, 5), (cx + 2, 3)], fill=gold)
        elif suit == 2:
            f.polygon([(cx + 4, 2), (cx + 8, -1), (cx + 9, 3), (cx + 6, 4)], fill=C("#d0602a"))
        else:
            f.line([(cx + 5, 0), (cx + 5, 4)], fill=C("#ffffff")); f.line([(cx + 3, 2), (cx + 7, 2)], fill=C("#ffffff"))
    elif rank == 12:                                   # a tiara with the court's stone
        f.polygon([(cx - 4, 4), (cx - 4, 2), (cx - 2, 3), (cx, 0), (cx + 2, 3), (cx + 4, 2), (cx + 4, 4)], fill=gold)
        f.point((cx, 2), fill=C(L["gem"])); f.point((cx - 1, 2), fill=C(L["gem"]))
        f.point((cx - 2, 3), fill=gold_lt)
    else:                                              # the king's crown, in the court's own make
        f.rectangle([cx - 5, 2, cx + 5, 4], fill=gold)
        f.line([(cx - 5, 2), (cx + 5, 2)], fill=gold_lt)
        if suit == 0:                                  # leaves
            for x in (cx - 5, cx - 1, cx + 3):
                f.polygon([(x, 2), (x + 1, -2), (x + 2, 2)], fill=cr); f.point((x + 1, -1), fill=cr_lt)
        elif suit == 1:                                # rays
            for x in (cx - 5, cx - 2, cx + 1, cx + 4):
                f.line([(x + 1, 1), (x + (0 if x < cx else 2), -2)], fill=gold)
        elif suit == 2:                                # antlers
            f.line([(cx - 4, 1), (cx - 7, -2)], fill=cr); f.line([(cx - 6, -1), (cx - 6, -3)], fill=cr)
            f.line([(cx + 4, 1), (cx + 7, -2)], fill=cr); f.line([(cx + 6, -1), (cx + 6, -3)], fill=cr)
        else:                                          # icicles
            for x in (cx - 4, cx, cx + 4):
                f.polygon([(x - 1, 2), (x, -3), (x + 1, 2)], fill=cr); f.point((x, -1), fill=cr_lt)
        f.point((cx, 3), fill=C(L["gem"]))
    _outline(fig)
    bg.alpha_composite(fig)
    # the court's mark, held up by the shoulder
    md = ImageDraw.Draw(bg)
    mark(md, suit, hw - 4, 5, 2, ink if isinstance(ink, str) else "#%02x%02x%02x" % ink, False)
    if shadow:                                         # shadow courts: the same picture, dusk-dim and violet
        px = bg.load()
        for y in range(hh):
            for x in range(hw):
                r_, g_, b_, a_ = px[x, y]
                px[x, y] = (int(r_ * 0.5 + 30), int(g_ * 0.42 + 20), int(b_ * 0.5 + 52), a_)
    return bg


def _other(rank, suit, shadow):
    """The card's other end (10 Dec; Zachary: "they should all have a fae/fool or something along those lines, two
    faces"): under the knave a Fool, under the queen a Witch, under the king a Goblin, in the same court's colours,
    on a dusk-dark sky."""
    got = _painted("court_bottom_%d_%d" % (rank, suit), shadow)
    if got is not None:
        return got
    L = COURT_LOOK[suit]
    ink = INKS[suit]
    hw, hh = 24, 20
    bg = Image.new("RGBA", (hw, hh), (0, 0, 0, 255)); d = ImageDraw.Draw(bg)
    for y in range(hh):
        d.line([(0, y), (hw, y)], fill=mix(mix(L["sky"][0], "#2a1838", 0.55), mix(L["sky"][1], "#1a1028", 0.6), y / (hh - 1)) + (255,))
    for gx in range(-hh, hw + hh, 6):                    # a faint harlequin lattice
        d.line([(gx, 0), (gx + hh, hh)], fill=mix(L["sky"][1], "#2a1838", 0.4) + (255,))
    fig = Image.new("RGBA", (hw, hh), (0, 0, 0, 0)); f = ImageDraw.Draw(fig)
    def C(c): return (hexc(c) if isinstance(c, str) else tuple(c[:3])) + (255,)
    robe, robe_dk = C(ink), C(mix(ink, "#150f24", 0.35))
    trim = C(L["trim"])
    gold, gold_lt = C(GOLD), C(GOLD_LT)
    cx = 12
    if rank == 11:      # the Fool: a three-pointed cap with bells, a ruff, motley, a grin
        skin, skin_dk = C("#f4d0b0"), C("#d4a888")
        f.polygon([(2, hh), (4, 15), (cx, 13), (cx, hh)], fill=robe)
        f.polygon([(cx, 13), (hw - 4, 15), (hw - 2, hh), (cx, hh)], fill=trim)
        f.rectangle([cx - 1, 11, cx + 1, 13], fill=skin_dk)
        f.polygon([(cx - 5, 5), (cx + 5, 5), (cx + 5, 9), (cx + 3, 12), (cx - 3, 12), (cx - 5, 9)], fill=skin)
        f.polygon([(cx + 3, 6), (cx + 5, 6), (cx + 5, 9), (cx + 3, 12)], fill=skin_dk)
        f.polygon([(cx - 5, 5), (cx + 5, 5), (cx + 5, 3), (cx - 5, 3)], fill=trim)
        f.polygon([(cx - 5, 4), (cx - 3, 1), (cx - 8, -1), (cx - 10, 3)], fill=robe)          # floppy points
        f.polygon([(cx - 1, 3), (cx, -2), (cx + 1, 3)], fill=trim)
        f.polygon([(cx + 5, 4), (cx + 3, 1), (cx + 8, -1), (cx + 10, 3)], fill=robe)
        for x, y in ((cx - 10, 3), (cx, -1), (cx + 10, 3)):
            f.point((x, y), fill=gold); f.point((x, y + 1), fill=gold_lt)
        f.line([(cx - 3, 7), (cx - 2, 6), (cx - 1, 7)], fill=INKD); f.line([(cx + 1, 7), (cx + 2, 6), (cx + 3, 7)], fill=INKD)
        f.polygon([(cx - 2, 9), (cx + 2, 9), (cx + 1, 11), (cx - 1, 11)], fill=C("#5a1424"))
        f.line([(cx - 1, 9), (cx + 1, 9)], fill=C("#ffffff"))
        f.point((cx - 4, 9), fill=C("#e4746a")); f.point((cx + 4, 9), fill=C("#e4746a"))
        for i in range(7):                               # the ruff
            f.point((cx - 6 + i * 2, 13 + (i % 2)), fill=C("#f5f0e6")); f.point((cx - 5 + i * 2, 13), fill=C("#f5f0e6"))
    elif rank == 12:    # the Witch: a tall bent hat in the court's colour, green skin, a hooked nose, a sly grin
        skin, skin_dk = C("#b8d49a"), C("#8aaa70")
        hair = C("#2a2238")
        f.polygon([(cx - 6, 5), (cx + 6, 5), (cx + 7, 16), (cx - 7, 16)], fill=hair)       # long dark hair
        f.polygon([(2, hh), (4, 15), (cx - 3, 13), (cx + 3, 13), (hw - 4, 15), (hw - 2, hh)], fill=C("#2e2446"))
        f.polygon([(cx - 3, 13), (cx + 3, 13), (cx, 17)], fill=trim)                   # a brooch at the throat
        f.rectangle([cx - 1, 11, cx + 1, 13], fill=skin_dk)
        f.polygon([(cx - 4, 5), (cx + 4, 5), (cx + 4, 9), (cx + 2, 12), (cx - 2, 12), (cx - 4, 9)], fill=skin)
        f.polygon([(cx + 2, 6), (cx + 4, 6), (cx + 4, 9), (cx + 2, 12)], fill=skin_dk)
        f.polygon([(cx, 7), (cx + 3, 9), (cx + 1, 9)], fill=skin_dk)                   # the nose
        f.point((cx - 2, 7), fill=C("#f0d040")); f.point((cx + 2, 7), fill=C("#f0d040"))    # yellow eyes
        f.line([(cx - 2, 10), (cx + 2, 11)], fill=C("#3a1424")); f.point((cx, 11), fill=C("#ffffff"))
        f.polygon([(cx - 9, 5), (cx + 9, 5), (cx + 6, 3), (cx - 6, 3)], fill=robe)          # brim
        f.polygon([(cx - 4, 3), (cx + 4, 3), (cx + 2, -1), (cx + 6, -3), (cx, -2), (cx - 2, -1)], fill=robe)
        f.line([(cx - 4, 3), (cx + 4, 3)], fill=gold)
        f.point((cx + 6, -3), fill=trim)
    else:               # the Goblin: olive skin, ears out to the edges, a toothy grin, a crown of sticks
        skin, skin_dk = C("#8fa860"), C("#6a8040")
        f.polygon([(2, hh), (4, 15), (cx - 3, 13), (cx + 3, 13), (hw - 4, 15), (hw - 2, hh)], fill=C("#6a4a30"))
        f.polygon([(4, 15), (cx - 3, 13), (cx + 3, 13), (hw - 4, 15), (hw - 4, 16), (4, 16)], fill=trim)
        f.rectangle([cx - 2, 11, cx + 2, 13], fill=skin_dk)
        f.polygon([(cx - 4, 7), (cx - 11, 4), (cx - 9, 7), (cx - 4, 10)], fill=skin)      # big ears
        f.polygon([(cx + 4, 7), (cx + 11, 4), (cx + 9, 7), (cx + 4, 10)], fill=skin_dk)
        f.polygon([(cx - 5, 4), (cx + 5, 4), (cx + 6, 8), (cx + 3, 12), (cx - 3, 12), (cx - 6, 8)], fill=skin)
        f.polygon([(cx + 3, 5), (cx + 5, 4), (cx + 6, 8), (cx + 3, 12)], fill=skin_dk)
        f.rectangle([cx - 3, 6, cx - 2, 7], fill=C("#f0d040")); f.rectangle([cx + 2, 6, cx + 3, 7], fill=C("#f0d040"))
        f.point((cx - 2, 7), fill=INKD); f.point((cx + 2, 7), fill=INKD)
        f.polygon([(cx - 3, 9), (cx + 3, 9), (cx + 2, 11), (cx - 2, 11)], fill=C("#3a1424"))
        for x in (cx - 2, cx, cx + 2):
            f.point((x, 9), fill=C("#fff6e0"))
        f.point((cx - 1, 11), fill=C("#fff6e0"))
        cr = C(L["crown"])
        for x in (cx - 4, cx - 1, cx + 2, cx + 4):       # a crooked crown of sticks, tipped in the court's own make
            f.line([(x, 4), (x + (1 if x > cx else -1), 0)], fill=C("#8a6a40"))
            f.point((x + (1 if x > cx else -1), 0), fill=cr)
        f.line([(cx - 5, 4), (cx + 5, 4)], fill=gold)
    _outline(fig)
    bg.alpha_composite(fig)
    md = ImageDraw.Draw(bg)
    mark(md, suit, hw - 4, 5, 2, ink if isinstance(ink, str) else "#%02x%02x%02x" % ink, False)
    if shadow:
        px = bg.load()
        for y in range(hh):
            for x in range(hw):
                r_, g_, b_, a_ = px[x, y]
                px[x, y] = (int(r_ * 0.5 + 30), int(g_ * 0.42 + 20), int(b_ * 0.5 + 52), a_)
    return bg


def court(rank, suit, shadow):
    """A knave, queen or king: double-ended, like the title's Fae-and-Fool: the Fae above, the other end below."""
    im = paper(shadow); d = ImageDraw.Draw(im)
    ink = mix(INKS[suit], "#ffffff", 0.45) if shadow else hexc(INKS[suit])
    ink_hex = "#%02x%02x%02x" % ink
    paper_c = hexc("#2a2238") if shadow else hexc("#f2efe7")
    gold_dk = hexc(GOLD_DK); gold = hexc(GOLD)
    px0, py0, pw, ph = 3, 3, 24, 36
    top = _half(rank, suit, shadow)
    bot = _other(rank, suit, shadow).rotate(180)       # (the Fool, the Witch or the Goblin, upside down)
    pic = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    for y in range(ph):
        for x in range(pw):
            yl = 16 + x * 4 // pw
            if y < yl:
                if y < 20:
                    pic.putpixel((x, y), top.getpixel((x, y)))
            elif y >= ph - 20:
                pic.putpixel((x, y), bot.getpixel((x, y - (ph - 20))))
    pd = ImageDraw.Draw(pic)
    pd.line([(0, 15), (pw, 19)], fill=gold_dk)
    pd.line([(0, 16), (pw, 20)], fill=gold)
    pd.line([(0, 17), (pw, 21)], fill=gold_dk)
    d.rectangle([px0 - 1, py0 - 1, px0 + pw, py0 + ph], fill=gold_dk)
    im.alpha_composite(pic, (px0, py0))
    # the notched corners: rank and mark on the card's paper, the frame stepping round them
    tw, th = 5, 13
    d.rectangle([0 + 1, 1, px0 + tw - 1, py0 + th - 1], fill=paper_c)
    d.line([(px0 + tw, py0 - 1), (px0 + tw, py0 + th)], fill=gold_dk)
    d.line([(px0 - 1, py0 + th), (px0 + tw, py0 + th)], fill=gold_dk)
    bx, by = px0 + pw - tw, py0 + ph - th
    d.rectangle([bx, by, CW - 2, CH - 2], fill=paper_c)
    d.line([(bx - 1, by - 1), (bx - 1, py0 + ph)], fill=gold_dk)
    d.line([(bx - 1, by - 1), (px0 + pw, by - 1)], fill=gold_dk)
    label = ("-" if shadow else "") + RANKS[rank - 1]
    text(d, 2, 2, label if not shadow else RANKS[rank - 1], ink)
    if shadow:
        d.line([(2, 10), (4, 10)], fill=ink)             # (the minus, under the letter: the corner is narrow)
    mark(d, suit, 4, 12 if not shadow else 13, 2, ink_hex, shadow)
    # the bottom corner, turned round
    corner = Image.new("RGBA", (7, 15), (0, 0, 0, 0)); cd = ImageDraw.Draw(corner)
    text(cd, 1, 1, RANKS[rank - 1], ink)
    if shadow:
        cd.line([(1, 9), (3, 9)], fill=ink)
    mark(cd, suit, 3, 11 if not shadow else 12, 2, ink_hex, shadow)
    corner = corner.rotate(180)
    im.alpha_composite(corner, (CW - 8, CH - 16))
    # the paper's own edge again (the corner panels were laid over it)
    edge = paper(shadow)
    ep = edge.load(); ip = im.load()
    for y in range(CH):
        for x in range(CW):
            if x in (0, CW - 1) or y in (0, CH - 1) or ep[x, y][3] == 0:
                ip[x, y] = ep[x, y]
    return im


def face(rank, suit, shadow):
    if rank >= 11:
        return court(rank, suit, shadow)                  # the double-ended courts (10 Dec)
    im = paper(shadow); d = ImageDraw.Draw(im)
    ink = mix(INKS[suit], "#ffffff", 0.45) if shadow else hexc(INKS[suit])
    ink_hex = "#%02x%02x%02x" % ink
    label = ("-" if shadow else "") + RANKS[rank - 1]
    text(d, 3, 3, label, ink)
    drawn = part("mark_%d" % suit)
    if drawn is not None:                                # finished marks: the same layout, the drawn mark shrunk in
        stamp(im, fit(drawn, 5, 7, shadow), 5, 15)
        cx, cy = 16, 24
        person = part("folk_%d_%d" % (rank, suit)) if rank >= 11 else None
        if person is not None:
            stamp(im, fit(person, 19, 27, shadow), 18, 24)
        elif rank >= 11:
            folk(d, rank, 18, cy, ink_hex, shadow)
        else:
            stamp(im, fit(drawn, 5, 7, shadow), CW - 6, CH - 6)
            stamp(im, fit(drawn, 17 if rank == 1 else 15, 19 if rank == 1 else 17, shadow), cx, cy + (0 if rank == 1 else 1))
        return im
    mark(d, suit, 5, 15, 3, ink_hex, shadow)
    cx, cy = 16, 24
    if rank >= 11:
        cx = 18                                          # (clear of the rank and the small mark on the left)
        frame = mix(ink, hexc("#2a2238") if shadow else hexc("#f2efe7"), 0.55)
        d.rectangle([cx - 9, cy - 14, cx + 9, cy + 12], outline=frame)
        d.rectangle([cx - 8, cy - 13, cx + 8, cy + 11], fill=mix(ink, hexc("#2a2238") if shadow else hexc("#f2efe7"), 0.86))
        person = part("folk_%d_%d" % (rank, suit))
        if person is not None:
            stamp(im, fit(person, 17, 25, shadow), cx, cy - 1)
        else:
            folk(d, rank, cx, cy, ink_hex, shadow)
        return im
    mark(d, suit, CW - 6, CH - 6, 3, ink_hex, shadow)
    if False:
        pass
    elif rank == 1:
        frame = mix(ink, hexc("#2a2238") if shadow else hexc("#f2efe7"), 0.5)
        d.polygon([(cx, cy - 13), (cx + 11, cy), (cx, cy + 13), (cx - 11, cy)], outline=frame)
        mark(d, suit, cx, cy, 8, ink_hex, shadow)
    else:
        mark(d, suit, cx, cy + 1, 7, ink_hex, shadow)
    return im


def back():
    drawn = part("back")
    if drawn is not None:
        return drawn.resize((CW, CH), Image.NEAREST) if drawn.size != (CW, CH) else drawn
    im = Image.new("RGBA", (CW, CH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    shape = [(3, 0), (CW - 4, 0), (CW - 1, 3), (CW - 1, CH - 4), (CW - 4, CH - 1), (3, CH - 1), (0, CH - 4), (0, 3)]
    d.polygon(shape, fill=hexc("#4a2f7a"))
    d.line([(3, 0), (CW - 4, 0)], fill=hexc("#6a48a8")); d.line([(0, 3), (0, CH - 4)], fill=hexc("#6a48a8"))
    d.line([(3, CH - 1), (CW - 4, CH - 1)], fill=hexc("#2f1c52")); d.line([(CW - 1, 3), (CW - 1, CH - 4)], fill=hexc("#2f1c52"))
    d.rectangle([3, 3, CW - 4, CH - 4], fill=hexc("#3a2466"), outline=hexc("#8f6fd0"))
    for gy in range(-1, 6):                              # a lattice of small diamonds
        for gx in range(-1, 5):
            x, y = 6 + gx * 6 + (3 if gy % 2 else 0), 7 + gy * 6
            if 5 <= x <= CW - 6 and 5 <= y <= CH - 6:
                d.polygon([(x, y - 2), (x + 2, y), (x, y + 2), (x - 2, y)], fill=hexc("#4f3488"))
                d.point((x, y - 1), fill=hexc("#6a48a8"))
    cx, cy = 15, 21
    d.polygon([(cx, cy - 11), (cx + 8, cy), (cx, cy + 11), (cx - 8, cy)], fill=hexc("#2f1c52"), outline=hexc("#8f6fd0"))
    star = [(0, -8), (2, -2), (6, 0), (2, 2), (0, 8), (-2, 2), (-6, 0), (-2, -2)]
    d.polygon([(cx + x, cy + y) for x, y in star], fill=hexc(GOLD))
    d.polygon([(cx + x, cy + y) for x, y in [(0, -8), (0, 0), (-6, 0), (-2, -2)]], fill=hexc(GOLD_LT))
    d.polygon([(cx + x, cy + y) for x, y in [(0, 8), (0, 0), (6, 0), (2, 2)]], fill=hexc(GOLD_DK))
    for x, y in [(5, 5), (CW - 6, 5), (5, CH - 6), (CW - 6, CH - 6)]:
        d.point((x, y), fill=hexc(GOLD))
    return im


def gilt():
    im = Image.new("RGBA", (CW, CH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    shape = [(4, 1), (CW - 5, 1), (CW - 2, 4), (CW - 2, CH - 5), (CW - 5, CH - 2), (4, CH - 2), (1, CH - 5), (1, 4)]
    d.line(shape + [shape[0]], fill=hexc(GOLD))
    d.line([(4, 1), (CW - 5, 1)], fill=hexc(GOLD_LT)); d.line([(1, 4), (1, CH - 5)], fill=hexc(GOLD_LT))
    d.line([(4, CH - 2), (CW - 5, CH - 2)], fill=hexc(GOLD_DK)); d.line([(CW - 2, 4), (CW - 2, CH - 5)], fill=hexc(GOLD_DK))
    for x, y in [(CW - 5, 3), (CW - 4, 4)]:              # a glint at the top right
        d.point((x, y), fill=(255, 255, 255))
    return im


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/arcade/cards.png"
    sheet = Image.new("RGBA", (CW * 13, CH * 9), (0, 0, 0, 0))
    for shadow in (0, 1):
        for suit in range(4):
            for rank in range(1, 14):
                sheet.paste(face(rank, suit, bool(shadow)), ((rank - 1) * CW, (suit + 4 * shadow) * CH))
    for i, im in enumerate([back(), paper(False), paper(True), gilt()]):
        sheet.paste(im, (i * CW, 8 * CH))
    sheet.save(out)
    if len(sys.argv) > 2:
        k = 4
        pre = Image.new("RGBA", (sheet.width * k, sheet.height * k), (43, 90, 62, 255))
        pre.alpha_composite(sheet.resize((sheet.width * k, sheet.height * k), Image.NEAREST))
        pre.save(sys.argv[2])
    print("card sheet", sheet.size, "->", out)
