"""Backgrounds for The Gloaming Table's spell buttons (10 Dec 2026; Zachary: "we also need background art for the
spells like the patrons to be more exiting and themed to each spell but sdtill being able to read the words", then
"good start needs some more depth shading complexity and some light animation when you hover your mouse over them").

One sheet per spell, art/arcade/spells/<id>.png: 24 frames of 132 x 19 stacked top to bottom (24 since Zachary's
"slower without it being choppy": small steps, a slow loop). Frame 0 is the button at rest; the game loops them all,
fading each into the next, while the pointer is on it. Each is an abstract picture of what the spell does, in
its own colour:
  Flip     a card split light and dark; the diamonds along it turn over
  Redraw   cards sliding along, one after another
  Peek     an eye with rays; the eye opens wide and its rays pulse
  Echo     rings of diamonds, rippling out
  Nudge    chevrons streaming right
  Ward     a hex shield over a honeycomb; a wave of light runs across the cells
  Trim     slashes; a bright cut sweeps through
  Tithe    coins scattered by a stack; they glint in turn
  Glimpse  a starburst; the long and short rays swap and the star pulses
Depth: a lit top and shaded bottom, a faint pattern far behind, a soft glow behind the main shape, shapes with a drop
shadow, a light top-left edge and a dark bottom-right one. On hover a band of light sweeps across and motes drift.
Kept darkest behind the name (left of the middle) and under the count (right end), so both stay easy to read.
Straight edges only. Run from the repo root: python3 -I tools/dev/gloaming_spell_art.py
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H, FRAMES = 132, 19, 24
COL = {"flip": "#b995e8", "redraw": "#7fd6b4", "peek": "#8fd0ff", "echo": "#e889b8", "nudge": "#f0a050",
       "ward": "#f0cc60", "trim": "#e0607a", "tithe": "#d8aa3f", "glimpse": "#c0ffb8",
       "swap": "#5ad0d0", "hush": "#8a9cc0", "goldleaf": "#ffd75a"}
BASE = (30, 24, 50)
INK = (10, 6, 20)


def hexc(c): c = c.lstrip("#"); return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
def mix(a, b, t): return tuple(round(a[i] + (b[i] - a[i]) * max(0.0, min(1.0, t))) for i in range(3))


class Art:
    def __init__(self, col):
        self.col = col
        self.im = Image.new("RGBA", (W, H), BASE + (255,))
        self.layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.layer)

    def tone(self, t): return mix(BASE, self.col, t)

    def gem(self, pts, t, edge=True):
        """A filled shape in the spell's colour at strength t, lit from the top left: light edges facing up or left,
        dark ones facing down or right."""
        self.d.polygon(pts, fill=self.tone(t) + (255,))
        if not edge:
            return
        n = len(pts)
        cx = sum(p[0] for p in pts) / n; cy = sum(p[1] for p in pts) / n
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]
            mx, my = (a[0] + b[0]) / 2 - cx, (a[1] + b[1]) / 2 - cy       # which way the edge faces
            lit = (-mx - my) > 0
            self.d.line([a, b], fill=(mix(self.tone(t), (255, 255, 255), 0.35) if lit else mix(self.tone(t), INK, 0.45)) + (255,))

    def line(self, pts, t, width=1):
        self.d.line(pts, fill=self.tone(t) + (255,), width=width)

    def outline(self, pts, t):
        self.d.polygon(pts, outline=self.tone(t) + (255,))

    def flush(self, shadow=True):
        """Put the drawn shapes down, with a drop shadow under them."""
        if shadow:
            a = self.layer.split()[3]
            sh = Image.new("RGBA", (W, H), INK + (0,)); sh.putalpha(a.point(lambda v: v * 150 // 255))
            self.im.alpha_composite(sh, (1, 1))
        self.im.alpha_composite(self.layer)
        self.layer = Image.new("RGBA", (W, H), (0, 0, 0, 0)); self.d = ImageDraw.Draw(self.layer)

    def glow(self, cx, cy, r, strength):
        g = Image.new("RGBA", (W, H), (0, 0, 0, 0)); gd = ImageDraw.Draw(g)
        gd.polygon([(cx - r, cy), (cx, cy - r * 0.6), (cx + r, cy), (cx, cy + r * 0.6)], fill=self.col + (int(255 * strength),))
        self.im.alpha_composite(g.filter(ImageFilter.GaussianBlur(r / 2.5)))


def ground(a, sid, rnd):
    px = a.im.load()
    for y in range(H):
        for x in range(W):
            wash = 0.05 + 0.17 * (x / W) ** 1.4
            lift = 0.06 * (1 - y / (H - 1)) - 0.05 * (y / (H - 1))      # lit top, shaded bottom
            c = mix(BASE, a.col, wash)
            px[x, y] = (mix(c, (255, 255, 255), lift) if lift >= 0 else mix(c, INK, -lift * 3)) + (255,)
    # far behind: a faint lattice of tiny diamonds, different for each spell
    d = ImageDraw.Draw(a.im)
    step = 6 + sum(map(ord, sid)) % 3
    for y in range(-2, H + 2, step):
        for x in range(40 + (y // step % 2) * step // 2, W, step):
            d.point((x, y), fill=a.tone(0.14 + 0.06 * (x / W)))


def shine(a, t):
    """A slanted band of light sweeping left to right as the frames run (none on the resting frame)."""
    if t <= 0.0:
        return
    band = Image.new("RGBA", (W, H), (0, 0, 0, 0)); bd = ImageDraw.Draw(band)
    x0 = -30 + (W + 60) * t
    bd.polygon([(x0, 0), (x0 + 8, 0), (x0 + 2, H), (x0 - 6, H)], fill=(255, 255, 255, 46))
    bd.polygon([(x0 + 10, 0), (x0 + 12, 0), (x0 + 6, H), (x0 + 4, H)], fill=(255, 255, 255, 30))
    a.im.alpha_composite(band)


def motes(a, rnd, t):
    d = ImageDraw.Draw(a.im)
    for k in range(9):
        bx, by, sp = rnd.randint(46, W - 4), rnd.randint(1, H - 2), rnd.uniform(0.5, 1.5)
        y = (by - t * 6 * sp) % H
        tw = 0.5 + 0.5 * math.sin((t + k * 0.13) * math.tau)
        d.point((bx, int(y)), fill=mix(a.tone(0.6), (255, 255, 255), 0.3 + 0.5 * tw))


def bevel(a):
    d = ImageDraw.Draw(a.im)
    d.line([(0, 0), (W, 0)], fill=a.tone(0.35)); d.line([(0, H - 1), (W, H - 1)], fill=INK)
    px = a.im.load()
    for x in range(W):
        f = 0.45 + 0.55 * min(1.0, max(0.0, (x - 18) / 60.0)) if x < 78 else (0.62 if x >= W - 14 else 1.0)
        for y in range(H):
            c = px[x, y]
            px[x, y] = mix(BASE, c[:3], f) + (255,)


def frame(sid, f):
    col = hexc(COL[sid])
    a = Art(col)
    painted = os.path.join(ROOT, "art", "arcade", "spell_parts", sid + ".png")
    if os.path.exists(painted):
        # finished art (the ChatGPT handoff): the painted strip, with this script's motes, shine sweep and shading over it
        a.im.paste(Image.open(painted).convert("RGBA").resize((W, H), Image.NEAREST), (0, 0))
        t = f / FRAMES
        motes(a, random.Random(sum(map(ord, sid)) + 1), t)
        shine(a, t if f > 0 else 0.0)
        bevel(a)
        return a.im.convert("RGB")
    rnd = random.Random(sum(map(ord, sid)))
    ground(a, sid, rnd)
    t = f / FRAMES                 # 0 .. 7/8: one loop
    ph = t * math.tau
    if sid == "flip":
        a.glow(92, 9, 26, 0.35)
        a.gem([(70, 0), (W, 0), (W, H), (52, H)], 0.22, edge=False); a.flush(False)
        a.line([(70, 0), (52, H)], 0.85); a.line([(71, 0), (53, H)], 0.4); a.flush(False)
        for k in range(5):
            x = 66 + k * 13
            w = max(1, round(5 * abs(math.cos(ph + k * 0.7))))           # turning over
            light = math.cos(ph + k * 0.7) > 0
            a.gem([(x + 5 - w, 9), (x + 5, 4), (x + 5 + w, 9), (x + 5, 14)], 0.7 if light else 0.4)
        a.flush()
    elif sid == "redraw":
        a.glow(100, 9, 24, 0.3)
        off = t * 15
        for k in range(-1, 5):
            x = 58 + k * 15 + off
            if x < 50 or x > W - 4:
                continue
            fade = min(1.0, (x - 50) / 20)
            a.gem([(x, 3), (x + 9, 3), (x + 9, 16), (x, 16)], 0.25 + 0.25 * fade)
            a.d.rectangle([x + 2, 5, x + 7, 14], outline=a.tone(0.55 * fade + 0.1) + (255,))
            a.line([(x - 6, 9), (x - 2, 9)], 0.45); a.line([(x - 4, 7), (x - 2, 9), (x - 4, 11)], 0.45)
        a.flush()
    elif sid == "peek":
        cx, cy = 104, 9
        pulse = 0.5 + 0.5 * math.sin(ph)
        a.glow(cx, cy, 22 + 4 * pulse, 0.45)
        for k, (dx, dy) in enumerate([(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1), (-2, -1), (2, 1), (-2, 1), (2, -1)]):
            ln = 30 + 10 * pulse if k % 2 == 0 else 22 + 8 * (1 - pulse)
            a.line([(cx, cy), (cx + dx * ln, cy + dy * ln * 0.3)], 0.3 + 0.2 * pulse)
        a.flush(False)
        o = 5 + round(2 * pulse)                                           # the eye opens wider
        a.gem([(cx - 13, cy), (cx, cy - o), (cx + 13, cy), (cx, cy + o)], 0.3)
        a.gem([(cx - 4, cy), (cx, cy - 4), (cx + 4, cy), (cx, cy + 4)], 0.85)
        a.d.rectangle([cx - 1, cy - 1, cx, cy], fill=(255, 255, 255, 255))
        a.flush()
    elif sid == "echo":
        cx, cy = 110, 9
        a.glow(cx, cy, 14, 0.5)
        for k in range(7):
            r = 3 + (k + t) * 7
            s = max(0.0, 0.85 - 0.12 * (k + t))
            a.outline([(cx - r, cy), (cx, cy - r), (cx + r, cy), (cx, cy + r)], s)
            if k == 0:
                a.outline([(cx - r + 1, cy), (cx, cy - r + 1), (cx + r - 1, cy), (cx, cy + r - 1)], s * 0.5)
        a.gem([(cx - 3, cy), (cx, cy - 3), (cx + 3, cy), (cx, cy + 3)], 0.9)
        a.flush()
    elif sid == "nudge":
        a.glow(110, 9, 26, 0.3)
        for k in range(-1, 8):
            x = 54 + (k + t) * 11
            if x < 50 or x > W:
                continue
            s = 0.15 + 0.08 * (x - 50) / 8
            a.gem([(x, 3), (x + 3, 3), (x + 9, 9), (x + 3, 15), (x, 15), (x + 6, 9)], min(0.85, s))
        a.flush()
    elif sid == "ward":
        a.glow(116, 9, 18, 0.45)
        wave = 50 + (W - 40) * t
        for row in range(3):
            for k in range(9):
                x = 54 + k * 10 + (5 if row % 2 else 0); y = row * 7 - 1
                near = max(0.0, 1 - abs(x - wave) / 14)
                a.outline([(x, y + 3), (x + 3, y), (x + 7, y), (x + 10, y + 3), (x + 7, y + 6), (x + 3, y + 6)], 0.28 + 0.45 * near)
        a.flush(False)
        a.gem([(109, 2), (123, 2), (123, 10), (116, 17), (109, 10)], 0.45)
        a.gem([(112, 4), (120, 4), (120, 9), (116, 13), (112, 9)], 0.7)
        if 0.3 < t < 0.6:
            a.d.point((113, 5), fill=(255, 255, 255, 255))
        a.flush()
    elif sid == "trim":
        a.glow(104, 9, 22, 0.3)
        for k in range(6):
            x = 58 + k * 12
            a.line([(x, H), (x + 12, 0)], 0.3 if k % 2 else 0.22, 1)
        a.flush(False)
        cut = 46 + (W - 40) * t
        a.gem([(cut - 1, H), (cut + 13, 0), (cut + 16, 0), (cut + 2, H)], 0.9)
        a.line([(98, H), (112, 0)], 0.6, 2)
        a.flush()
    elif sid == "tithe":
        a.glow(117, 10, 16, 0.4)
        for k in range(14):
            x, y = rnd.randint(54, W - 22), rnd.randint(1, H - 6)
            glint = abs((t * 14) % 14 - k) < 1.0                     # each coin in turn
            a.gem([(x, y + 2), (x + 2, y), (x + 4, y + 2), (x + 2, y + 4)], 0.9 if glint else (0.6 if k % 3 == 0 else 0.38))
            if glint:
                a.d.point((x + 2, y - 1), fill=(255, 255, 255, 220)); a.d.point((x + 2, y + 5), fill=(255, 255, 255, 120))
        for k in range(4):
            a.gem([(111, 14 - k * 3), (123, 14 - k * 3), (123, 16 - k * 3), (111, 16 - k * 3)], 0.55 + 0.08 * k)
        a.flush()
    elif sid == "glimpse":
        cx, cy = 108, 9
        pulse = 0.5 + 0.5 * math.sin(ph)
        a.glow(cx, cy, 18 + 6 * pulse, 0.5)
        for k in range(16):
            dx, dy = [(1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (-1, 2), (-1, 1), (-2, 1), (-1, 0), (-2, -1), (-1, -1), (-1, -2), (0, -1), (1, -2), (1, -1), (2, -1)][k]
            grow = 0.5 + 0.5 * math.sin(ph * 2 + (math.pi if k % 2 else 0.0))   # the long and short rays trade places
            ln = 8 + 7 * grow
            a.line([(cx, cy), (cx + dx * ln, cy + dy * ln * 0.5)], 0.35 + 0.25 * grow)
        a.flush(False)
        r = 5 + round(pulse)
        a.gem([(cx, cy - r), (cx + 2, cy - 2), (cx + r, cy), (cx + 2, cy + 2), (cx, cy + r), (cx - 2, cy + 2), (cx - r, cy), (cx - 2, cy - 2)], 0.95)
        a.d.point((cx - 1, cy - 1), fill=(255, 255, 255, 255))
        a.flush()
    elif sid == "swap":
        # two cards trading places: one rises over the other, round and round
        a.glow(104, 9, 24, 0.35)
        for k, sgn in ((0, 1), (1, -1)):
            ang = ph + k * math.pi
            x = 104 + 14 * math.cos(ang)
            y = 9 + 3 * math.sin(ang) * sgn
            front = math.sin(ang) > 0
            a.gem([(x - 4, y - 6), (x + 4, y - 6), (x + 4, y + 6), (x - 4, y + 6)], 0.75 if front else 0.35)
        a.line([(84, 4), (94, 4)], 0.45); a.line([(91, 2), (94, 4), (91, 6)], 0.45)
        a.line([(124, 14), (114, 14)], 0.45); a.line([(117, 12), (114, 14), (117, 16)], 0.45)
        a.flush()
    elif sid == "hush":
        # waves settling flat under a crescent moon
        a.glow(112, 7, 18, 0.4)
        for row, y0 in enumerate((6, 11, 16)):
            amp = 2.5 * (0.5 + 0.5 * math.cos(ph)) * (1 - row * 0.25)
            pts = [(x, y0 + amp * math.sin(x * 0.35 + ph + row)) for x in range(54, W, 3)]
            a.line(pts, 0.3 + 0.1 * row)
        a.flush(False)
        a.gem([(110, 1), (116, 4), (118, 9), (116, 14), (110, 17), (113, 12), (114, 9), (113, 5)], 0.9)
        a.flush()
    elif sid == "goldleaf":
        # gold leaves drifting down, glinting as they turn
        a.glow(110, 9, 22, 0.4)
        for k in range(8):
            x0 = 58 + k * 9 + rnd.randint(-2, 2)
            y = ((k * 5 + t * H * 2) % (H + 8)) - 4
            w = max(1, round(3 * abs(math.cos(ph * 2 + k))))
            bright = math.cos(ph * 2 + k) > 0.8
            a.gem([(x0, y - 3), (x0 + w, y), (x0, y + 3), (x0 - w, y)], 0.95 if bright else 0.55)
            if bright:
                a.d.point((x0, y - 4), fill=(255, 255, 255, 200))
        a.flush()
    motes(a, random.Random(sum(map(ord, sid)) + 1), t)
    shine(a, t if f > 0 else 0.0)
    bevel(a)
    return a.im.convert("RGB")


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "art", "arcade", "spells"), exist_ok=True)
    import sys
    for sid in (sys.argv[1:] or list(COL)):
        sheet = Image.new("RGB", (W, H * FRAMES))
        for f in range(FRAMES):
            sheet.paste(frame(sid, f), (0, f * H))
        sheet.save(os.path.join(ROOT, "art", "arcade", "spells", sid + ".png"))
    print(len(COL), "spell sheets,", FRAMES, "frames each")
