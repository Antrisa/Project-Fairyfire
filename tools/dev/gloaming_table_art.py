"""Stand-in scenes for The Gloaming Table (the Fae blackjack arcade game, 9 Dec 2026): your seat's view of a
half-octagon table in a twilight forest hall, the dealer facing you. One 466 x 319 picture per dealer
(art/arcade/gloaming_<id>.png), each dressed to match their trick. Straight edges only.
The same picture is also saved in layers, so the game can move the dealer (9 Dec; Zachary: "the dealer should be more
animated"): gloaming_<id>_back.png (the hall), _wings.png, _dealer.png (the figure), _table.png (the table, with
the dealer's hands on it), and three small faces to lay over the figure's own: _blink.png, _happy.png, _sad.png
(33 x 20, from 217, 44 in the picture).
10 Dec (Zachary: "more animations, little laughing or giggling when you bust ... some might move their hand over their
face, shrug their shoulders"): the hands come off the table into their own layers, one per pose, so the game can
swap them: _arms.png (resting on the felt), _arms_laugh.png (a hand to the mouth), _arms_cover.png (a hand over the
eyes), _arms_shrug.png (both palms up); and two more faces, _laugh.png (eyes squeezed shut, mouth open) and _gasp.png
(eyes wide, mouth round). _table.png is now the table without the hands.
Run: python3 -I tools/dev/gloaming_table_art.py art/arcade"""
import os, random, sys
from PIL import Image, ImageDraw
W, H = 466, 319
CX = 233
def hexc(c): c = c.lstrip("#"); return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16))
def lerp(a, b, t): return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))

BASE = dict(hair="#d8cdf0", hair_dk="#a898cf", fringe="#e6dcf7", dress="#2f7a57", dress_dk="#1f5a40", dress_lt="#49a077", collar="#f0cc60",
            wing1="#a7f0e0", wing2="#c9b5ff", skin="#f1dccb", skin_dk="#d9bca9", eye="#7fd6b4", lamps=["#f0cc60", "#7fd6b4", "#e889b8"],
            felt="#2b5a3e", crown="flowers", sky=("#150f2e", "#2b2156", "#234a4f"))
DEALERS = {
    "sorrel": {},
    "thorn_queen": dict(hair="#7a1f3a", hair_dk="#4f1226", fringe="#8f2a48", dress="#8a2340", dress_dk="#5e142a", dress_lt="#b33a5c", wing1="#f0a7b8", wing2="#c95a7a",
                        eye="#e0607a", lamps=["#e0607a", "#f0cc60", "#e0607a"], crown="thorns", sky=("#1c0b1c", "#3a1730", "#3a2a3a")),
    "winter_king": dict(hair="#eef4ff", hair_dk="#b8c8e6", fringe="#ffffff", dress="#3f6fa8", dress_dk="#2a4d7a", dress_lt="#6fa0d8", collar="#e6f2ff", wing1=None,
                        skin="#e6eef8", skin_dk="#c2d0e6", eye="#8fd0ff", lamps=["#8fd0ff", "#e6f2ff", "#8fd0ff"], felt="#2b5a5a", crown="antlers", sky=("#0b1228", "#1b2c56", "#2a5066")),
    "glamourer": dict(hair="#8a5cc0", hair_dk="#5a3890", fringe="#a680dc", dress="#b0368a", dress_dk="#1a1430", dress_lt="#d85cb0", wing1="#f0c0ff", wing2="#ffd0f0",
                      eye="#f0cc60", lamps=["#f0c0ff", "#f0cc60", "#d85cb0"], crown="mask"),
    "puck": dict(hair="#6a8a3a", hair_dk="#46622a", fringe="#86a84a", dress="#c0392f", dress_dk="#d8aa3f", dress_lt="#e05a4a", collar="#ffffff", wing1="#c8f0a0", wing2=None,
                 eye="#3f8a4a", lamps=["#f0cc60", "#c0392f", "#7fd6b4"], crown="jester"),
    "moth_queen": dict(hair="#c9b08a", hair_dk="#9a8262", fringe="#ddc8a4", dress="#8a6f52", dress_dk="#62503a", dress_lt="#b09472", collar="#f2e6cc", wing1="moth",
                       eye="#f0cc60", lamps=["#f2e6cc", "#f0cc60", "#f2e6cc"], crown="antennae", sky=("#1a1422", "#3a2e3e", "#4a4240")),
    "piper": dict(hair="#20182c", hair_dk="#120c1c", fringe="#2c2240", dress="#1f8a8a", dress_dk="#145e62", dress_lt="#f0cc60", collar="#f0cc60", wing1=None,
                  eye="#f0cc60", lamps=["#7fd6b4", "#f0cc60", "#7fd6b4"], crown="pipes"),
    "spider": dict(hair="#2a1c47", hair_dk="#150f24", fringe="#3a2860", dress="#2a2238", dress_dk="#150f24", dress_lt="#5a3890", collar="#b995e8", wing1=None,
                   skin="#dcd0e8", skin_dk="#b8a8cc", eye="#e0607a", lamps=["#b995e8", "#e0607a", "#b995e8"], felt="#2b4a4a", crown="web", sky=("#0e0a1c", "#1e1838", "#262a40")),
    "coin_hag": dict(hair="#9aa0a0", hair_dk="#6a7070", fringe="#b4baba", dress="#6a6a32", dress_dk="#46461e", dress_lt="#8a8a4a", collar="#d8aa3f", wing1=None,
                     skin="#d8ccb0", skin_dk="#b0a488", eye="#d8aa3f", lamps=["#f0cc60", "#d8aa3f", "#f0cc60"], crown="hood", sky=("#161408", "#2e2a1a", "#3a4030")),
    "changeling": dict(hair="#f2f2f2", hair_dk="#1a1a1a", fringe="#f2f2f2", dress="#e6e6e6", dress_dk="#222222", dress_lt="#ffffff", collar="#8a8a8a", wing1="#e0e0e0", wing2="#606060",
                       skin="#f1dccb", skin_dk="#8a9cc0", eye="#7fd6b4", lamps=["#ffffff", "#8a9cc0", "#ffffff"], crown="split"),
    # The final boss (10 Dec; Zachary: "the most powerful fae, she needs to be very pretty and happy, but as you steal
    # her gold the facade cracks, golden cracks appear in her face and bits fall off; her final form a dark shadow
    # queen, very angry"). The game draws the cracks over the Gilded Queen; below a quarter of her gold she becomes
    # the Shadow Queen.
    # (Zachary, later: not blonde and pale, "something that contrasts a little with the gold cracks"; the dark one
    # "slightly more purple"; "for fun one blue one purple eye")
    # (and then: "not deep brown, white just not pale; a flower crown, and some not white clothes, something bright and
    # spring fashioned")
    "queen": dict(hair="#c8602e", hair_dk="#94401c", fringe="#e08a4a", dress="#6ccf62", dress_dk="#3e9a44", dress_lt="#a8f090", collar="#ffb8dc",
                  wing1="#fff0b0", wing2="#ffd0f0", skin="#f2cdb0", skin_dk="#dba98c", eye="#5aa8ff", eye2="#a86aff", lamps=["#ffb8dc", "#fff2c4", "#a8f090"],
                  felt="#3a2a5a", crown="bloom", smile=True, sky=("#1c1430", "#3e2c58", "#4a5a3a")),
    "shadow_queen": dict(hair="#1e0c3a", hair_dk="#0e0620", fringe="#34185e", dress="#2a1448", dress_dk="#140a26", dress_lt="#4a2678", collar="#8a3ac0",
                         wing1="#5a2a9a", wing2="#3a1468", skin="#5a3a82", skin_dk="#3e2662", eye="#8fd0ff", eye2="#d070ff", brow="#e070ff",
                         lamps=["#b060ff", "#5a2a9a", "#8fd0ff"], felt="#20143a", crown="shadow", angry=True, sky=("#08040f", "#180a2e", "#2a0e3e")),
}

FACE = (CX - 16, 44, CX + 17, 64)


def build(P, seed=21, part="all", mood=""):
    rnd = random.Random(seed)
    im = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(im)
    def over(fn):
        o = Image.new("RGBA", (W, H), (0, 0, 0, 0)); fn(ImageDraw.Draw(o)); im.alpha_composite(o)
    def glow(cx, cy, r, col, a):
        def f(od):
            for k in range(4, 0, -1):
                rr = r * k / 4; od.polygon([(cx, cy - rr), (cx + rr, cy), (cx, cy + rr), (cx - rr, cy)], fill=hexc(col) + (a // k,))
        over(f)
    def poly(pts, col, a=255):
        if a == 255: d.polygon(pts, fill=hexc(col))
        else: over(lambda od: od.polygon(pts, fill=hexc(col) + (a,)))
    top, mid, low = [hexc(c) for c in P["sky"]]
    for y in range(H):
        t = y / 150
        d.line([(0, y), (W, y)], fill=lerp(top, mid, min(1, t * 1.4)) if t < 0.7 else lerp(mid, low, min(1, (t - 0.7) / 0.3)))
    trunk, lit = lerp(top, (0, 0, 0), 0.25), lerp(mid, (255, 255, 255), 0.06)
    far, farlit = lerp(top, mid, 0.5), mid
    for x, w, c1, c2 in [(38, 16, far, farlit), (118, 12, far, farlit), (330, 14, far, farlit), (408, 18, far, farlit), (-6, 34, trunk, lit), (72, 24, trunk, lit), (366, 26, trunk, lit), (438, 34, trunk, lit)]:
        d.rectangle([x, 0, x + w, 150], fill=c1); d.rectangle([x, 0, x + 2, 150], fill=c2)
        for k in range(6):
            yy = rnd.randint(4, 140); d.line([(x + rnd.randint(4, w - 3), yy), (x + rnd.randint(4, w - 3), yy + rnd.randint(8, 20))], fill=c2)
    if P["crown"] == "web":                      # the Weaver's hall is strung with web
        for (ax, ay) in [(0, 0), (W, 0)]:
            for k in range(7):
                d.line([(ax, ay), (CX + (k - 3) * 60, 150)], fill=(120, 110, 150))
            for r in range(30, 240, 34):
                pts = [(ax + (1 if ax == 0 else -1) * r * (0.3 + 0.12 * k), ay + r * (1 - 0.1 * k)) for k in range(7)]
                d.line(pts, fill=(120, 110, 150))
    leaf = [lerp(low, (0, 0, 0), t) for t in (0.25, 0.4, 0.1, 0.5)]
    for k in range(34):
        x = rnd.randint(-10, W); y = rnd.randint(-6, 20); s = rnd.randint(10, 22)
        d.polygon([(x, y), (x + s, y - s // 3), (x + s * 2, y), (x + s * 2 - 3, y + s // 2), (x + s, y + s * 2 // 3), (x + 3, y + s // 2)], fill=rnd.choice(leaf))
    for i, (x, y) in enumerate([(100, 46), (160, 30), (300, 34), (352, 52), (54, 70), (420, 78)]):
        col = P["lamps"][i % 3]
        d.line([(x, 0), (x, y - 6)], fill=lerp(mid, (255, 255, 255), 0.15)); glow(x, y, 22, col, 70)
        d.polygon([(x, y - 6), (x + 4, y), (x, y + 7), (x - 4, y)], fill=hexc(col))
        d.polygon([(x, y - 6), (x - 4, y), (x, y)], fill=lerp(hexc(col), (255, 255, 255), 0.5))
    for cx in (52, 414):                          # mushroom lamps at the back corners
        glow(cx, 112, 46, P["lamps"][1], 60)
        d.polygon([(cx - 6, 150), (cx - 4, 112), (cx + 4, 112), (cx + 6, 150)], fill=hexc("#cfe9dc")); d.polygon([(cx + 1, 150), (cx + 2, 112), (cx + 4, 112), (cx + 6, 150)], fill=hexc("#8fb8ac"))
        d.polygon([(cx - 26, 112), (cx - 20, 98), (cx - 8, 90), (cx + 8, 90), (cx + 20, 98), (cx + 26, 112)], fill=hexc("#7a3f9a"))
        d.polygon([(cx - 26, 112), (cx - 20, 98), (cx - 8, 90), (cx + 2, 90), (cx - 6, 98), (cx - 12, 112)], fill=hexc("#9a5cc0"))
        d.polygon([(cx + 10, 112), (cx + 14, 98), (cx + 8, 90), (cx + 20, 98), (cx + 26, 112)], fill=hexc("#57297a"))
        d.rectangle([cx - 24, 112, cx + 24, 114], fill=hexc("#bff3dc"))
        for sx, sy in [(-14, 102), (-2, 95), (9, 101), (17, 107)]:
            d.polygon([(cx + sx, sy - 2), (cx + sx + 3, sy), (cx + sx, sy + 2), (cx + sx - 3, sy)], fill=hexc("#f3d9ff"))
    cx = CX
    if part == "back": return im
    if part in ("wings", "dealer"):
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    # wings
    if P["wing1"] == "moth":
        for s in (-1, 1):
            poly([(cx + s * 12, 78), (cx + s * 50, 26), (cx + s * 104, 18), (cx + s * 112, 60), (cx + s * 80, 92), (cx + s * 26, 100)], "#cdb894")
            poly([(cx + s * 12, 78), (cx + s * 50, 26), (cx + s * 70, 24), (cx + s * 40, 70)], "#e2d0ac")
            poly([(cx + s * 16, 98), (cx + s * 74, 94), (cx + s * 96, 112), (cx + s * 70, 126), (cx + s * 30, 122)], "#a89070")
            for (ex, ey, r) in [(76, 50, 9), (62, 106, 6)]:
                poly([(cx + s * ex, ey - r), (cx + s * ex + r, ey), (cx + s * ex, ey + r), (cx + s * ex - r, ey)], "#3a2a1e")
                poly([(cx + s * ex, ey - r + 3), (cx + s * ex + r - 3, ey), (cx + s * ex, ey + r - 3), (cx + s * ex - r + 3, ey)], "#f0cc60")
    elif P["wing1"]:
        for s in (-1, 1):
            w1 = P["wing1"]; w2 = P.get("wing2") or w1
            if P["crown"] == "split" and s > 0: w1, w2 = w2, P["wing1"]
            poly([(cx + s * 14, 84), (cx + s * 58, 30), (cx + s * 92, 22), (cx + s * 100, 44), (cx + s * 70, 80), (cx + s * 30, 96)], w1, 80)
            poly([(cx + s * 14, 96), (cx + s * 66, 92), (cx + s * 96, 104), (cx + s * 88, 122), (cx + s * 44, 120)], w2, 66)
            vein = lerp(hexc(w1), (255, 255, 255), 0.6)
            for tx, ty in [(92, 24), (98, 42), (74, 76)]:
                d.line([(cx + s * 16, 86), (cx + s * tx, ty)], fill=vein)
            d.line([(cx + s * 16, 98), (cx + s * 92, 108)], fill=vein); d.line([(cx + s * 58, 30), (cx + s * 92, 22), (cx + s * 100, 44)], fill=vein)
    if part == "wings": return im
    if part == "dealer":
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    if P["crown"] == "web":                       # four extra arms, thin, behind her
        for s in (-1, 1):
            for (mx, my, ex, ey) in [(54, 60, 78, 104), (62, 84, 92, 122)]:
                d.line([(cx + s * 24, 86), (cx + s * mx, my), (cx + s * ex, ey)], fill=hexc(P["dress_dk"]), width=3)
    split = P["crown"] == "split"
    hair_l, hair_r = P["hair"], P["hair_dk"]
    # hair behind, dress, collar
    d.polygon([(cx - 20, 44), (cx - 14, 30), (cx + 14, 30), (cx + 20, 44), (cx + 26, 96), (cx + 18, 126), (cx - 18, 126), (cx - 26, 96)], fill=hexc(hair_l))
    d.polygon([(cx + (0 if split else 6), 30), (cx + 14, 30), (cx + 20, 44), (cx + 26, 96), (cx + 18, 126), (cx + (0 if split else 8), 126), (cx + (0 if split else 14), 90)], fill=hexc(hair_r))
    d.polygon([(cx - 34, 126), (cx - 30, 84), (cx - 12, 72), (cx + 12, 72), (cx + 30, 84), (cx + 34, 126)], fill=hexc(P["dress"]))
    half = split or P["crown"] == "jester" or P["crown"] == "mask"
    d.polygon([(cx + (0 if half else 4), 72), (cx + 12, 72), (cx + 30, 84), (cx + 34, 126), (cx + (0 if half else 16), 126), (cx + (0 if half else 18), 90)], fill=hexc(P["dress_dk"]))
    d.polygon([(cx - 30, 84), (cx - 12, 72), (cx - 6, 72), (cx - 22, 86), (cx - 26, 110)], fill=hexc(P["dress_lt"]))
    d.polygon([(cx - 12, 72), (cx, 92), (cx + 12, 72), (cx + 8, 70), (cx, 84), (cx - 8, 70)], fill=hexc(P["collar"]))
    d.polygon([(cx - 8, 70), (cx, 84), (cx + 8, 70)], fill=hexc(P["skin"]))
    for k in range(5):
        d.rectangle([cx - 1, 96 + k * 6, cx + 1, 98 + k * 6], fill=hexc(P["collar"]))
    if P["crown"] == "pipes":                     # a yellow sash
        d.polygon([(cx - 30, 90), (cx - 24, 84), (cx + 30, 118), (cx + 30, 126), (cx + 22, 126)], fill=hexc("#f0cc60"))
    # neck, ears, head
    d.rectangle([cx - 5, 62, cx + 5, 72], fill=hexc(P["skin_dk"] if not split else P["skin"]))
    d.polygon([(cx - 16, 46), (cx - 30, 36), (cx - 15, 54)], fill=hexc(P["skin"])); d.polygon([(cx + 16, 46), (cx + 30, 36), (cx + 15, 54)], fill=hexc(P["skin_dk"]))
    d.polygon([(cx - 9, 34), (cx + 9, 34), (cx + 15, 42), (cx + 15, 56), (cx + 8, 66), (cx - 8, 66), (cx - 15, 56), (cx - 15, 42)], fill=hexc(P["skin"]))
    if split: d.polygon([(cx, 34), (cx + 9, 34), (cx + 15, 42), (cx + 15, 56), (cx + 8, 66), (cx, 66)], fill=hexc(P["skin_dk"]))
    else: d.polygon([(cx + 6, 34), (cx + 9, 34), (cx + 15, 42), (cx + 15, 56), (cx + 8, 66), (cx + 3, 66), (cx + 10, 54)], fill=hexc(P["skin_dk"]))
    d.polygon([(cx - 15, 44), (cx - 10, 32), (cx + 10, 32), (cx + 15, 44), (cx + 8, 40), (cx + 2, 44), (cx - 4, 39), (cx - 10, 45)], fill=hexc(P["fringe"]))
    if split: d.polygon([(cx, 32), (cx + 10, 32), (cx + 15, 44), (cx + 8, 40), (cx + 2, 44), (cx, 42)], fill=hexc(P["hair_dk"]))
    for i, ex in enumerate((-8, 4)):
        if mood == "blink":
            d.line([(cx + ex, 50), (cx + ex + 4, 50)], fill=hexc("#2a1c47"))
        else:
            d.rectangle([cx + ex, 48, cx + ex + 4, 51], fill=hexc("#2a1c47")); d.rectangle([cx + ex + 1, 48, cx + ex + 2, 49], fill=hexc("#e0607a" if split and i else (P.get("eye2", P["eye"]) if i else P["eye"])))
        if P.get("angry"):                        # brows down to the middle
            d.line([(cx + ex - 1, 45 if ex < 0 else 47), (cx + ex + 5, 47 if ex < 0 else 45)], fill=hexc(P.get("brow", "#ff3048")))
        else:
            d.line([(cx + ex - 1, 46), (cx + ex + 5, 46)], fill=lerp(hexc(P["hair_dk"]), (0, 0, 0), 0.2))
    if mood in ("laugh", "gasp"):                 # paint the open eyes over, then draw the new ones
        for ex in (-8, 4):
            d.rectangle([cx + ex - 1, 47, cx + ex + 5, 52], fill=hexc(P["skin"] if ex < 0 or not split else P["skin_dk"]))
            if mood == "laugh":
                d.line([(cx + ex, 51), (cx + ex + 2, 48), (cx + ex + 4, 51)], fill=hexc("#2a1c47"))
            else:
                d.rectangle([cx + ex, 47, cx + ex + 4, 52], fill=hexc("#fff6f0")); d.rectangle([cx + ex + 1, 48, cx + ex + 3, 51], fill=hexc("#2a1c47"))
                d.point((cx + ex + 1, 48), fill=hexc(P["eye"]))
            d.line([(cx + ex - 1, 45), (cx + ex + 5, 44 if mood == "gasp" else 46)], fill=lerp(hexc(P["hair_dk"]), (0, 0, 0), 0.2))
    if mood == "laugh":
        d.polygon([(cx - 5, 57), (cx + 5, 57), (cx + 3, 62), (cx - 3, 62)], fill=hexc("#6a2a3a")); d.line([(cx - 4, 57), (cx + 4, 57)], fill=hexc("#fff6f0"))
        d.line([(cx - 2, 61), (cx + 2, 61)], fill=hexc("#e0607a"))
    elif mood == "gasp":
        d.rectangle([cx - 2, 57, cx + 2, 62], fill=hexc("#6a2a3a")); d.line([(cx - 1, 57), (cx + 1, 57)], fill=hexc("#b0566a"))
    elif mood == "happy":
        d.line([(cx - 4, 57), (cx - 2, 60), (cx + 2, 60), (cx + 4, 57)], fill=hexc("#b0566a")); d.line([(cx - 2, 59), (cx + 2, 59)], fill=hexc("#fff6f0"))
    elif mood == "sad":
        d.line([(cx - 4, 61), (cx - 2, 59), (cx + 2, 59), (cx + 4, 61)], fill=hexc("#b0566a"))
    elif P.get("smile"):                         # her resting face is a smile
        d.line([(cx - 4, 57), (cx - 2, 59), (cx + 2, 59), (cx + 4, 57)], fill=hexc("#c0566a"))
    elif P.get("angry"):                         # a snarl: down at the corners, teeth showing
        d.line([(cx - 4, 60), (cx - 2, 58), (cx + 2, 58), (cx + 4, 60)], fill=hexc(P.get("brow", "#ff3048"))); d.line([(cx - 2, 59), (cx + 2, 59)], fill=hexc("#fff6f0"))
    else:
        d.line([(cx - 3, 59), (cx + 3, 59)], fill=hexc("#b0566a")); d.point((cx + 4, 58), fill=hexc("#b0566a")); d.point((cx - 4, 58), fill=hexc("#b0566a"))
    c = P["crown"]
    if c == "flowers":
        for fx, col in [(-12, "#e889b8"), (-6, "#f0cc60"), (0, "#ffffff"), (6, "#e889b8"), (12, "#7fd6b4")]:
            d.polygon([(cx + fx, 29), (cx + fx + 3, 32), (cx + fx, 35), (cx + fx - 3, 32)], fill=hexc(col))
    elif c == "thorns":
        for fx in range(-14, 16, 5):
            d.polygon([(cx + fx - 3, 33), (cx + fx, 20 - abs(fx) // 3), (cx + fx + 3, 33)], fill=hexc("#1c2a1c")); d.line([(cx + fx - 3, 33), (cx + fx, 20 - abs(fx) // 3)], fill=hexc("#3f6a3a"))
        for fx in (-10, 0, 10):
            d.polygon([(cx + fx, 30), (cx + fx + 3, 33), (cx + fx, 36), (cx + fx - 3, 33)], fill=hexc("#e0607a"))
    elif c == "antlers":
        for s in (-1, 1):
            for pts in [[(8, 32), (14, 16), (12, 2)], [(14, 16), (24, 8)], [(13, 9), (4, 2)], [(14, 20), (26, 20), (32, 12)]]:
                d.line([(cx + s * x, y) for x, y in pts], fill=hexc("#e6f2ff"), width=2)
        d.polygon([(cx - 10, 33), (cx - 6, 27), (cx, 31), (cx + 6, 27), (cx + 10, 33)], fill=hexc("#8fd0ff"))
    elif c == "bloom":                           # a crown of spring flowers, big and bright, leaves between, a gold point in front
        for fx, fy, col in [(-17, 33, "#ff8ac0"), (-12, 28, "#fff6a0"), (-6, 25, "#ffffff"), (0, 24, "#ff8ac0"), (6, 25, "#c8a0ff"), (12, 28, "#fff6a0"), (17, 33, "#ffffff")]:
            d.polygon([(cx + fx - 1, fy + 3), (cx + fx - 4, fy + 5), (cx + fx - 2, fy + 1)], fill=hexc("#4aa84a"))   # a leaf
            d.polygon([(cx + fx, fy - 3), (cx + fx + 3, fy), (cx + fx, fy + 3), (cx + fx - 3, fy)], fill=hexc(col))
            d.point((cx + fx, fy), fill=hexc("#f0cc60"))
        d.polygon([(cx - 2, 26), (cx, 18), (cx + 2, 26)], fill=hexc("#f0cc60")); d.point((cx, 18), fill=hexc("#ffffff"))
    elif c == "gilded":                          # a tall gold crown, five points, a gem in each
        d.polygon([(cx - 14, 34), (cx - 15, 22), (cx - 10, 27), (cx - 6, 16), (cx - 2, 26), (cx, 12), (cx + 2, 26), (cx + 6, 16), (cx + 10, 27), (cx + 15, 22), (cx + 14, 34)], fill=hexc("#f0cc60"))
        d.polygon([(cx + 2, 26), (cx, 12), (cx + 2, 26), (cx + 6, 16), (cx + 10, 27), (cx + 15, 22), (cx + 14, 34), (cx + 2, 34)], fill=hexc("#d8aa3f"))
        d.rectangle([cx - 14, 31, cx + 14, 34], fill=hexc("#fff2c4"))
        for gx, col in [(-6, "#8fd0ff"), (0, "#e889b8"), (6, "#7fd6b4")]:
            d.polygon([(cx + gx, 28), (cx + gx + 2, 30), (cx + gx, 32), (cx + gx - 2, 30)], fill=hexc(col))
        d.point((cx, 12), fill=hexc("#ffffff"))
    elif c == "shadow":                          # the same crown broken into black spikes, red gems
        for fx, top in [(-14, 14), (-9, 6), (-4, 16), (0, 2), (4, 16), (9, 6), (14, 14)]:
            d.polygon([(cx + fx - 3, 34), (cx + fx, top), (cx + fx + 3, 34)], fill=hexc("#0a0612"))
            d.line([(cx + fx - 3, 34), (cx + fx, top)], fill=hexc("#3a1e48"))
        for gx in (-9, 0, 9):
            d.polygon([(cx + gx, 28), (cx + gx + 2, 30), (cx + gx, 32), (cx + gx - 2, 30)], fill=hexc("#c060ff"))
    elif c == "mask":
        d.polygon([(cx - 15, 42), (cx - 9, 36), (cx + 1, 36), (cx + 1, 56), (cx - 10, 56), (cx - 15, 52)], fill=hexc("#fff6dc"))
        d.line([(cx + 1, 36), (cx + 1, 56)], fill=hexc("#d8aa3f")); d.rectangle([cx - 8, 48, cx - 4, 50], fill=hexc("#1a1430"))
        d.polygon([(cx - 15, 42), (cx - 24, 30), (cx - 12, 38)], fill=hexc("#d8aa3f"))
    elif c == "jester":
        d.polygon([(cx - 14, 34), (cx - 30, 14), (cx - 2, 28)], fill=hexc("#c0392f")); d.polygon([(cx + 14, 34), (cx + 30, 14), (cx + 2, 28)], fill=hexc("#d8aa3f"))
        d.polygon([(cx - 14, 34), (cx - 2, 26), (cx + 2, 26), (cx + 14, 34)], fill=hexc("#3f8a4a"))
        for s in (-1, 1):
            d.polygon([(cx + s * 30, 10), (cx + s * 34, 14), (cx + s * 30, 18), (cx + s * 26, 14)], fill=hexc("#fff6dc"))
        d.line([(cx - 5, 58), (cx - 3, 61), (cx + 3, 61), (cx + 5, 58)], fill=hexc("#8a2a3a"))
    elif c == "antennae":
        for s in (-1, 1):
            d.line([(cx + s * 5, 33), (cx + s * 12, 14), (cx + s * 22, 8)], fill=hexc("#62503a"), width=2)
            for k in range(4): d.line([(cx + s * (12 + k * 3), 13 - k * 2), (cx + s * (10 + k * 3), 7 - k * 2)], fill=hexc("#c9b08a"))
        d.polygon([(cx - 12, 70), (cx, 78), (cx + 12, 70), (cx + 16, 78), (cx, 90), (cx - 16, 78)], fill=hexc("#f2e6cc"))
    elif c == "pipes":
        d.polygon([(cx - 12, 34), (cx, 22), (cx + 12, 34)], fill=hexc("#1f8a8a")); d.polygon([(cx, 22), (cx + 16, 12), (cx + 6, 28)], fill=hexc("#f0cc60"))
        for k in range(6):
            d.rectangle([cx - 14 + k * 5, 66, cx - 11 + k * 5, 84 - k * 2], fill=hexc("#d8b070")); d.line([(cx - 14 + k * 5, 66), (cx - 14 + k * 5, 84 - k * 2)], fill=hexc("#f2d8a0"))
        d.rectangle([cx - 15, 70, cx + 16, 72], fill=hexc("#8a5a2a"))
        for (nx, ny) in [(-52, 58), (58, 46), (-66, 86), (70, 76)]:
            d.rectangle([cx + nx, ny, cx + nx + 3, ny + 3], fill=hexc("#f0cc60")); d.line([(cx + nx + 3, ny + 2), (cx + nx + 3, ny - 8), (cx + nx + 7, ny - 6)], fill=hexc("#f0cc60"))
    elif c == "web":
        for (ex, ey) in [(-6, 42), (-1, 40), (4, 42)]:
            d.rectangle([cx + ex, ey, cx + ex + 1, ey + 1], fill=hexc("#e0607a"))
        d.polygon([(cx - 10, 33), (cx - 4, 26), (cx, 30), (cx + 4, 26), (cx + 10, 33)], fill=hexc("#b995e8"))
    elif c == "hood":
        d.polygon([(cx - 22, 70), (cx - 20, 38), (cx - 8, 24), (cx + 8, 24), (cx + 20, 38), (cx + 22, 70), (cx + 15, 56), (cx + 15, 42), (cx + 9, 34), (cx - 9, 34), (cx - 15, 42), (cx - 15, 56)], fill=hexc(P["dress_dk"]))
        d.polygon([(cx - 20, 38), (cx - 8, 24), (cx, 24), (cx - 9, 34), (cx - 15, 42), (cx - 15, 56), (cx - 22, 70)], fill=hexc(P["dress"]))
        d.polygon([(cx - 1, 50), (cx + 3, 57), (cx - 2, 57)], fill=hexc(P["skin_dk"]))
        for k in range(3): d.rectangle([cx - 3 + k * 3, 74, cx - 2 + k * 3, 76], fill=hexc("#d8aa3f"))
    if part == "dealer": return im
    if part == "table":
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    # the table
    d.polygon([(18, 152), (70, 124), (396, 124), (448, 152), (466, 204), (466, H), (0, H), (0, 204)], fill=hexc("#3a2416"))
    d.polygon([(22, 154), (72, 128), (394, 128), (444, 154), (462, 206), (462, H), (4, H), (4, 206)], fill=hexc("#5b3a22"))
    d.line([(22, 154), (72, 128), (394, 128), (444, 154)], fill=hexc("#8a5d38"))
    d.polygon([(30, 158), (76, 134), (390, 134), (436, 158), (454, 208), (454, H), (12, H), (12, 208)], fill=hexc("#c9a544"))
    felt = [(32, 160), (77, 136), (389, 136), (434, 160), (452, 209), (452, H), (14, H), (14, 209)]
    fc = hexc(P["felt"]); d.polygon(felt, fill=fc)
    o = Image.new("RGBA", (W, H), (0, 0, 0, 0)); od = ImageDraw.Draw(o)
    od.polygon([(110, 140), (356, 140), (400, 190), (233, 236), (66, 190)], fill=(255, 255, 255, 18))
    for k in range(8): od.polygon([(14, 262 + k * 7), (452, 262 + k * 7), (452, H), (14, H)], fill=(0, 0, 0, 9))
    mask = Image.new("L", (W, H), 0); ImageDraw.Draw(mask).polygon(felt, fill=255)
    im.paste(Image.alpha_composite(im, o), (0, 0), mask); d = ImageDraw.Draw(im)
    for k in range(1400):
        x, y = rnd.randint(14, 452), rnd.randint(136, H - 1)
        if mask.getpixel((x, y)): d.point((x, y), fill=lerp(fc, rnd.choice([(255, 255, 255), (0, 0, 0)]), 0.08))
    band = [(96, 196), (140, 176), (326, 176), (370, 196)]
    d.line(band, fill=lerp(fc, (255, 255, 255), 0.4)); d.line([(x, y + 1) for x, y in band], fill=lerp(fc, (255, 255, 255), 0.15))
    for x0, s in [(40, 1), (426, -1)]:
        for k in range(6):
            x, y = x0 + s * k * 7, 176 + k * 5
            d.polygon([(x, y), (x + s * 4, y - 3), (x + s * 6, y + 1), (x + s * 2, y + 3)], fill=lerp(fc, (255, 255, 255), 0.35))
    if c == "antlers":                           # frost creeping over the felt's far edge
        for k in range(160):
            x, y = rnd.randint(80, 386), rnd.randint(137, 152)
            d.point((x, y), fill=(230, 242, 255)); d.point((x + 1, y + 1), fill=(170, 200, 235))
    if c == "thorns":                            # briars along the rim
        for x in range(80, 388, 14):
            d.line([(x, 130), (x + 7, 126), (x + 14, 130)], fill=hexc("#1c2a1c")); d.polygon([(x + 7, 126), (x + 9, 121), (x + 10, 127)], fill=hexc("#3f6a3a"))
    if part != "table":                          # the hands on the felt (in their own layer when the table is cut out)
        rest_arm(d, P, -1); rest_arm(d, P, 1)
    d.polygon([(338, 140), (372, 140), (378, 152), (344, 152)], fill=hexc("#6a4a8f")); d.polygon([(344, 152), (378, 152), (378, 160), (344, 160)], fill=hexc("#48306a"))
    d.polygon([(338, 140), (344, 152), (344, 160), (338, 148)], fill=hexc("#7d5aa6")); d.rectangle([348, 153, 374, 157], fill=hexc("#f2efe7"))
    stacks = [(92, 5), (104, 7), (116, 4)]
    for (x, n) in stacks:
        for k in range(n):
            y = 156 - k * 3
            d.rectangle([x, y, x + 9, y + 2], fill=hexc("#f0cc60")); d.rectangle([x, y + 2, x + 9, y + 2], fill=hexc("#a8842c")); d.point((x + 1, y), fill=(255, 245, 200))
    d.rectangle([0, H - 6, W, H], fill=hexc("#3a2416")); d.line([(0, H - 6), (W, H - 6)], fill=hexc("#8a5d38"))
    return im

def rest_arm(d, P, s):
    sleeve = P["dress"] if s < 0 else P["dress_dk"]
    d.polygon([(CX + s * 30, 104), (CX + s * 44, 128), (CX + s * 40, 142), (CX + s * 30, 142), (CX + s * 24, 124)], fill=hexc(sleeve))
    d.polygon([(CX + s * 30, 140), (CX + s * 41, 140), (CX + s * 43, 146), (CX + s * 36, 149), (CX + s * 29, 146)], fill=hexc(P["skin"] if s < 0 else P["skin_dk"]))


def limb(d, a, b, w0, w1, col):
    """A straight sleeve from a to b, w0 wide at a and w1 at b (a four-sided polygon: no curves)."""
    ax, ay = a; bx, by = b
    dx, dy = bx - ax, by - ay
    n = max(1e-6, (dx * dx + dy * dy) ** 0.5)
    px, py = -dy / n, dx / n
    d.polygon([(ax + px * w0 / 2, ay + py * w0 / 2), (bx + px * w1 / 2, by + py * w1 / 2), (bx - px * w1 / 2, by - py * w1 / 2), (ax - px * w0 / 2, ay - py * w0 / 2)],
              fill=col, outline=lerp(col, (10, 6, 20), 0.45))      # (an edge, so a sleeve reads against the dress)


def hand(d, at, col, wide=False, flat=False):
    x, y = at
    edge = lerp(col, (60, 20, 30), 0.5)
    if flat:     # a palm turned up
        d.polygon([(x - 7, y), (x + 7, y), (x + 8, y + 3), (x - 8, y + 3)], fill=col, outline=edge)
        for k in (-6, -3, 0, 3):
            d.point((x + k, y - 1), fill=col)
    elif wide:   # spread over the eyes
        for k in (-7, -3, 1, 5):
            d.line([(x + k, y - 2), (x + k + 1, y - 7)], fill=edge, width=3); d.line([(x + k, y - 2), (x + k + 1, y - 6)], fill=col, width=1)
        d.polygon([(x - 9, y - 3), (x + 9, y - 4), (x + 10, y + 2), (x + 4, y + 5), (x - 8, y + 4)], fill=col, outline=edge)
    else:
        d.polygon([(x - 5, y - 4), (x + 5, y - 4), (x + 6, y + 2), (x, y + 5), (x - 6, y + 2)], fill=col, outline=edge)
        d.line([(x - 3, y - 1), (x + 3, y - 1)], fill=edge)                        # the fingers' line


def posed_arms(P, pose):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    skin = {-1: hexc(P["skin"]), 1: hexc(P["skin_dk"])}
    sleeve = {-1: hexc(P["dress"]), 1: hexc(P["dress_dk"])}
    if pose == "rest":
        rest_arm(d, P, -1); rest_arm(d, P, 1)
    elif pose == "laugh":                    # their right hand (your left) to the mouth, the other on the felt
        rest_arm(d, P, 1)
        limb(d, (CX - 28, 94), (CX - 42, 120), 14, 12, sleeve[-1]); limb(d, (CX - 42, 120), (CX - 8, 66), 12, 9, sleeve[-1])
        hand(d, (CX - 2, 60), skin[-1])
    elif pose == "cover":                    # the other hand over the eyes
        rest_arm(d, P, -1)
        limb(d, (CX + 28, 94), (CX + 44, 118), 14, 12, sleeve[1]); limb(d, (CX + 44, 118), (CX + 10, 58), 12, 9, sleeve[1])
        hand(d, (CX + 1, 50), skin[1], wide=True)
    elif pose == "shrug":                    # both palms up, elbows out
        for s in (-1, 1):
            limb(d, (CX + s * 28, 88), (CX + s * 52, 112), 14, 12, sleeve[s]); limb(d, (CX + s * 52, 112), (CX + s * 64, 98), 12, 10, sleeve[s])
            hand(d, (CX + s * 66, 96), skin[s], flat=True)
    return im


out = sys.argv[1]
only = sys.argv[2:]                              # (names: just these dealers, e.g. queen shadow_queen)
for i, (name, over_) in enumerate(DEALERS.items()):
    if only and name not in only:
        continue
    P = dict(BASE); P.update(over_)
    build(P).save(os.path.join(out, "gloaming_%s.png" % name))
    for part in ("back", "wings", "dealer", "table"):
        build(P, part=part).save(os.path.join(out, "gloaming_%s_%s.png" % (name, part)))
    for pose in ("rest", "laugh", "cover", "shrug"):
        posed_arms(P, pose).save(os.path.join(out, "gloaming_%s_arms%s.png" % (name, "" if pose == "rest" else "_" + pose)))
    for mood in ("blink", "happy", "sad", "laugh", "gasp"):
        build(P, part="dealer", mood=mood).crop(FACE).save(os.path.join(out, "gloaming_%s_%s.png" % (name, mood)))
