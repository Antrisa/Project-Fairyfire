"""Stand-in pictures for The Gloaming Table's patron cards (9 Dec 2026; Zachary: "some more art and effects for
blackjack"). One 30 x 26 picture per patron, art/arcade/patrons/<id>.png: the creature on a twilight ground (a red
ground for a bargain). scripts/arcade_cards.gd draws them on the patron cards and falls back to an emblem when a
file is missing. Each also comes at twice the size (<id>_big.png, 60 x 52) for the market's and the packs' tiles.
Every creature has a dark outline and a soft light behind it. Straight edges only: no circles. Lit from the top left.
Run: python3 -I tools/dev/gloaming_patron_art.py art/arcade/patrons [sheet.png]"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter
W, H = 30, 26


def hexc(c):
    c = c.lstrip("#"); return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16))


def mix(a, b, t):
    a, b = hexc(a) if isinstance(a, str) else a, hexc(b) if isinstance(b, str) else b
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def lit(c, t=0.3): return mix(c, "#ffffff", t)
def dim(c, t=0.3): return mix(c, "#0d0a18", t)


class Pic:
    """One picture, drawn in 30 x 26 units at k pixels a unit (1: the patron's card; 2: the market's tiles).
    The creature goes on its own layer, so it can be given a dark outline and laid over a lit ground."""
    def __init__(self, top, low, k=1, glints="#ffffff"):
        self.k = k
        self.bg = Image.new("RGBA", (W * k, H * k)); d = ImageDraw.Draw(self.bg)
        for y in range(H * k):
            d.line([(0, y), (W * k, y)], fill=mix(top, low, y / (H * k - 1)))
        self.fg = Image.new("RGBA", (W * k, H * k), (0, 0, 0, 0))
        self.layer = self.bg
        cx, cy = W * k / 2.0, H * k / 2.0 + k
        for i, r in enumerate((15, 11, 7)):                                   # a soft light behind the creature
            self.poly_px([(cx, cy - r * k), (cx + r * k * 1.1, cy), (cx, cy + r * k), (cx - r * k * 1.1, cy)], mix(top, "#ffffff", 0.5), 16 + 6 * i)
        for x, y in [(3, 4), (25, 3), (27, 12), (2, 17), (22, 22)]:
            self.px(x, y, mix(low, glints, 0.45))
        self.layer = self.fg

    def poly_px(self, pts, col, a=255):
        col = hexc(col) if isinstance(col, str) else col
        if a == 255:
            ImageDraw.Draw(self.layer).polygon(pts, fill=col + (255,))
        else:
            o = Image.new("RGBA", self.layer.size, (0, 0, 0, 0)); ImageDraw.Draw(o).polygon(pts, fill=col + (a,)); self.layer.alpha_composite(o)

    def poly(self, pts, col, a=255):
        k = self.k
        self.poly_px([(x * k + (k - 1) / 2.0, y * k + (k - 1) / 2.0) for x, y in pts], col, a)

    def rect(self, x0, y0, x1, y1, col):
        k = self.k
        ImageDraw.Draw(self.layer).rectangle([x0 * k, y0 * k, x1 * k + k - 1, y1 * k + k - 1], fill=(hexc(col) if isinstance(col, str) else col) + (255,))

    def px(self, x, y, col):
        self.rect(x, y, x, y, col)

    def line(self, pts, col):
        k = self.k
        ImageDraw.Draw(self.layer).line([(x * k + (k - 1) / 2.0, y * k + (k - 1) / 2.0) for x, y in pts], fill=(hexc(col) if isinstance(col, str) else col) + (255,), width=k)

    def glow(self, cx, cy, r, col, a=70):
        keep, self.layer = self.layer, self.bg                               # light belongs to the ground, under the outline
        for i in range(3, 0, -1):
            rr = r * i / 3
            self.poly([(cx, cy - rr), (cx + rr, cy), (cx, cy + rr), (cx - rr, cy)], col, a // i)
        self.layer = keep

    def eyes(self, y, xl=11, xr=18, col="#150f24", shine="#ffffff"):
        for x in (xl, xr):
            self.rect(x, y, x + 1, y + 1, col); self.px(x, y, shine)

    def done(self, edge):
        """Ground, then the creature's dark outline (one pixel all round), then the creature, then the frame."""
        alpha = self.fg.split()[3].point(lambda v: 255 if v > 110 else 0)
        grown = alpha.filter(ImageFilter.MaxFilter(3))
        ring = Image.new("RGBA", self.fg.size, hexc("#120e20") + (255,)); ring.putalpha(grown)
        shade = Image.new("RGBA", self.fg.size, (0, 0, 0, 0)); shade.paste(Image.new("RGBA", self.fg.size, (8, 6, 16, 110)), (self.k, self.k * 2), grown)
        out = self.bg.copy(); out.alpha_composite(shade); out.alpha_composite(ring); out.alpha_composite(self.fg)
        ImageDraw.Draw(out).rectangle([0, 0, W * self.k - 1, H * self.k - 1], outline=edge + (255,))
        return out


TWILIGHT = ("#2a2156", "#16203a")
BARGAIN = ("#4a1730", "#1c0b1c")


# ---------------------------------------------------------------- shapes shared by several
def face(p, base, muzzle, ears, nose="#150f24", inner=None):
    """A furred face, front on: fox, hare, squirrel, mouse."""
    dk, lt = dim(base, 0.3), lit(base, 0.22)
    inner = inner or lit(base, 0.45)
    if ears == "long":
        for s in (0, 1):
            x = [8, 18][s]
            p.poly([(x, 11), (x - 1 + 2 * s, 1), (x + 3, 1), (x + 4, 11)], base); p.poly([(x + 1, 10), (x + 1, 3), (x + 2, 3), (x + 3, 10)], inner)
    elif ears == "pointy":
        p.poly([(6, 12), (7, 2), (13, 9)], base); p.poly([(8, 9), (8, 5), (11, 9)], inner)
        p.poly([(23, 12), (22, 2), (16, 9)], dk); p.poly([(21, 9), (21, 5), (18, 9)], inner)
    elif ears == "round":
        for x in (3, 19):
            p.poly([(x + 2, 3), (x + 6, 3), (x + 8, 5), (x + 8, 9), (x + 6, 11), (x + 2, 11), (x, 9), (x, 5)], base)
            p.poly([(x + 3, 5), (x + 5, 5), (x + 6, 6), (x + 6, 8), (x + 5, 9), (x + 3, 9), (x + 2, 8), (x + 2, 6)], inner)
    elif ears == "tuft":
        p.poly([(7, 11), (7, 2), (9, 4), (12, 9)], base); p.poly([(22, 11), (22, 2), (20, 4), (17, 9)], dk)
    p.poly([(9, 9), (20, 9), (24, 14), (21, 21), (15, 24), (8, 21), (5, 14)], base)
    p.poly([(9, 9), (14, 9), (9, 14), (5, 14)], lt)
    p.poly([(20, 14), (24, 14), (21, 21), (15, 24), (17, 20)], dk)
    p.poly([(11, 17), (18, 17), (20, 20), (15, 24), (9, 20)], muzzle)
    p.eyes(13)
    p.rect(14, 18, 15, 19, nose)


def bird(p, body, belly, wing, beak="#d8aa3f", tail_up=False, small=False):
    """A bird in profile, looking left."""
    dk, lt = dim(body, 0.3), lit(body, 0.22)
    oy = 2 if small else 0
    if tail_up:
        p.poly([(19, 14 + oy), (26, 4 + oy), (28, 6 + oy), (23, 17 + oy)], dk)
    else:
        p.poly([(19, 15), (28, 21), (27, 23), (18, 19)], dk)
    p.poly([(9, 12 + oy), (14, 9 + oy), (20, 11 + oy), (23, 16 + oy), (20, 21), (12, 21), (9, 17 + oy)], body)      # body
    p.poly([(11, 15 + oy), (16, 15 + oy), (18, 20), (12, 20)], belly)
    p.poly([(15, 11 + oy), (22, 14 + oy), (21, 18 + oy), (16, 16 + oy)], wing)
    p.poly([(15, 11 + oy), (22, 14 + oy), (18, 13 + oy)], lit(wing, 0.25))
    p.poly([(6, 8 + oy), (10, 5 + oy), (14, 7 + oy), (14, 12 + oy), (9, 13 + oy), (6, 11 + oy)], body)           # head
    p.poly([(6, 8 + oy), (10, 5 + oy), (11, 7 + oy), (7, 10 + oy)], lt)
    p.poly([(6, 9 + oy), (2, 11 + oy), (6, 12 + oy)], beak)
    p.rect(9, 8 + oy, 10, 9 + oy, "#150f24"); p.px(9, 8 + oy, "#ffffff")
    p.line([(13, 21), (13, 23)], beak); p.line([(17, 21), (17, 23)], beak)


def sprite(p, skin, hair, eye="#150f24"):
    """One of the Folk, front on: a face with long ears. Hair and hats go on top of it."""
    dk, lt = dim(skin, 0.25), lit(skin, 0.2)
    p.poly([(8, 12), (1, 9), (7, 16)], skin); p.poly([(21, 12), (28, 9), (22, 16)], dk)       # ears
    p.poly([(9, 8), (20, 8), (22, 13), (20, 20), (15, 23), (9, 20), (7, 13)], skin)
    p.poly([(9, 8), (14, 8), (9, 13), (7, 13)], lt)
    p.poly([(20, 13), (22, 13), (20, 20), (15, 23), (17, 19)], dk)
    p.eyes(13, 11, 17, eye)
    p.poly([(8, 9), (9, 5), (15, 4), (21, 6), (21, 9), (15, 8)], hair)


# ---------------------------------------------------------------- the patrons
def magpie(p):
    bird(p, "#1c1a2a", "#f2efe7", "#3f6fa8")
    p.poly([(2, 13), (4, 15), (2, 17), (0, 15)], "#f0cc60"); p.px(2, 14, "#fff3c0")          # a coin in its beak


def hare(p):
    face(p, "#c9b08a", "#f2e6cc", "long", "#c7748a")
    p.poly([(22, 22), (25, 19), (27, 22), (24, 25)], "#3f8a4a"); p.px(24, 21, "#7fd6b4")      # a spring leaf


def bee(p):
    p.poly([(9, 9), (2, 4), (4, 12)], "#d9f2e2", 190); p.poly([(20, 9), (27, 4), (25, 12)], "#d9f2e2", 190)
    p.poly([(11, 7), (18, 7), (21, 12), (19, 20), (15, 23), (10, 20), (8, 12)], "#f0cc60")
    p.poly([(11, 7), (14, 7), (10, 12), (8, 12)], "#fff3c0")
    for y in (11, 15, 19):
        p.rect(9 if y < 19 else 11, y, 20 if y < 19 else 18, y + 1, "#2a2238")
    p.eyes(8, 12, 16); p.line([(12, 6), (10, 2)], "#2a2238"); p.line([(17, 6), (19, 2)], "#2a2238")
    p.poly([(15, 23), (14, 25), (16, 25)], "#2a2238")


def fox(p):
    face(p, "#c7742a", "#f2efe7", "pointy")


def owl(p):
    base = "#b8c8e6"
    p.poly([(6, 6), (8, 2), (11, 6)], base); p.poly([(23, 6), (21, 2), (18, 6)], dim(base, 0.25))
    p.poly([(8, 5), (21, 5), (24, 11), (23, 21), (15, 24), (6, 21), (5, 11)], base)
    p.poly([(8, 5), (14, 5), (8, 11), (5, 11)], lit(base, 0.3))
    p.poly([(21, 12), (24, 11), (23, 21), (15, 24), (19, 19)], dim(base, 0.25))
    for x in (7, 16):                                                                     # big eye discs, as octagons
        p.poly([(x + 2, 8), (x + 5, 8), (x + 7, 10), (x + 7, 13), (x + 5, 15), (x + 2, 15), (x, 13), (x, 10)], "#f2efe7")
        p.rect(x + 2, 10, x + 4, 12, "#f0cc60"); p.rect(x + 3, 11, x + 4, 12, "#150f24")
    p.poly([(14, 13), (16, 13), (15, 17)], "#d8aa3f")
    for x, y in [(10, 18), (14, 19), (18, 18), (12, 21), (16, 21)]:
        p.px(x, y, "#3f6fa8"); p.px(x + 1, y, "#3f6fa8")


def moth(p):
    wing = "#b09472"
    p.poly([(14, 9), (2, 3), (1, 13), (8, 16)], wing); p.poly([(15, 9), (27, 3), (28, 13), (21, 16)], dim(wing, 0.2))
    p.poly([(13, 14), (5, 17), (7, 23), (13, 19)], dim(wing, 0.15)); p.poly([(16, 14), (24, 17), (22, 23), (16, 19)], dim(wing, 0.35))
    p.poly([(14, 9), (2, 3), (4, 8)], lit(wing, 0.3))
    for x in (5, 22):
        p.rect(x, 8, x + 2, 10, "#f2e6cc"); p.px(x + 1, 9, "#2a2238")
    p.poly([(13, 7), (16, 7), (17, 12), (16, 21), (13, 21), (12, 12)], "#f2e6cc"); p.rect(13, 12, 15, 12, "#8a6f52"); p.rect(13, 16, 15, 16, "#8a6f52")
    p.line([(13, 7), (10, 2)], "#f2e6cc"); p.line([(16, 7), (19, 2)], "#f2e6cc")


def firefly(p):
    p.glow(15, 19, 11, "#e8ff9a", 90)
    p.poly([(13, 9), (4, 5), (7, 13)], "#d9f2e2", 170); p.poly([(16, 9), (25, 5), (22, 13)], "#d9f2e2", 170)
    p.poly([(12, 5), (17, 5), (18, 9), (17, 14), (12, 14), (11, 9)], "#2a2238")
    p.rect(12, 6, 13, 7, "#e0607a"); p.rect(16, 6, 17, 7, "#e0607a")
    p.poly([(12, 14), (17, 14), (18, 19), (15, 23), (11, 19)], "#e8ff9a"); p.poly([(13, 15), (15, 15), (13, 19)], "#ffffff")


def squirrel(p):
    p.poly([(19, 23), (29, 17), (29, 4), (24, 1), (19, 5), (24, 11), (20, 18)], "#5e3420")           # the tail behind
    p.poly([(24, 1), (19, 5), (22, 7), (26, 4)], "#d8a070"); p.poly([(26, 6), (28, 8), (27, 16), (25, 12)], "#8a5030")
    face(p, "#9a6a48", "#f2e6cc", "tuft")
    p.poly([(11, 22), (15, 20), (18, 22), (15, 25)], "#6a4a2a"); p.rect(13, 20, 16, 20, "#46301a")       # an acorn


def toad(p):
    base = "#5a8a3a"
    p.poly([(4, 16), (8, 10), (21, 10), (25, 16), (26, 22), (3, 22)], base)
    p.poly([(4, 16), (8, 10), (14, 10), (8, 16)], lit(base, 0.25))
    p.poly([(20, 16), (25, 16), (26, 22), (15, 22)], dim(base, 0.25))
    for x in (6, 18):
        p.poly([(x, 10), (x + 1, 6), (x + 5, 6), (x + 6, 10)], base); p.rect(x + 2, 7, x + 4, 9, "#f0cc60"); p.rect(x + 3, 7, x + 3, 9, "#150f24")
    p.line([(8, 17), (11, 19), (18, 19), (21, 17)], "#2a4a1e")
    p.rect(5, 22, 9, 23, dim(base, 0.2)); p.rect(20, 22, 24, 23, dim(base, 0.4))
    for x, y in [(11, 13), (17, 14), (14, 12)]:
        p.px(x, y, "#8ab85a")


def spider(p):
    for s in (-1, 1):
        for k, (dx, dy) in enumerate([(9, -8), (12, -3), (12, 4), (9, 9)]):
            p.line([(15 + s * 3, 13), (15 + s * (dx - 3), 13 + dy * 0.4), (15 + s * dx, 13 + dy)], "#b995e8")
    p.poly([(12, 13), (18, 13), (20, 17), (18, 22), (12, 22), (10, 17)], "#2a1c47")
    p.poly([(12, 13), (15, 13), (11, 17), (10, 17)], "#5a3890")
    p.poly([(15, 15), (17, 18), (15, 21), (13, 18)], "#e0607a")
    p.poly([(12, 8), (18, 8), (19, 11), (18, 13), (12, 13), (11, 11)], "#3a2860")
    for x in (12, 14, 16, 18):
        p.px(x, 10, "#e0607a")
    p.line([(15, 0), (15, 7)], "#d9f2e2")


def wren(p):
    bird(p, "#8a5a36", "#e6cfa8", "#6a4226", "#d8aa3f", tail_up=True, small=True)


def mouse(p):
    face(p, "#9a9aa8", "#e6e0ea", "round", "#e889b8", "#e8a8c0")
    p.line([(9, 19), (4, 18)], "#e6e0ea"); p.line([(9, 20), (4, 21)], "#e6e0ea")
    p.line([(20, 19), (25, 18)], "#e6e0ea"); p.line([(20, 20), (25, 21)], "#e6e0ea")


def dragonfly(p):
    for s in (-1, 1):
        p.poly([(15, 9), (15 + s * 13, 4), (15 + s * 13, 7), (15, 11)], "#a7f0e0", 200)
        p.poly([(15, 12), (15 + s * 11, 13), (15 + s * 10, 16), (15, 14)], "#c9b5ff", 190)
    p.poly([(13, 4), (17, 4), (18, 7), (17, 9), (13, 9), (12, 7)], "#1f8a8a")
    p.rect(13, 5, 13, 6, "#f0cc60"); p.rect(17, 5, 17, 6, "#f0cc60")
    p.poly([(14, 9), (16, 9), (17, 13), (16, 24), (14, 24), (13, 13)], "#2fb0a0")
    p.line([(14, 10), (14, 23)], "#7fe6d6")
    for y in (14, 17, 20):
        p.rect(14, y, 16, y, "#145e62")


def crow(p):
    bird(p, "#17131f", "#2a2238", "#3a2860", "#6a6a78")
    p.poly([(2, 14), (4, 16), (2, 18), (0, 16)], "#7fd6b4"); p.px(2, 15, "#d9f2e2")           # a wager's chip, brought back


def thorn(p):
    sprite(p, "#d9bca9", "#7a1f3a", "#8a2340")
    for x in (8, 12, 16, 20):                                                             # a crown of thorns
        p.poly([(x, 6), (x + 1, 0), (x + 3, 6)], "#b33a5c")
    p.line([(7, 6), (22, 6)], "#3f8a4a")
    p.line([(12, 19), (15, 18), (18, 19)], "#7a1f3a")


def wisp(p):
    p.glow(15, 13, 13, "#8fd0ff", 110)
    p.poly([(15, 2), (20, 10), (22, 16), (15, 23), (8, 16), (10, 10)], "#8fd0ff")
    p.poly([(15, 7), (18, 12), (19, 16), (15, 20), (11, 16), (12, 12)], "#e6f2ff")
    p.poly([(15, 12), (17, 15), (15, 18), (13, 15)], "#ffffff")
    p.rect(13, 14, 13, 15, "#3f6fa8"); p.rect(17, 14, 17, 15, "#3f6fa8")
    p.px(6, 6, "#e6f2ff"); p.px(24, 8, "#e6f2ff"); p.px(22, 21, "#8fd0ff")


def banshee(p):
    sprite(p, "#dfe6f0", "#f2f6ff", "#150f24")
    p.poly([(7, 8), (9, 5), (9, 20), (5, 25), (3, 18)], "#f2f6ff"); p.poly([(22, 8), (20, 5), (20, 20), (24, 25), (26, 18)], "#c2d0e6")     # long hair
    p.poly([(13, 17), (17, 17), (18, 20), (15, 22), (12, 20)], "#150f24")                  # the wail
    p.rect(11, 15, 11, 17, "#8fb0d8"); p.rect(18, 15, 18, 17, "#8fb0d8")


def kelpie(p):
    base = "#1f6a6a"
    p.poly([(17, 3), (22, 2), (24, 8), (22, 22), (16, 22), (15, 12)], dim(base, 0.3))          # the neck
    p.poly([(5, 14), (9, 7), (16, 4), (20, 8), (18, 15), (10, 21), (6, 20)], base)             # a horse's head, looking left
    p.poly([(5, 14), (9, 7), (16, 4), (12, 9)], lit(base, 0.25))
    p.poly([(16, 4), (18, 0), (20, 5)], base)
    for k in range(5):                                                                    # a mane of weed
        p.poly([(18 + k, 4 + k * 3), (25 + (k % 2) * 2, 6 + k * 3), (20 + k // 2, 8 + k * 3)], "#3f8a4a" if k % 2 else "#7fd6b4")
    p.rect(12, 10, 13, 11, "#e8ff9a"); p.px(13, 11, "#150f24")
    p.px(7, 18, "#0d2a2a"); p.line([(7, 20), (10, 19)], "#0d2a2a")
    for x, y in [(4, 23), (9, 24), (14, 23)]:
        p.rect(x, y, x + 2, y, "#8fd0ff")


def pixie(p):
    sprite(p, "#f1dccb", "#3f8a4a", "#150f24")
    p.poly([(8, 9), (12, 1), (20, 4), (22, 9), (15, 7)], "#3f8a4a"); p.poly([(12, 1), (9, 0), (11, 4)], "#f0cc60")     # a leaf cap
    p.rect(8, 12, 21, 15, "#2a2238"); p.rect(11, 13, 12, 14, "#ffffff"); p.rect(17, 13, 18, 14, "#ffffff")           # a thief's mask
    p.line([(12, 18), (14, 20), (17, 20), (19, 17)], "#8a2340")
    p.poly([(24, 20), (27, 23), (24, 25), (22, 23)], "#f0cc60")


def redcap(p):
    sprite(p, "#c9c2a8", "#8a8a8a", "#e0607a")
    p.poly([(6, 9), (10, 3), (19, 0), (24, 2), (22, 9), (15, 7)], "#c0392f"); p.poly([(10, 3), (19, 0), (14, 4)], "#e05a4a")
    p.poly([(22, 9), (24, 2), (26, 6), (25, 11)], "#8a2340")
    p.poly([(10, 19), (20, 19), (18, 24), (15, 25), (12, 24)], "#e6e0d0")                  # a beard
    p.line([(10, 12), (13, 13)], "#46301a"); p.line([(19, 12), (16, 13)], "#46301a")
    p.rect(13, 18, 16, 18, "#46301a")


def hobgoblin(p):
    sprite(p, "#7a8a4a", "#46301a", "#f0cc60")
    p.poly([(8, 11), (0, 5), (6, 15)], "#7a8a4a"); p.poly([(21, 11), (29, 5), (23, 15)], "#5e6c38")        # bigger ears
    p.rect(12, 18, 17, 19, "#2a2238"); p.rect(12, 17, 12, 18, "#f2efe7"); p.rect(17, 17, 17, 18, "#f2efe7")     # tusks
    p.rect(14, 15, 15, 16, "#5e6c38")
    p.poly([(22, 19), (26, 19), (27, 22), (24, 25), (21, 22)], "#d8aa3f"); p.rect(23, 21, 24, 22, "#fff3c0")      # a purse


def jay(p):
    bird(p, "#3f6fa8", "#e6cfa8", "#8fd0ff", "#2a2238")
    p.poly([(8, 6), (12, 1), (13, 6)], "#3f6fa8"); p.poly([(8, 6), (12, 1), (10, 6)], "#8fd0ff")           # a crest
    for x in (17, 19, 21):
        p.rect(x, 14, x, 16, "#150f24")                                                         # barred wing
    p.line([(6, 11), (9, 12)], "#150f24")                                                       # a moustache stripe


def weasel(p):
    base = "#b0703a"
    p.poly([(9, 25), (10, 16), (20, 16), (21, 25)], base); p.poly([(12, 25), (13, 17), (18, 17), (19, 25)], "#fff6dc")      # a long neck, white bib
    for x in (6, 19):                                                                           # small ears, eight-sided
        p.poly([(x + 1, 3), (x + 4, 3), (x + 5, 4), (x + 5, 7), (x + 4, 8), (x + 1, 8), (x, 7), (x, 4)], dim(base, 0.2))
    p.poly([(9, 5), (20, 5), (23, 10), (21, 16), (15, 20), (8, 16), (6, 10)], base)
    p.poly([(9, 5), (14, 5), (9, 10), (6, 10)], lit(base, 0.25))
    p.poly([(20, 10), (23, 10), (21, 16), (15, 20), (17, 15)], dim(base, 0.3))
    p.poly([(11, 13), (18, 13), (20, 16), (15, 20), (9, 16)], "#fff6dc")
    p.eyes(9); p.rect(14, 14, 15, 15, "#150f24")


# 10 Dec, the charm patrons.
def bowerbird(p):
    """A satin bowerbird with the shiny trinkets it hoards: a blue bead, a gold ring-stone, a green glass chip."""
    bird(p, "#2a2a6a", "#3a3a8a", "#4a3aa8", "#e8e070")
    p.px(8, 8, "#8fd0ff")                                                                       # its violet-blue eye
    for (x, y, col) in [(3, 22, "#5aa8ff"), (22, 23, "#f0cc60"), (26, 21, "#7fd68a"), (7, 24, "#e889b8")]:
        p.poly([(x, y - 1), (x + 1, y), (x, y + 1), (x - 1, y)], col)


def moonhare(p):
    """The Moon Hare: a pale silver hare's face under a crescent moon."""
    face(p, "#d8dcf0", "#f4f6ff", "long", "#8a7ab8", "#b8a8e8")
    p.poly([(24, 1), (27, 3), (28, 7), (26, 10), (23, 11), (25, 7), (25, 4)], "#fff2c4")


def echo(p):
    """The Echo Bell: a faceted silver-gold bell, its ring spreading out as nested diamonds."""
    for i, r in enumerate((13, 10)):
        p.poly([(15 - r, 13), (15, 13 - r), (15 + r, 13), (15, 13 + r)], "#8fd0ff", 60 + 40 * i)
    base = "#e0c070"
    p.rect(14, 3, 15, 4, dim(base, 0.3))                                                        # the loop
    p.poly([(12, 5), (17, 5), (19, 9), (20, 16), (23, 19), (6, 19), (9, 16), (10, 9)], base)
    p.poly([(12, 5), (14, 5), (12, 9), (11, 16), (9, 16), (10, 9)], lit(base, 0.35))
    p.poly([(17, 5), (19, 9), (20, 16), (23, 19), (18, 19), (18, 12)], dim(base, 0.3))
    p.rect(13, 20, 16, 21, dim(base, 0.4))                                                       # the clapper


def horn(p):
    """The Hunt Horn: a curled horn bound in gold, a red cord, the Wild Hunt's moon behind."""
    base = "#e8d8b0"
    p.poly([(4, 18), (8, 12), (14, 8), (21, 6), (26, 7), (25, 11), (20, 11), (15, 13), (10, 17), (7, 21)], base)
    p.poly([(4, 18), (8, 12), (14, 8), (21, 6), (20, 8), (14, 10), (9, 14), (6, 18)], lit(base, 0.3))
    p.poly([(23, 5), (28, 4), (28, 13), (23, 12)], dim(base, 0.15))                              # the bell end
    p.poly([(25, 6), (27, 6), (27, 11), (25, 11)], "#3a2a2a")
    for x, y in ((10, 14), (17, 9)):
        p.rect(x, y, x + 1, y + 3, "#f0cc60")                                                     # gold bands
    p.line([(12, 15), (13, 20), (16, 22), (19, 20)], "#c0303a")                                   # the cord
    p.rect(3, 19, 5, 22, dim(base, 0.3))                                                           # mouthpiece


def pool(p):
    """The Reflecting Pool: a still, faceted pool in a ring of stones, a fae star mirrored in it."""
    p.poly([(3, 15), (8, 10), (22, 10), (27, 15), (22, 21), (8, 21)], "#6a6478")                  # stones
    p.poly([(5, 15), (9, 12), (21, 12), (25, 15), (21, 19), (9, 19)], "#2a6a9a")                   # water
    p.poly([(5, 15), (9, 12), (21, 12), (15, 14), (9, 16)], "#5aa8d8")
    p.poly([(15, 2), (16, 5), (19, 6), (16, 7), (15, 10), (14, 7), (11, 6), (14, 5)], "#fff2c4")   # the star above
    p.poly([(15, 13), (16, 15), (18, 15.5), (16, 16), (15, 18), (14, 16), (12, 15.5), (14, 15)], "#c8f0ff")   # ... and below
    for x, y in ((8, 11), (22, 11), (4, 16), (26, 16), (9, 20), (21, 20)):
        p.px(x, y, "#8a8498")


def leprechaun(p):
    """The Leprechaun, the fae banker: his green hat with its gold buckle tipped on a faceted pot brimming with gold."""
    p.poly([(6, 14), (24, 14), (26, 17), (24, 23), (20, 25), (10, 25), (6, 23), (4, 17)], "#2a2a34")        # the pot
    p.poly([(6, 14), (24, 14), (25, 16), (5, 16)], "#4a4a58")                                               # its rim
    p.poly([(7, 17), (10, 17), (9, 23), (8, 23)], "#4a4a58")                                                # a glint
    p.poly([(7, 14), (10, 10), (14, 9), (19, 10), (23, 14)], "#d8aa3f")                                     # the gold heap
    p.poly([(9, 13), (11, 11), (15, 10), (13, 13)], "#fff2c4")
    for x, y in ((12, 11), (17, 11), (20, 13), (9, 13)):
        p.rect(x, y, x + 1, y, "#a45736")                                                                     # coin edges
    p.poly([(14, 9), (13, 3), (22, 2), (22, 8)], "#2f7a3a")                                                 # the hat, tipped
    p.poly([(11, 9), (25, 7), (25, 9), (12, 11)], "#1f5a2a")                                                 # its brim
    p.poly([(14, 7), (22, 6), (22, 7), (14, 8)], "#1a1a1a")                                                  # band
    p.rect(17, 6, 18, 7, "#f0cc60")                                                                          # buckle
    p.px(27, 12, "#fff2c4"); p.px(3, 11, "#ffe08a"); p.px(26, 4, "#ffe08a")                                  # sparkles


def cat(p):
    """The Cat Sith: a big black fae cat, a white star on its chest, green eyes."""
    p.poly([(7, 10), (8, 3), (12, 8), (18, 8), (22, 3), (23, 10), (24, 16), (20, 22), (10, 22), (6, 16)], "#1a1622")
    p.poly([(8, 5), (11, 8), (9, 9)], "#3a2a4a"); p.poly([(22, 5), (19, 8), (21, 9)], "#3a2a4a")       # ears
    p.poly([(8, 11), (12, 9), (18, 9), (22, 11), (18, 10), (12, 10)], "#2e2838")                       # brow light
    p.rect(10, 13, 12, 14, "#7fe07a"); p.rect(18, 13, 20, 14, "#7fe07a")                              # eyes
    p.px(11, 13, "#0d0a18"); p.px(19, 13, "#0d0a18")
    p.poly([(14, 16), (16, 16), (15, 17)], "#c88aa8")                                                   # nose
    p.poly([(15, 19), (16, 21), (18, 21), (16, 22), (15, 24), (14, 22), (12, 21), (14, 21)], "#f4efe6")   # the white star


def brownie(p):
    """The Brownie: a small shaggy house spirit with a broom and a bowl of cream."""
    p.poly([(9, 9), (14, 4), (20, 9), (21, 18), (17, 23), (12, 23), (8, 18)], "#8a5a34")              # shaggy body
    p.poly([(9, 9), (14, 4), (16, 6), (12, 10)], "#a8764a")
    p.poly([(11, 11), (19, 11), (19, 16), (15, 18), (11, 16)], "#d8b48a")                              # face
    p.rect(12, 13, 13, 13, "#150f24"); p.rect(17, 13, 18, 13, "#150f24")
    p.rect(14, 16, 16, 16, "#a8764a")
    p.line([(23, 4), (23, 20)], "#a45736")                                                              # broom handle
    p.poly([(21, 20), (25, 20), (26, 25), (20, 25)], "#d8aa3f")                                         # bristles
    p.poly([(3, 21), (9, 21), (8, 24), (4, 24)], "#6a6478"); p.rect(4, 20, 8, 20, "#f4efe6")             # the bowl of cream


def harper(p):
    """The Harper: a fae harp, its frame gilded, strings of light, a sparkle at its crown."""
    p.poly([(8, 3), (11, 3), (12, 22), (9, 24), (7, 22)], "#d8aa3f")                                   # the pillar
    p.poly([(10, 3), (16, 4), (22, 8), (24, 12), (20, 11), (14, 7), (11, 6)], "#f0cc60")               # the neck
    p.poly([(11, 22), (24, 12), (25, 14), (13, 24)], "#a45736")                                         # soundbox
    for k in range(5):
        x = 12 + 2.4 * k
        p.line([(x, 6 + k), (x, 21 - k * 1.6)], "#c8f0ff")                                                # strings
    p.poly([(9, 0), (10, 2), (12, 2), (10, 3), (9, 5), (8, 3), (6, 2), (8, 2)], "#fff2c4")


def fetch(p):
    """The Fetch: your double. A pale face, and beside it the same face in shadow, its eyes alight."""
    for ox, skin, hair, eye in ((-5, "#e8dcc8", "#5a4a3a", "#150f24"), (6, "#3a2a5a", "#1a1030", "#d070ff")):
        p.poly([(9 + ox, 8), (19 + ox, 8), (21 + ox, 13), (19 + ox, 20), (14 + ox, 23), (9 + ox, 20), (7 + ox, 13)], skin)
        p.poly([(7 + ox, 12), (8 + ox, 5), (14 + ox, 3), (20 + ox, 5), (21 + ox, 12), (18 + ox, 8), (10 + ox, 8)], hair)
        p.rect(10 + ox, 13, 11 + ox, 14, eye); p.rect(16 + ox, 13, 17 + ox, 14, eye)
        p.rect(12 + ox, 18, 16 + ox, 18, dim(skin, 0.3))


PATRONS = [("jay", jay, 0), ("weasel", weasel, 0), ("magpie", magpie, 0), ("hare", hare, 0), ("bee", bee, 0), ("fox", fox, 0), ("owl", owl, 0), ("moth", moth, 0), ("firefly", firefly, 0),
           ("squirrel", squirrel, 0), ("toad", toad, 0), ("spider", spider, 0), ("wren", wren, 0), ("mouse", mouse, 0), ("dragonfly", dragonfly, 0),
           ("crow", crow, 0), ("thorn", thorn, 1), ("wisp", wisp, 1), ("banshee", banshee, 1), ("kelpie", kelpie, 1), ("pixie", pixie, 1),
           ("redcap", redcap, 1), ("hobgoblin", hobgoblin, 1),
           ("bowerbird", bowerbird, 0), ("fetch", fetch, 1), ("moonhare", moonhare, 0), ("echo", echo, 0), ("horn", horn, 1), ("pool", pool, 0), ("leprechaun", leprechaun, 0), ("cat", cat, 0), ("brownie", brownie, 0), ("harper", harper, 0)]
GROUNDS = {"hare": ("#2f5a3a", "#16203a"), "bee": ("#6a5a2a", "#2a2238"), "fox": ("#5a2f2a", "#1c1428"), "owl": ("#2a4d7a", "#121a30"),
           "firefly": ("#1c2a2a", "#0e1418"), "toad": ("#234a4f", "#121a24"), "spider": ("#1e1838", "#0e0a1c"), "moth": ("#3a2e3e", "#1a1422"),}

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/arcade/patrons"
    os.makedirs(out, exist_ok=True)
    pics = []
    for pid, fn, bargain in PATRONS:
        top, low = GROUNDS.get(pid, BARGAIN if bargain else TWILIGHT)
        for k, name in ((1, pid), (2, pid + "_big")):
            p = Pic(top, low, k)
            fn(p)
            im = p.done(mix(top, "#000000", 0.35))
            im.save(os.path.join(out, name + ".png"))
            if k == 2:
                pics.append(im)
    if len(sys.argv) > 2:
        k = 3
        sheet = Image.new("RGBA", ((W * 2 + 8) * 7 * k, (H * 2 + 8) * 5 * k), (20, 16, 36, 255))
        for i, im in enumerate(pics):
            sheet.paste(im.resize((W * 2 * k, H * 2 * k), Image.NEAREST), ((i % 7) * (W * 2 + 8) * k + 4 * k, (i // 7) * (H * 2 + 8) * k + 4 * k))
        sheet.save(sys.argv[2])
    print(len(pics), "patron pictures (30 x 26 and 60 x 52) in", out)
