"""Glimmerjack's title card (10 Dec 2026; Zachary: "a duel card like how they have a top and bottom on top a fae and on
the bottom a fool"). A double-ended court card, the way a real jack is printed: the Fae at the top, the Fool upside
down at the bottom, split on a 45-degree line, a J in two corners.

The Fae: pointed ears, a gold thorn crown, lilac hair, gossamer wings, a sly smile, a gold coin held up.
The Fool: a three-pointed cap with gold bells, a big grin, a white ruff, red and green motley.
Lit from the top left, dark outlines, straight and 45-degree edges only (no circles).

Writes art/arcade/title_card.png (56 x 84). scripts/arcade_cards.gd draws it on the title screen.
    python3 -I tools/dev/glimmerjack_title_card.py [preview.png]
"""
import os, sys
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "art", "arcade", "title_card.png")
W, H = 56, 84
HW, HH = 48, 36            # one half's picture


def hexc(c):
    c = c.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), 255)


INK = hexc("#1c1230")
GOLD, GOLD_LT, GOLD_DK = hexc("#e0b546"), hexc("#fff0b0"), hexc("#94691e")
IVORY, IVORY_DK = hexc("#f3ead2"), hexc("#d6c7a4")


def outline(layer, col=INK):
    """A one-pixel dark edge around everything drawn on a transparent layer."""
    px = layer.load()
    w, h = layer.size
    edge = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= x + dx < w and 0 <= y + dy < h and px[x + dx, y + dy][3] > 0:
                        edge.append((x, y))
                        break
    for p in edge:
        px[p] = col


def shade(layer, light, dark, mask_col):
    """Light the top-left edge and darken the bottom-right edge of the pixels of one colour."""
    px = layer.load()
    w, h = layer.size
    pts = [(x, y) for y in range(h) for x in range(w) if px[x, y] == mask_col]
    s = set(pts)
    for x, y in pts:
        if (x - 1, y) not in s or (x, y - 1) not in s:
            px[x, y] = light
        elif (x + 1, y) not in s or (x, y + 1) not in s:
            px[x, y] = dark


def fae():
    bg = Image.new("RGBA", (HW, HH), hexc("#2a1a4a"))
    d = ImageDraw.Draw(bg)
    for y in range(HH):                                   # dusk: violet into deep teal at the top
        t = y / HH
        d.line([(0, y), (HW, y)], fill=(int(30 + 20 * t), int(40 - 14 * t), int(78 - 6 * t), 255))
    for x, y in ((5, 4), (41, 7), (9, 14), (38, 2), (44, 18), (3, 24)):
        d.point((x, y), fill=GOLD_LT)
    # the wings, behind: two angular pairs, see-through lilac and teal
    wings = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    wd = ImageDraw.Draw(wings)
    for sgn in (-1, 1):
        cx = 24
        wd.polygon([(cx + sgn * 6, 22), (cx + sgn * 22, 4), (cx + sgn * 23, 14), (cx + sgn * 12, 26)], fill=(150, 220, 215, 170))
        wd.polygon([(cx + sgn * 7, 27), (cx + sgn * 21, 24), (cx + sgn * 17, 33), (cx + sgn * 9, 32)], fill=(196, 160, 236, 170))
        wd.line([(cx + sgn * 7, 23), (cx + sgn * 21, 7)], fill=(230, 255, 250, 200))
        wd.line([(cx + sgn * 8, 28), (cx + sgn * 19, 26)], fill=(240, 225, 255, 200))
    bg.alpha_composite(wings)
    fig = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    f = ImageDraw.Draw(fig)
    hair, hair_lt, hair_dk = hexc("#7d5bbf"), hexc("#a98be0"), hexc("#523a8a")
    skin, skin_lt, skin_dk = hexc("#f4e6ec"), hexc("#fffafc"), hexc("#cdb3c4")
    gown, gown_lt, gown_dk = hexc("#2b5a8a"), hexc("#4a86bf"), hexc("#1a3658")
    # hair falling to the shoulders
    f.polygon([(15, 9), (33, 9), (36, 14), (36, 30), (31, 30), (30, 16), (18, 16), (17, 30), (12, 30), (12, 14)], fill=hair)
    # shoulders and gown, cut off by the card's split
    f.polygon([(10, 36), (13, 29), (20, 27), (28, 27), (35, 29), (38, 36)], fill=gown)
    # neck
    f.rectangle([21, 22, 27, 27], fill=skin_dk)
    # pointed ears, out to the sides
    f.polygon([(18, 14), (8, 8), (11, 12), (18, 18)], fill=skin)
    f.polygon([(30, 14), (40, 8), (37, 12), (30, 18)], fill=skin)
    # the face: an eight-sided shape, chin to a point
    f.polygon([(18, 11), (30, 11), (31, 13), (31, 19), (27, 24), (21, 24), (17, 19), (17, 13)], fill=skin)
    # fringe
    f.polygon([(17, 10), (31, 10), (31, 13), (27, 12), (24, 14), (21, 12), (17, 14)], fill=hair)
    for c in ((hair, hair_lt, hair_dk), (skin, skin_lt, skin_dk), (gown, gown_lt, gown_dk)):
        shade(fig, c[1], c[2], c[0])
    # the crown of gold thorns
    f.polygon([(16, 10), (32, 10), (32, 7), (30, 9), (28, 4), (26, 8), (24, 2), (22, 8), (20, 4), (18, 9), (16, 7)], fill=GOLD)
    f.line([(17, 9), (31, 9)], fill=GOLD_DK)
    f.point((24, 4), fill=GOLD_LT); f.point((20, 6), fill=GOLD_LT); f.point((28, 6), fill=GOLD_LT)
    f.rectangle([23, 7, 25, 8], fill=hexc("#7fd6b4"))           # a green stone
    # eyes: narrow, sly, with a gold glint
    f.rectangle([20, 16, 22, 17], fill=hexc("#6a3fb0")); f.line([(20, 15), (22, 15)], fill=INK)
    f.rectangle([26, 16, 28, 17], fill=hexc("#6a3fb0")); f.line([(26, 15), (28, 15)], fill=INK)
    f.point((21, 16), fill=GOLD_LT); f.point((27, 16), fill=GOLD_LT)
    f.line([(19, 14), (22, 14)], fill=hair_dk); f.line([(26, 14), (29, 14)], fill=hair_dk)   # brows, raised
    # a sly half-smile
    f.line([(22, 21), (25, 21)], fill=hexc("#8e3a5c")); f.point((26, 20), fill=hexc("#8e3a5c"))
    f.point((19, 19), fill=hexc("#e7a8c8")); f.point((29, 19), fill=hexc("#e7a8c8"))      # a blush
    # a gold collar
    f.polygon([(18, 27), (30, 27), (27, 31), (21, 31)], fill=GOLD)
    f.line([(19, 28), (29, 28)], fill=GOLD_LT)
    # her hand, up by her face, holding a gold coin (an octagon: no circles)
    f.polygon([(36, 26), (40, 25), (41, 30), (37, 32)], fill=skin)
    f.polygon([(38, 17), (42, 17), (44, 19), (44, 23), (42, 25), (38, 25), (36, 23), (36, 19)], fill=GOLD)
    f.polygon([(39, 18), (41, 18), (43, 20), (43, 22)], fill=GOLD_LT)
    f.line([(40, 20), (40, 22)], fill=GOLD_DK)
    outline(fig)
    bg.alpha_composite(fig)
    return bg


def fool():
    bg = Image.new("RGBA", (HW, HH), hexc("#5a1f2a"))
    d = ImageDraw.Draw(bg)
    for y in range(HH):                                   # a warm lamp-lit red
        t = y / HH
        d.line([(0, y), (HW, y)], fill=(int(100 - 30 * t), int(34 - 8 * t), int(40 + 6 * t), 255))
    for i in range(0, HW + HH, 8):                        # a faint diamond lattice, like a harlequin's
        d.line([(i, 0), (i - HH, HH)], fill=(130, 50, 56, 255))
        d.line([(i - HH, 0), (i, HH)], fill=(130, 50, 56, 255))
    fig = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    f = ImageDraw.Draw(fig)
    red, red_lt, red_dk = hexc("#c8403c"), hexc("#ee7a5e"), hexc("#7e2228")
    grn, grn_lt, grn_dk = hexc("#3f8a4a"), hexc("#73c07a"), hexc("#245230")
    skin, skin_lt, skin_dk = hexc("#f0c49a"), hexc("#ffe2c4"), hexc("#c48a62")
    ruff, ruff_dk = hexc("#f5f0e6"), hexc("#bfb4a6")
    # motley body: split red and green
    f.polygon([(10, 36), (13, 29), (24, 27), (24, 36)], fill=red)
    f.polygon([(24, 27), (35, 29), (38, 36), (24, 36)], fill=grn)
    # neck and face: a wider, rounder-cheeked eight-sided face
    f.rectangle([21, 22, 27, 27], fill=skin_dk)
    f.polygon([(18, 12), (30, 12), (32, 14), (32, 20), (28, 25), (20, 25), (16, 20), (16, 14)], fill=skin)
    # the cap: a band, three floppy points, red, green, red
    f.polygon([(16, 13), (32, 13), (32, 10), (16, 10)], fill=grn)
    f.polygon([(16, 11), (19, 6), (14, 2), (8, 6), (5, 10), (11, 9)], fill=red)          # left point, flopping out
    f.polygon([(21, 10), (24, 3), (27, 10)], fill=grn)                                    # the middle, up
    f.polygon([(32, 11), (29, 6), (34, 2), (40, 6), (43, 10), (37, 9)], fill=red)        # right point
    for c in ((red, red_lt, red_dk), (grn, grn_lt, grn_dk), (skin, skin_lt, skin_dk)):
        shade(fig, c[1], c[2], c[0])
    # gold bells (diamonds) on the points
    for x, y in ((4, 10), (24, 2), (44, 10)):
        f.polygon([(x, y - 2), (x + 2, y), (x, y + 2), (x - 2, y)], fill=GOLD)
        f.point((x - 1, y - 1), fill=GOLD_LT)
    # eyes squeezed shut with laughing: little up-turned marks
    f.line([(19, 17), (20, 16), (21, 17)], fill=INK)
    f.line([(27, 17), (28, 16), (29, 17)], fill=INK)
    # cheeks
    f.rectangle([17, 19, 18, 20], fill=hexc("#e4746a")); f.rectangle([30, 19, 31, 20], fill=hexc("#e4746a"))
    # a big open grin
    f.polygon([(20, 20), (28, 20), (26, 23), (22, 23)], fill=hexc("#5a1424"))
    f.line([(21, 20), (27, 20)], fill=hexc("#fff8ee"))
    f.line([(23, 23), (25, 23)], fill=hexc("#e4746a"))
    # the ruff: a white zigzag collar
    pts = []
    for i in range(9):
        x = 14 + i * 2.5
        pts.append((x, 27 if i % 2 == 0 else 30))
    f.polygon([(14, 26), (34, 26)] + list(reversed(pts)), fill=ruff)
    f.line(pts, fill=ruff_dk)
    # a fan of cards in his hand
    f.polygon([(35, 23), (39, 21), (43, 30), (38, 32)], fill=IVORY)
    f.polygon([(38, 22), (42, 19), (45, 28), (41, 31)], fill=IVORY)
    f.point((40, 24), fill=red); f.point((43, 23), fill=INK)
    f.polygon([(34, 29), (38, 28), (39, 33), (35, 34)], fill=skin)
    outline(fig)
    bg.alpha_composite(fig)
    return bg


J = ["01111", "00010", "00010", "00010", "00010", "10010", "01100"]


def index(card, x, y, flip):
    """A gold J and a small diamond under it (turned round for the bottom corner)."""
    d = ImageDraw.Draw(card)
    rows = J if not flip else [r[::-1] for r in reversed(J)]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == "1":
                d.point((x + i, y + j), fill=GOLD_DK)
    my = y + 9 if not flip else y - 4
    d.polygon([(x + 2, my), (x + 4, my + 2), (x + 2, my + 4), (x, my + 2)], fill=hexc("#b995e8"))


def build():
    card = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(card)
    cut = [(3, 0), (W - 4, 0), (W - 1, 3), (W - 1, H - 4), (W - 4, H - 1), (3, H - 1), (0, H - 4), (0, 3)]
    d.polygon(cut, fill=INK)
    d.polygon([(3, 1), (W - 4, 1), (W - 2, 3), (W - 2, H - 4), (W - 4, H - 2), (3, H - 2), (1, H - 4), (1, 3)], fill=IVORY)
    d.line([(3, 1), (W - 4, 1)], fill=(255, 250, 236, 255)); d.line([(1, 3), (1, H - 4)], fill=(255, 250, 236, 255))
    d.line([(3, H - 2), (W - 4, H - 2)], fill=IVORY_DK); d.line([(W - 2, 3), (W - 2, H - 4)], fill=IVORY_DK)
    # the picture: a gold frame, the Fae above and the Fool below, split on a 45-degree slant
    fx, fy, fw, fh = 4, 4, HW, 76
    d.rectangle([fx - 1, fy - 1, fx + fw, fy + fh], fill=GOLD_DK)
    top, bottom = fae(), fool()
    # finished art (the ChatGPT handoff): art/arcade/title_parts/fae.png and fool.png, 48 x 36 each
    for name in ("fae", "fool"):
        path = os.path.join(ROOT, "art", "arcade", "title_parts", name + ".png")
        if os.path.exists(path):
            im = Image.open(path).convert("RGBA").resize((HW, HH), Image.NEAREST)
            if name == "fae":
                top = im
            else:
                bottom = im
    bottom = bottom.rotate(180)
    pic = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    pic.paste(top, (0, 0))
    pic.paste(bottom, (0, fh - HH))
    # the split: a band running down at 45 degrees from left to right across the middle, gold edged
    mid = fh // 2
    pd = ImageDraw.Draw(pic)
    # fill the middle gap: the top half's colour above the slant, the bottom's below
    for x in range(fw):
        yl = mid - 6 + x * 12 // fw
        for y in range(HH, fh - HH):
            pic.putpixel((x, y), top.getpixel((x, HH - 1)) if y < yl else bottom.getpixel((x, 0)))
    pd.line([(0, mid - 7), (fw, mid + 5)], fill=GOLD_DK)
    pd.line([(0, mid - 6), (fw, mid + 6)], fill=GOLD)
    pd.line([(0, mid - 5), (fw, mid + 7)], fill=GOLD_DK)
    card.alpha_composite(pic, (fx, fy))
    # the inner frame, gold, with notched corners
    d.rectangle([fx, fy, fx + fw - 1, fy + fh - 1], outline=GOLD)
    for x, y in ((fx, fy), (fx + fw - 1, fy), (fx, fy + fh - 1), (fx + fw - 1, fy + fh - 1)):
        d.point((x, y), fill=GOLD_LT)
    # the corners: the picture is notched, so the J sits on the card's own ivory, the gold frame stepping round it
    # (Zachary, 10 Dec: the corner looked "not drawn in" as a tab floating on the picture)
    tw, th = 9, 17
    d.rectangle([fx - 1, fy - 1, fx + tw - 1, fy + th - 1], fill=IVORY)
    d.line([(fx + tw, fy - 1), (fx + tw, fy + th)], fill=GOLD_DK)
    d.line([(fx - 1, fy + th), (fx + tw, fy + th)], fill=GOLD_DK)
    d.line([(fx + tw - 1, fy), (fx + tw - 1, fy + th - 1)], fill=IVORY_DK)
    d.line([(fx, fy + th - 1), (fx + tw - 1, fy + th - 1)], fill=IVORY_DK)
    bx, by = fx + fw - tw, fy + fh - th
    d.rectangle([bx, by, fx + fw, fy + fh], fill=IVORY)
    d.line([(bx - 1, by - 1), (bx - 1, fy + fh)], fill=GOLD_DK)
    d.line([(bx - 1, by - 1), (fx + fw, by - 1)], fill=GOLD_DK)
    index(card, fx + 2, fy + 2, False)
    index(card, fx + fw - 7, fy + fh - 9, True)
    return card


if __name__ == "__main__":
    im = build()
    im.save(OUT)
    if len(sys.argv) > 1:
        big = Image.new("RGBA", (W * 8 + 40, H * 8 + 40), (11, 8, 22, 255))
        big.alpha_composite(im.resize((W * 8, H * 8), Image.NEAREST), (20, 20))
        big.save(sys.argv[1])
    print("wrote", OUT)
