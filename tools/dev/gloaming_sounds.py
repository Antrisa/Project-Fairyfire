"""The Gloaming Table's own sounds (9 Dec 2026; Zachary: "we need some more sounds too for effects and dealer
talking, and winning"). Stand-ins built from tones and filtered noise, like tools/dev/madeup_sounds.py, written
as audio/gt_<name>.wav. A real sound dropped in as audio/gt_<name>.ogg replaces one with no code change.
  card, flip, chip, coins, dice       the table: a card dealt, a card turned over, a bet put down, a payout, dice landing
  win, twentyone, lose, bust, push    how a game ends
  stamp                               the result word landing
  spell, ward, shatter                a spell cast, a ward or the Owl holding, a glass seal breaking
  talk                                a dealer speaking: a few soft syllables (the game pitches it per dealer)
  shop, buy, pack                     the market's bell, something bought or taken, a pack torn open
  house, over, minus21                the house broken (and a dealer cleaned out), the run over, the easter egg
10 Dec (Zachary: "some magicy sounding stuff, games like balatro and gambonaza have very mesmorizing sounds"): the
magic ones now ring out in a small hall (hall()), and there are more:
  hover                               a glass tick as the pointer finds a button
  tick                                the gold counter rolling (the game raises its pitch as it climbs)
  patron                              a patron paying in: a chime and a shimmer (pitched up for each one in a row)
  shuffle, arrive                     the deck riffled for a game; a new dealer sitting down (whoosh, harp, gong)
  glamour, reroll, sell, sparkle      a card changed by a charm; the market restocked; something sold; fairy dust
and the dealers' voices: four kinds of babble, six syllables each, written as audio/gt_v_<kind>_<1..6>.ogg (main.gd
plays a random take): chime (bright and bell-like), reed (nasal, sing-song), hum (low and throaty) and whisper
(breath). The game strings a few together for each line, one syllable for every few letters.
Run from the repo root: python3 -I tools/dev/gloaming_sounds.py   (needs numpy, scipy and ffmpeg)
"""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import lfilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
rng = np.random.default_rng(912)


def t_of(sec): return np.arange(int(SR * sec)) / SR
def noise(sec): return rng.uniform(-1, 1, int(SR * sec))
def lowpass(x, a): return lfilter([a], [1, a - 1], x)
def highpass(x, a): return x - lowpass(x, a)
def hz(m): return 440.0 * 2 ** ((m - 69) / 12.0)


def place(dst, x, at, vol=1.0):
    i = int(at * SR); n = min(len(x), len(dst) - i)
    if n > 0: dst[i:i + n] += x[:n] * vol
    return dst


def bell(f, sec=0.9, decay=5.0):
    t = t_of(sec)
    v = np.sin(2 * np.pi * f * t) * np.exp(-decay * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-decay * 1.6 * t) \
        + 0.2 * np.sin(2 * np.pi * 4.2 * f * t) * np.exp(-decay * 3 * t)
    return v * np.minimum(1.0, t / 0.003)


def pluck(f, sec=0.7, decay=3.0):
    t = t_of(sec)
    return sum(np.sin(2 * np.pi * k * f * t) * np.exp(-(decay + 1.6 * k) * t) / k for k in range(1, 6)) * np.minimum(1.0, t / 0.004)


def clink(f=3200, sec=0.12):
    t = t_of(sec)
    return (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 1.47 * t) + 0.3 * np.sin(2 * np.pi * f * 2.09 * t)) * np.exp(-45 * t)


def swish(sec, lo, hi, vol=1.0):
    t = t_of(sec)
    x = noise(sec)
    y = np.empty_like(x); v = 0.0
    a = lo + (hi - lo) * (t / sec)
    for i, s in enumerate(x):
        v += (s - v) * a[i]; y[i] = v
    return highpass(y, 0.02) * np.sin(np.pi * t / sec) ** 1.5 * vol


def thud(f=90, sec=0.2):
    t = t_of(sec)
    return np.sin(2 * np.pi * (f * t + 60 * (1 - np.exp(-30 * t)) / 30)) * np.exp(-22 * t)


def save(name, x, peak=0.6):
    x = x - np.mean(x)
    x = x / (np.abs(x).max() + 1e-9) * peak
    fo = min(len(x) // 3, int(SR * 0.02)); x[-fo:] *= np.linspace(1, 0, fo)
    with wave.open(os.path.join(ROOT, "audio", "gt_" + name + ".wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    return name


def hall(x, sec=1.6, mix=0.35, seed=3):
    """A small, bright hall: the dry sound plus a decaying noise tail convolved onto it (a longer file)."""
    r = np.random.default_rng(seed)
    n = int(SR * sec); t = np.arange(n) / SR
    ir = r.uniform(-1, 1, n) * np.exp(-6.9 * t / sec)
    ir = lowpass(ir, 0.35); ir[:int(0.01 * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    m = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    out = wet * mix * 2.5; out[:len(x)] += x
    return out


def shimmer(sec, lo, hi, n=14, seed=5):
    """A run of tiny random bells climbing (or falling) from lo to hi midi: fairy dust."""
    r = np.random.default_rng(seed)
    x = np.zeros(int(SR * (sec + 0.6)))
    for k in range(n):
        m = lo + (hi - lo) * k / max(1, n - 1) + float(r.uniform(-1.5, 1.5))
        place(x, bell(hz(m), 0.5, 9.0), sec * k / n + float(r.uniform(0, 0.02)), float(r.uniform(0.35, 0.8)))
    return x


VOWELS = [(800, 1200), (500, 1900), (300, 2300), (520, 900), (330, 800), (650, 1700)]
HEE, HA, HO, MM = (330, 2300), (800, 1250), (500, 850), (260, 900)


def syllable(f0, vowel, kind, sec, seed, vib=0.0, glide=0.12, breath=0.0, onset=None):
    """One syllable of fae babble: a consonant tick, then a voiced (or breathed) vowel that slides in pitch.
    kind: chime (bell-like), reed (nasal, hollow), hum (low, a little growl), whisper (all breath)."""
    r = np.random.default_rng(seed)
    t = t_of(sec)
    slide = glide if glide < 0 else float(r.uniform(-glide, glide))     # (a negative glide: a set fall)
    pitch = f0 * (1 + slide * t / sec) * (1 + vib * np.sin(2 * np.pi * 6.0 * t))
    if kind == "hum":
        pitch = pitch * (1 + 0.03 * np.sin(2 * np.pi * 28 * t))          # a little growl
    ph = 2 * np.pi * np.cumsum(pitch) / SR
    f1, f2 = vowel
    v = np.zeros_like(t)
    for h in range(1, 24):
        fh = f0 * h
        if fh > 9000: break
        a = np.exp(-((fh - f1) / 160.0) ** 2) + 0.7 * np.exp(-((fh - f2) / 220.0) ** 2) + 0.12 / h
        if kind == "reed":
            a *= 1.5 if h % 2 else 0.35                                    # hollow, nasal
            a += 0.4 * np.exp(-((fh - 2600) / 300.0) ** 2)
        v += a * np.sin(h * ph)
    if kind == "chime":
        v = 0.6 * v + 0.9 * np.sin(2 * ph) * np.exp(-9 * t) + 0.3 * np.sin(2 * np.pi * 3.01 * f0 * t) * np.exp(-14 * t)
    v = v / (np.abs(v).max() + 1e-9)
    if kind == "whisper" or breath > 0:
        nz = r.uniform(-1, 1, len(t))
        X = np.fft.rfft(nz); fr = np.fft.rfftfreq(len(t), 1 / SR)
        X *= np.exp(-((fr - f1 * 1.2) / 260.0) ** 2) + 0.8 * np.exp(-((fr - f2 * 1.1) / 380.0) ** 2) + 0.15 * np.exp(-((fr - 5500) / 1500.0) ** 2)
        air = np.fft.irfft(X, len(t)); air /= np.abs(air).max() + 1e-9
        mix = 0.88 if kind == "whisper" else breath
        v = air * mix + v * (1 - mix)
    shape = np.sin(np.pi * np.minimum(1.0, t / sec)) ** 0.6
    v = v * shape
    if onset is None:
        onset = int(r.integers(0, 3))                                      # straight in, t/k, or s
    lead = np.zeros(0)
    if onset == 1:
        lead = highpass(noise(0.014), 0.5) * np.exp(-260 * t_of(0.014)) * 0.6
    elif onset == 2:
        lead = highpass(noise(0.045), 0.7) * np.sin(np.pi * t_of(0.045) / 0.045) * 0.25
    elif onset == 3:                                                       # the Weaver's click
        lead = np.concatenate([clink(2400, 0.02) * 0.5, np.zeros(int(SR * 0.012))])
    return np.concatenate([lead, v])


# Each dealer's own voice (10 Dec, Zachary: "i think each dealer should have a slightly different voice"):
# kind, f0 range, syllable length, vibrato, how far the pitch slides, breath, how they laugh.
DEALER_VOICES = {
    "sorrel":      ("chime",   (500, 600), 0.08, 0.00, 0.12, 0.00, "giggle"),    # bright, friendly
    "thorn_queen": ("reed",    (290, 340), 0.10, 0.02, 0.08, 0.05, "titter"),    # haughty, clipped
    "winter_king": ("hum",     (100, 125), 0.13, 0.00, 0.05, 0.30, "hoho"),      # slow, deep, frosty breath
    "glamourer":   ("chime",   (370, 430), 0.10, 0.03, 0.10, 0.10, "purr"),      # silky, a little vibrato
    "puck":        ("chime",   (640, 800), 0.065, 0.00, 0.30, 0.00, "cackle"),   # fast and jumpy
    "moth_queen":  ("whisper", (200, 240), 0.11, 0.00, 0.08, 0.00, "sigh"),      # soft as dust
    "piper":       ("reed",    (420, 520), 0.085, 0.02, 0.25, 0.00, "trill"),    # sing-song
    "spider":      ("whisper", (160, 190), 0.09, 0.00, 0.06, 0.00, "click"),     # dry clicks between words
    "coin_hag":    ("hum",     (150, 190), 0.10, 0.04, 0.15, 0.15, "cackle"),    # crackly, greedy
    "changeling":  ("reed",    (250, 520), 0.08, 0.01, 0.35, 0.05, "giggle"),    # never the same voice twice
    "queen":       ("chime",   (540, 640), 0.10, 0.04, 0.10, 0.05, "giggle"),    # the final boss: sweet, bell-like, all smiles
    "shadow_queen": ("hum",    (85, 110), 0.12, 0.06, 0.22, 0.35, "cackle"),    # ... and what's under it
    # the full version's dealers (12 Dec), as their packs arrive
    "brollachan":  ("whisper", (130, 165), 0.11, 0.02, 0.18, 0.00, "sigh"),      # a voice out of smoke, low and breathy
    "mirror_maid": ("chime",   (460, 560), 0.09, 0.02, 0.08, 0.05, "titter"),    # glassy and precise
    "huntress":    ("reed",    (330, 400), 0.085, 0.02, 0.15, 0.10, "trill"),    # brisk, a hunting call in it
    "spinner":     ("hum",     (210, 260), 0.10, 0.03, 0.10, 0.08, "purr"),      # warm, unhurried, a little hum of the wheel
    "bean_nighe":  ("whisper", (175, 215), 0.115, 0.03, 0.12, 0.10, "sigh"),     # low and mournful, by the water
    "glaistig":    ("reed",    (360, 450), 0.085, 0.03, 0.20, 0.05, "giggle"),   # sweet and coaxing, with a bleat in it
    "cailleach":   ("hum",     (140, 175), 0.12, 0.02, 0.06, 0.30, "cackle"),    # old and cold, breath like wind
    "morrigan":    ("reed",    (230, 280), 0.10, 0.04, 0.12, 0.15, "cackle"),    # a war-queen's voice, crow-rough
    "erl_queen":   ("chime",   (300, 360), 0.105, 0.03, 0.10, 0.20, "titter"),   # cool and clear, a horn-call in the distance
    "moth_empress": ("whisper", (250, 300), 0.10, 0.03, 0.10, 0.05, "sigh"),     # soft and warm as lamplight, powdery
}


def dealer_takes(who):
    kind, (lo, hi), sec, vib, glide, breath, laugh = DEALER_VOICES[who]
    seed0 = sum(map(ord, who)) * 7
    out = {}
    talk = []
    for k in range(6):
        r = np.random.default_rng(seed0 + k)
        f0 = float(r.uniform(lo, hi))
        x = syllable(f0, VOWELS[(k * 5 + len(who)) % len(VOWELS)], kind, sec * float(r.uniform(0.85, 1.2)), seed0 + k,
                     vib, glide, breath, 3 if who == "spider" and k % 2 == 0 else None)
        talk.append(hall(lowpass(x, 0.5), 0.5, 0.18, k))
    out["v"] = talk
    mid = (lo + hi) / 2
    # the laugh: a run of short "hee"/"ha" syllables with breath between, shaped per dealer
    r = np.random.default_rng(seed0 + 50)
    pattern = {"giggle": (6, 0.065, 0.045, HEE, [1.0, 1.08, 1.12, 1.06, 1.0, 0.94]),
               "titter": (4, 0.06, 0.05, HEE, [1.05, 1.0, 0.98, 0.95]),
               "hoho": (3, 0.14, 0.09, HO, [1.0, 0.97, 0.9]),
               "purr": (4, 0.09, 0.04, HA, [1.0, 1.04, 0.98, 0.92]),
               "cackle": (7, 0.06, 0.035, HA, [1.3, 1.25, 1.2, 1.15, 1.1, 1.05, 0.95]),
               "sigh": (3, 0.12, 0.07, HA, [1.0, 0.95, 0.9]),
               "trill": (6, 0.055, 0.03, HEE, [1.0, 1.12, 1.0, 1.12, 1.0, 1.2]),
               "click": (5, 0.06, 0.05, HEE, [1.0, 0.98, 1.0, 0.96, 0.92])}[laugh]
    n, syl, gap, vowel, contour = pattern
    x = np.zeros(int(SR * (n * (syl + gap) + 0.6)))
    for k in range(n):
        f = mid * contour[k] * float(r.uniform(0.97, 1.03))
        s_ = syllable(f, vowel, kind, syl, seed0 + 60 + k, vib, 0.1, max(breath, 0.25), 3 if laugh == "click" else 0)
        place(x, s_, k * (syl + gap), 1.0 - 0.06 * k)
        place(x, lowpass(highpass(noise(gap), 0.3), 0.4) * np.sin(np.pi * t_of(gap) / gap) * 0.15, k * (syl + gap) + syl)
    out["laugh"] = [hall(x, 0.9, 0.22, 7)]
    # a gasp (they bust, or you hit big): a sharp breath in that catches on a vowel
    g = np.zeros(int(SR * 0.5))
    inh = highpass(noise(0.18), 0.3) * np.linspace(0.1, 1, int(SR * 0.18)) ** 2
    place(g, lowpass(inh, 0.5), 0.0, 0.6)
    place(g, syllable(mid * 1.25, HA, kind, 0.11, seed0 + 80, vib, 0.25, max(breath, 0.4), 0), 0.16, 0.9)
    out["gasp"] = [hall(g, 0.7, 0.2, 8)]
    # a "hmph" (you won): a short shut-mouth hum through the nose, falling
    out["hmph"] = [hall(syllable(mid * 0.85, MM, kind if kind != "whisper" else "hum", 0.16, seed0 + 90, 0.0, -0.25, 0.3, 0), 0.6, 0.18, 9)]
    return out


def save_take(name, x, peak=0.5):
    """An .ogg take, audio/<name>.ogg (main.gd picks one of a name's takes at random)."""
    x = x - np.mean(x)
    x = x / (np.abs(x).max() + 1e-9) * peak
    fo = min(len(x) // 3, int(SR * 0.01)); x[-fo:] *= np.linspace(1, 0, fo)
    tmp = os.path.join(ROOT, "audio", name + ".tmp.wav")
    with wave.open(tmp, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "5", os.path.join(ROOT, "audio", name + ".ogg")], check=True)
    os.remove(tmp)


def voices(only=None):
    made = []
    for who in DEALER_VOICES:
        if only and who not in only:
            continue
        takes = dealer_takes(who)
        for k, x in enumerate(takes["v"]):
            save_take("gt_v_%s_%d" % (who, k + 1), x, 0.45 if DEALER_VOICES[who][0] != "whisper" else 0.4)
        for what in ("laugh", "gasp", "hmph"):
            save_take("gt_%s_%s" % (what, who), takes[what][0], 0.5)
        made.append(who)
    return made


def add(a, b):
    """Two sounds of different lengths, together."""
    out = np.zeros(max(len(a), len(b))); out[:len(a)] += a; out[:len(b)] += b
    return out


def run(notes, gap, make, tail=0.8, vols=None):
    out = np.zeros(int(SR * (gap * len(notes) + tail)))
    for k, m in enumerate(notes):
        place(out, make(hz(m)), k * gap, 1.0 if vols is None else vols[k])
    return out


def glide_tone(f0, f1, sec, harm=3, decay=3.0):
    t = t_of(sec)
    f = f0 * (f1 / f0) ** (t / sec)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(np.sin(k * ph) / k ** 1.5 for k in range(1, harm + 1)) * np.exp(-decay * t) * np.minimum(1, t / 0.005)


def wood(f, sec=0.18):
    """A marimba-ish knock."""
    t = t_of(sec)
    return (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 3.9 * t) * np.exp(-30 * t)) * np.exp(-18 * t)


def chirp(f0, f1, sec, vol=1.0):
    return glide_tone(f0, f1, sec, 2, 6.0) * np.sin(np.pi * t_of(sec) / sec) * vol


def buzz(f, sec, rate=180.0):
    t = t_of(sec)
    saw = 2 * ((f * t) % 1.0) - 1
    return lowpass(saw * (0.6 + 0.4 * np.sin(2 * np.pi * rate * t)), 0.25) * np.sin(np.pi * t / sec)


def flutter(sec, rate=24.0, bright=0.4):
    t = t_of(sec)
    return lowpass(noise(sec), bright) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * rate * t))) * np.sin(np.pi * t / sec)


def mix(length, *parts):
    """parts: (sound, at seconds, volume)."""
    x = np.zeros(int(SR * length))
    for snd, at, vol in parts:
        place(x, snd, at, vol)
    return x


# Each spell its own sound (10 Dec, Zachary: "the spells - patreons - play options all need their own effects not all
# the same ting noise"): what the spell does, said in sound.
def spell_sounds():
    o = {}
    # Flip: a card spun over, and the note turns upside down (high to low glass)
    o["sp_flip"] = mix(1.0, (swish(0.25, 0.05, 0.6), 0.0, 0.7), (glide_tone(hz(88), hz(76), 0.35, 3, 4.0), 0.05, 0.6),
                       (glide_tone(hz(64), hz(76), 0.35, 3, 4.0), 0.12, 0.5), (bell(hz(83), 0.6, 6.0), 0.3, 0.5))
    # Redraw: the card whisked back into the shoe, a fresh one out, a little rising pluck
    o["sp_redraw"] = mix(1.0, (swish(0.18, 0.4, 0.05), 0.0, 0.7), (swish(0.14, 0.05, 0.5), 0.2, 0.7),
                         (run([74, 79, 83], 0.05, lambda f: pluck(f, 0.5, 5.0), 0.4), 0.28, 0.6))
    # Peek: an eye opening, an airy rising "pling"
    o["sp_peek"] = mix(1.0, (glide_tone(hz(84), hz(96), 0.3, 1, 3.0), 0.0, 0.5), (bell(hz(96), 0.7, 5.0), 0.25, 0.6),
                       (swish(0.3, 0.02, 0.15, 0.4), 0.0, 1.0))
    # Echo: one bell, and its echoes fading off left and right
    x = np.zeros(int(SR * 1.4))
    for k in range(6):
        place(x, bell(hz(86), 0.6, 6.0), k * 0.13, 0.9 * 0.62 ** k)
    o["sp_echo"] = x
    # Nudge: a wooden knock and a push across the table
    o["sp_nudge"] = mix(0.8, (wood(220), 0.0, 0.9), (wood(330), 0.09, 0.7), (swish(0.3, 0.05, 0.4, 0.8), 0.12, 1.0),
                        (bell(hz(79), 0.4, 8.0), 0.35, 0.4))
    # Ward: a low hum rising into a shield's ring
    t = t_of(0.8)
    hum = sum(np.sin(2 * np.pi * hz(50) * k * t) / k for k in (1, 2, 3)) * np.sin(np.pi * t / 0.8) * 0.5
    o["sp_ward"] = mix(1.2, (hum, 0.0, 0.8), (bell(hz(74), 1.0, 3.0), 0.25, 0.6), (bell(hz(81), 1.0, 3.0), 0.27, 0.5))
    # Trim: snip-snip, and the card's sparkle falls away
    snip = highpass(noise(0.02), 0.6) * np.exp(-200 * t_of(0.02))
    o["sp_trim"] = mix(1.0, (add(snip, clink(4200, 0.03) * 0.4), 0.0, 1.0), (add(snip, clink(3800, 0.03) * 0.4), 0.08, 1.0),
                       (shimmer(0.35, 96, 80, 8, 21), 0.12, 0.5))
    # Tithe: a coin dropped into a pouch, and a little gold bell
    o["sp_tithe"] = mix(0.9, (clink(3000, 0.12), 0.0, 0.8), (lowpass(noise(0.05), 0.2) * np.exp(-60 * t_of(0.05)), 0.08, 0.8),
                        (bell(hz(91), 0.6, 5.0), 0.15, 0.6), (bell(hz(95), 0.6, 5.0), 0.22, 0.5))
    # Glimpse: a reversed shimmer swelling up, then the card's face rings out
    sw = shimmer(0.4, 84, 100, 10, 23)[::-1][-int(SR * 0.45):]
    o["sp_glimpse"] = mix(1.0, (sw, 0.0, 0.6), (bell(hz(88), 0.7, 4.0), 0.42, 0.7), (bell(hz(95), 0.7, 4.0), 0.44, 0.4))
    # Switch: two cards sliding past each other, a swap of bells high and low
    o["sp_swap"] = mix(1.0, (swish(0.2, 0.1, 0.6, 0.8), 0.0, 1.0), (swish(0.2, 0.6, 0.1, 0.8), 0.1, 1.0),
                       (bell(hz(84), 0.5, 6.0), 0.12, 0.6), (bell(hz(77), 0.5, 6.0), 0.22, 0.6))
    # Hush: a long soft "shh" and a low, settling chime
    shh = highpass(noise(0.7), 0.3) * np.sin(np.pi * t_of(0.7) / 0.7) ** 2 * 0.5
    o["sp_hush"] = mix(1.3, (shh, 0.0, 0.8), (glide_tone(hz(67), hz(60), 0.9, 2, 2.0), 0.15, 0.6), (bell(hz(72), 0.9, 3.0), 0.3, 0.4))
    # Goldleaf: leaf-light shimmer falling, gold pressed on with a bright ring
    o["sp_goldleaf"] = mix(1.1, (shimmer(0.5, 100, 86, 12, 51), 0.0, 0.6), (clink(3600, 0.1), 0.35, 0.7), (bell(hz(91), 0.7, 4.0), 0.37, 0.6),
                           (bell(hz(98), 0.7, 4.0), 0.4, 0.4))
    # a dark seal taking hold: a low fall into shadow
    o["dark"] = mix(1.2, (glide_tone(hz(62), hz(43), 0.8, 4, 2.0), 0.0, 0.8), (shimmer(0.5, 84, 66, 10, 25), 0.05, 0.4),
                    (swish(0.5, 0.2, 0.02, 0.6), 0.0, 1.0))
    return {k: (hall(v, 1.3, 0.3), 0.5) for k, v in o.items()}


# Each patron a sound of its own creature or charm, short enough to string several together.
def patron_sounds():
    o = {}
    o["pt_magpie"] = mix(0.6, (chirp(2400, 3200, 0.06), 0.0, 1), (chirp(2600, 2200, 0.05), 0.08, 1), (chirp(2400, 3400, 0.07), 0.15, 1), (clink(3600), 0.25, 0.5))
    o["pt_hare"] = mix(0.6, (wood(500, 0.1), 0.0, 0.8), (wood(660, 0.1), 0.1, 0.8), (pluck(hz(84), 0.4), 0.2, 0.6))
    o["pt_bee"] = mix(0.7, (buzz(220, 0.35), 0.0, 0.6), (bell(hz(91), 0.4, 6.0), 0.25, 0.6))
    o["pt_fox"] = mix(0.7, (glide_tone(hz(76), hz(71), 0.25, 3, 4.0), 0.0, 0.8), (glide_tone(hz(71), hz(79), 0.25, 3, 4.0), 0.18, 0.7))
    o["pt_owl"] = mix(0.9, (glide_tone(hz(64), hz(62), 0.28, 2, 3.0) * np.sin(np.pi * t_of(0.28) / 0.28), 0.0, 0.9),
                      (glide_tone(hz(62), hz(60), 0.4, 2, 2.5) * np.sin(np.pi * t_of(0.4) / 0.4), 0.33, 0.8))
    o["pt_moth"] = mix(0.7, (flutter(0.4, 18, 0.2), 0.0, 0.8), (bell(hz(86), 0.4, 6.0), 0.2, 0.4))
    o["pt_firefly"] = mix(0.8, (bell(hz(98), 0.3, 8.0), 0.0, 0.5), (bell(hz(101), 0.3, 8.0), 0.12, 0.4), (bell(hz(105), 0.3, 8.0), 0.24, 0.3))
    o["pt_squirrel"] = mix(0.6, *[(clink(float(2000 + 400 * k), 0.04), 0.035 * k, 0.6) for k in range(6)], (out_coin(), 0.25, 0.6))
    o["pt_toad"] = mix(0.6, (glide_tone(140, 90, 0.18, 5, 6.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 40 * t_of(0.18))), 0.0, 1.0),
                       (glide_tone(130, 85, 0.15, 5, 6.0), 0.22, 0.8))
    o["pt_spider"] = mix(0.6, *[(clink(1800, 0.02), 0.04 * k, 0.5) for k in range(5)], (pluck(hz(52), 0.4), 0.2, 0.8))
    o["pt_wren"] = mix(0.6, *[(chirp(3500 + 300 * (k % 2), 4200, 0.03), 0.035 * k, 0.8) for k in range(7)])
    o["pt_mouse"] = mix(0.5, (chirp(3800, 4400, 0.05), 0.0, 0.8), (chirp(4000, 3600, 0.05), 0.08, 0.7))
    o["pt_dragonfly"] = mix(0.6, (flutter(0.3, 60, 0.5), 0.0, 0.6), (bell(hz(93), 0.3, 7.0), 0.15, 0.5), (bell(hz(100), 0.3, 7.0), 0.22, 0.4))
    o["pt_thorn"] = mix(0.6, *[(highpass(noise(0.015), 0.5) * np.exp(-200 * t_of(0.015)), 0.03 * k, 0.6) for k in range(5)], (bell(hz(90), 0.4, 6.0) * 1.0, 0.15, 0.6))
    o["pt_wisp"] = mix(0.9, (glide_tone(hz(79), hz(91), 0.6, 1, 1.5) * np.sin(np.pi * t_of(0.6) / 0.6), 0.0, 0.7))
    o["pt_banshee"] = mix(0.9, (glide_tone(hz(84), hz(76), 0.7, 3, 1.5) * np.sin(np.pi * t_of(0.7) / 0.7) * (1 + 0.1 * np.sin(2 * np.pi * 6 * t_of(0.7))), 0.0, 0.6))
    o["pt_kelpie"] = mix(0.7, *[(glide_tone(float(400 + 150 * k), float(900 + 200 * k), 0.05, 1, 20.0), 0.06 * k, 0.6) for k in range(4)], (swish(0.3, 0.1, 0.3, 0.5), 0.0, 1.0))
    o["pt_pixie"] = mix(0.6, *[(bell(hz(m), 0.2, 12.0), 0.045 * k, 0.6) for k, m in enumerate([96, 100, 98, 103, 101])])
    t = t_of(0.5)
    o["pt_redcap"] = mix(0.6, (sum(np.sin(2 * np.pi * 180 * r_ * t) * np.exp(-(8 + 4 * r_) * t) / r_ for r_ in (1.0, 2.7, 5.4)), 0.0, 0.8), (thud(80, 0.2), 0.0, 0.6))
    o["pt_crow"] = mix(0.6, (buzz(330, 0.16, 60) * 1.0, 0.0, 0.8), (buzz(300, 0.18, 60), 0.2, 0.7))
    o["pt_hobgoblin"] = mix(0.6, (wood(160, 0.2), 0.0, 1.0), (wood(140, 0.2), 0.12, 0.9), (wood(190, 0.15), 0.24, 0.8))
    o["pt_jay"] = mix(0.5, (chirp(2200, 1600, 0.1), 0.0, 0.9), (chirp(2300, 1700, 0.1), 0.13, 0.8))
    o["pt_weasel"] = mix(0.5, *[(chirp(2800, 2400, 0.03), 0.04 * k, 0.6) for k in range(5)])
    # the charm patrons (10 Dec): the bowerbird's clicks and a trinket's chime; the Fetch, a voice and its echo, lower
    o["pt_bowerbird"] = mix(0.6, *[(wood(900 + 120 * k, 0.05), 0.05 * k, 0.6) for k in range(4)], (bell(hz(93), 0.4, 6.0), 0.22, 0.6), (clink(3400, 0.1), 0.24, 0.5))
    o["pt_moonhare"] = mix(0.9, (wood(560, 0.08), 0.0, 0.6), (wood(700, 0.08), 0.08, 0.6), (bell(hz(84), 0.6, 4.0), 0.16, 0.5), (bell(hz(91), 0.6, 4.0), 0.24, 0.45), (bell(hz(96), 0.6, 4.0), 0.32, 0.4))
    x = np.zeros(int(SR * 1.2))
    for k in range(4):
        place(x, bell(hz(81), 0.5, 6.0), 0.16 * k, 0.8 * 0.55 ** k)
    o["pt_echo"] = x
    t = t_of(0.9)
    o["pt_horn"] = sum(np.sin(2 * np.pi * hz(48) * k * t * (1 + 0.004 * np.sin(2 * np.pi * 5 * t))) / k ** 1.2 for k in range(1, 7)) * np.minimum(1, t / 0.08) * np.exp(-2.2 * t) * 0.5
    drip = lambda f: glide_tone(f, f * 1.6, 0.08, 1, 30.0)
    # the Leprechaun (11 Dec): coins dropped into his pot, a lid's tock, and a bright two-note C minor wink
    o["pt_leprechaun"] = mix(0.8, *[(clink(2800 + 300 * k, 0.1), 0.04 * k, 0.6) for k in range(4)], (wood(300, 0.1), 0.2, 0.7), (bell(hz(84), 0.4, 6.0), 0.26, 0.5), (bell(hz(91), 0.4, 6.0), 0.34, 0.5))
    # the three that took the old season powers (11 Dec): a cat's purr and chirp, a broom's sweep, a harp's run in C minor
    o["pt_cat"] = mix(0.7, (buzz(38, 0.35, 40.0) * 0.5, 0.0, 0.6), (chirp(700, 1100, 0.12), 0.3, 0.7))
    o["pt_brownie"] = mix(0.7, (swish(0.25, 0.2, 0.6, 0.8), 0.0, 0.8), (wood(500, 0.08), 0.25, 0.6), (bell(hz(79), 0.3, 6.0), 0.32, 0.5))
    o["pt_harper"] = run([72, 75, 79, 84, 87], 0.06, lambda f: pluck(f, 0.8), 0.6)
    o["pt_pool"] = mix(1.4, (drip(900), 0.0, 0.7), (drip(1200), 0.2, 0.5), (shimmer(0.8, 84, 96, 12, 71), 0.1, 0.4),
                       (bell(hz(84), 1.0, 3.0), 0.25, 0.4), (bell(hz(84) * 1.005, 1.0, 3.0), 0.45, 0.3))
    o["pt_fetch"] = mix(1.0, (glide_tone(hz(76), hz(72), 0.4, 3, 3.0), 0.0, 0.6), (glide_tone(hz(64), hz(60), 0.5, 3, 2.5), 0.22, 0.6), (shimmer(0.4, 80, 64, 8, 61), 0.2, 0.3))
    return {k: (hall(v, 0.9, 0.22), 0.5) for k, v in o.items()}


def out_coin():
    return add(clink(3100, 0.12), clink(3900, 0.1) * 0.5)


# The table's own moves: each button sounds like what it does.
def option_sounds():
    o = {}
    tap = lowpass(noise(0.03), 0.25) * np.exp(-90 * t_of(0.03))
    o["op_hit"] = mix(0.3, (tap, 0.0, 1.0), (tap, 0.09, 0.8))                               # two taps on the felt: "hit me"
    o["op_stand"] = mix(0.5, (swish(0.22, 0.05, 0.3, 0.8), 0.0, 1.0), (wood(260, 0.12), 0.18, 0.7))  # a wave of the hand
    x = np.zeros(int(SR * 0.6))                                                            # double: a stack of chips, a push
    for k in range(5):
        place(x, clink(float(2400 + 220 * k), 0.08), 0.045 * k, 0.6)
    place(x, thud(120, 0.15), 0.25, 0.6); place(x, bell(hz(86), 0.3, 8.0), 0.27, 0.4)
    o["op_double"] = x
    o["op_split"] = mix(0.6, (swish(0.12, 0.3, 0.9, 1.0), 0.0, 1.0), (tap, 0.12, 1.0), (tap, 0.2, 1.0), (bell(hz(81), 0.3, 8.0), 0.2, 0.3))
    o["op_insure"] = mix(0.8, (bell(hz(69), 0.6, 4.0), 0.0, 0.6), (swish(0.4, 0.02, 0.1, 0.4), 0.0, 1.0))
    o["op_gem_on"] = mix(0.4, (clink(3400, 0.05), 0.0, 0.7), (bell(hz(91), 0.25, 9.0), 0.02, 0.6))
    o["op_gem_off"] = mix(0.3, (clink(2200, 0.05), 0.0, 0.6), (wood(300, 0.08), 0.01, 0.4))
    crumple = np.zeros(int(SR * 0.3))                                                     # trash: a crumple, a lid, a poof
    for k in range(9):
        place(crumple, highpass(noise(0.02), 0.3) * np.exp(-150 * t_of(0.02)), 0.03 * k + float(rng.uniform(0, 0.01)), float(rng.uniform(0.4, 0.9)))
    o["trash"] = mix(1.0, (crumple, 0.0, 0.9), (wood(180, 0.15), 0.28, 0.9), (shimmer(0.3, 86, 70, 7, 31), 0.32, 0.4))
    # the scoring spectacle (10 Dec; Zachary: "like how balatro adds up the points and it kinda makes a spectacle")
    o["score"] = add(bell(hz(81), 0.5, 7.0), 0.6 * pluck(hz(81), 0.4, 6.0))        # one scored step: pitched up a scale
    o["mult"] = mix(1.2, (swish(0.25, 0.05, 0.7, 0.8), 0.0, 1.0), (bell(hz(76), 1.0, 3.0), 0.2, 0.7), (bell(hz(83), 1.0, 3.0), 0.21, 0.6),
                    (bell(hz(88), 1.0, 3.0), 0.22, 0.5), (shimmer(0.3, 88, 100, 8, 41), 0.22, 0.5), (thud(90, 0.2), 0.2, 0.6))
    o["drain"] = mix(0.15, (wood(300, 0.1), 0.0, 0.7), (lowpass(noise(0.02), 0.3) * np.exp(-120 * t_of(0.02)), 0.0, 0.4))
    t = t_of(0.9)
    o["tension"] = sum(np.sin(2 * np.pi * hz(45) * k * t) * np.exp(-(2.5 + k) * t) / k for k in range(1, 7)) * np.minimum(1, t / 0.004)
    o["heart"] = mix(0.5, (thud(55, 0.2), 0.0, 1.0), (thud(50, 0.18), 0.16, 0.7))
    roll = np.zeros(int(SR * 0.8))
    at = 0.0
    k = 0
    while at < 0.62:                                    # a drumroll on the felt, swelling
        place(roll, lowpass(noise(0.025), 0.45) * np.exp(-110 * t_of(0.025)), at, 0.25 + 0.75 * (at / 0.62) ** 1.5)
        at += 0.032 - 0.01 * (at / 0.62); k += 1
    place(roll, thud(100, 0.2), 0.64, 0.9)
    o["roll"] = roll
    coin = lambda: clink(float(rng.uniform(2400, 4200)), 0.14)
    def rain(n, span):
        x = np.zeros(int(SR * (span + 0.3)))
        for k in range(n):
            place(x, coin(), span * k / n + float(rng.uniform(0, 0.02)), float(rng.uniform(0.4, 0.9)))
        return x
    o["pay_1"] = mix(1.0, (run([79, 83, 86], 0.06, lambda f: bell(f, 0.5, 6.0), 0.5), 0.0, 0.8), (rain(6, 0.3), 0.05, 0.5))
    o["pay_2"] = mix(1.4, (run([74, 79, 83, 86, 91], 0.06, lambda f: add(pluck(f, 0.7), 0.5 * bell(f * 2, 0.6)), 0.7), 0.0, 0.8),
                     (rain(12, 0.6), 0.1, 0.5))
    chord = lambda ms, sec: sum(bell(hz(m), sec, 2.5) for m in ms)
    o["pay_3"] = mix(2.0, (run([74, 78, 81, 86, 90, 93], 0.07, lambda f: add(pluck(f, 0.9), 0.5 * bell(f * 2, 0.8)), 0.8), 0.0, 0.8),
                     (chord([86, 90, 93, 98], 1.4), 0.45, 0.35), (rain(20, 1.0), 0.2, 0.5), (shimmer(0.6, 91, 105, 14, 43), 0.45, 0.4))
    t = t_of(2.4)
    choir_pad = sum(np.sin(2 * np.pi * hz(m) * t * (1 + 0.003 * np.sin(2 * np.pi * 5 * t))) for m in (62, 66, 69, 74)) * np.sin(np.pi * np.minimum(1, t / 2.4)) * 0.25
    o["pay_4"] = mix(2.8, (choir_pad, 0.0, 0.7), (run([62, 66, 69, 74, 78, 81, 86, 90, 93], 0.06, lambda f: add(pluck(f, 1.0), 0.5 * bell(f * 2, 0.9)), 1.0), 0.0, 0.8),
                     (chord([86, 90, 93, 98, 102], 1.8), 0.55, 0.4), (rain(34, 1.6), 0.25, 0.55), (shimmer(0.9, 93, 108, 20, 47), 0.55, 0.5), (thud(70, 0.3), 0.55, 0.8))
    o["press"] = mix(0.15, (wood(420, 0.08), 0.0, 0.6), (tap, 0.0, 0.5))                   # any other button: a soft wooden tock
    return {k: (hall(v, 0.6, 0.12), 0.45) for k, v in o.items()}


def sounds():
    out = {}
    # a card leaves the shoe and lands: a short hiss, then a tick on the felt
    x = np.zeros(int(SR * 0.16)); place(x, swish(0.1, 0.08, 0.5), 0.0); place(x, lowpass(noise(0.03), 0.3) * np.exp(-90 * t_of(0.03)), 0.09, 1.2)
    out["card"] = (x, 0.5)
    x = np.zeros(int(SR * 0.26)); place(x, swish(0.16, 0.05, 0.6), 0.0); place(x, lowpass(noise(0.04), 0.25) * np.exp(-70 * t_of(0.04)), 0.17, 1.4)
    out["flip"] = (x, 0.5)
    x = np.zeros(int(SR * 0.25)); place(x, clink(2600), 0.0); place(x, clink(3100), 0.06, 0.8); place(x, clink(2300), 0.11, 0.5)
    out["chip"] = (x, 0.45)
    x = np.zeros(int(SR * 0.9))
    for k in range(11):
        place(x, clink(float(rng.uniform(2400, 4200)), 0.14), 0.04 + k * 0.055 + float(rng.uniform(0, 0.02)), float(rng.uniform(0.5, 1.0)))
    out["coins"] = (x, 0.5)
    x = np.zeros(int(SR * 0.5))
    for k, at in enumerate([0.0, 0.07, 0.13, 0.2, 0.26, 0.34]):
        place(x, lowpass(noise(0.03), 0.4) * np.exp(-80 * t_of(0.03)), at, 1.0 - k * 0.12)
    place(x, thud(160, 0.1), 0.34, 0.5)
    out["dice"] = (x, 0.5)
    # how a game ends
    out["win"] = (run([74, 78, 81, 86], 0.07, lambda f: add(pluck(f, 0.8), 0.4 * bell(f * 2, 0.6))), 0.55)
    x = run([74, 78, 81, 86, 90], 0.075, lambda f: add(pluck(f, 1.0), 0.5 * bell(f * 2, 0.9)), 1.3)
    place(x, bell(hz(98), 1.2, 3.5), 0.42, 0.5); place(x, bell(hz(93), 1.2, 3.5), 0.5, 0.4)
    out["twentyone"] = (x, 0.6)
    out["lose"] = (run([69, 65, 62], 0.13, lambda f: bell(f, 0.9, 4.0), 0.9, [1.0, 0.9, 0.9]), 0.5)
    x = np.zeros(int(SR * 0.8)); place(x, thud(70, 0.3), 0.0, 1.2)
    place(x, run([75, 69, 63], 0.07, lambda f: add(bell(f, 0.5, 7.0), 0.5 * bell(f * 1.06, 0.5, 7.0)), 0.5), 0.03, 0.7)
    out["bust"] = (x, 0.6)
    out["push"] = (run([72, 72], 0.14, lambda f: bell(f, 0.6, 5.0), 0.6, [1.0, 0.7]), 0.4)
    x = np.zeros(int(SR * 0.22)); place(x, thud(110, 0.2), 0.0); place(x, lowpass(noise(0.05), 0.2) * np.exp(-60 * t_of(0.05)), 0.0, 0.8)
    out["stamp"] = (x, 0.55)
    # magic
    t = t_of(0.9)
    sweep = np.sin(2 * np.pi * np.cumsum(700 + 2600 * (t / 0.9) ** 2) / SR) * np.exp(-3 * t) * 0.3
    x = np.zeros(int(SR * 1.2)); place(x, sweep, 0.0)
    for k in range(9):
        place(x, bell(hz(84 + int(rng.integers(0, 5)) * 3 + k), 0.5, 8.0), 0.05 + k * 0.06, 0.45)
    out["spell"] = (x, 0.5)
    x = np.zeros(int(SR * 0.9)); place(x, bell(hz(62), 0.9, 4.0), 0.0); place(x, bell(hz(69), 0.9, 4.0), 0.0, 0.7); place(x, swish(0.5, 0.02, 0.2, 0.5), 0.0)
    out["ward"] = (x, 0.5)
    x = np.zeros(int(SR * 0.8)); place(x, highpass(noise(0.08), 0.5) * np.exp(-40 * t_of(0.08)), 0.0, 1.5)
    for k in range(14):
        place(x, clink(float(rng.uniform(3500, 7000)), 0.1), float(rng.uniform(0.0, 0.45)), float(rng.uniform(0.3, 0.9)))
    out["shatter"] = (x, 0.55)
    # a dealer speaks: five soft syllables, each a voice-like buzz through a moving vowel
    x = np.zeros(int(SR * 0.62))
    for k, (f0, vowel) in enumerate([(210, 700), (236, 1100), (198, 500), (222, 900), (176, 600)]):
        t = t_of(0.085)
        buzz = sum(np.sin(2 * np.pi * f0 * h * t) / h for h in range(1, 9))
        form = sum(np.sin(2 * np.pi * f0 * h * t) * np.exp(-((f0 * h - vowel) / 260.0) ** 2) for h in range(1, 12))
        syl = (0.35 * buzz + form) * np.sin(np.pi * t / 0.085) ** 0.7
        place(x, syl, k * 0.11)
    out["talk"] = (lowpass(x, 0.35), 0.4)
    # the market
    x = np.zeros(int(SR * 1.3)); place(x, bell(hz(88), 1.2, 3.0), 0.0); place(x, bell(hz(93), 1.1, 3.0), 0.16, 0.8)
    out["shop"] = (x, 0.45)
    x = np.zeros(int(SR * 0.6)); place(x, clink(2800), 0.0); place(x, clink(3600), 0.05, 0.8); place(x, bell(hz(91), 0.5, 7.0), 0.08, 0.6)
    out["buy"] = (x, 0.5)
    x = np.zeros(int(SR * 0.9)); place(x, swish(0.3, 0.3, 0.9, 1.0) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 38 * t_of(0.3)))), 0.0)
    place(x, run([81, 85, 88], 0.05, lambda f: bell(f, 0.5, 6.0), 0.5), 0.26, 0.6)
    out["pack"] = (x, 0.5)
    # the big moments
    x = run([62, 66, 69, 74, 78, 81, 86], 0.09, lambda f: add(pluck(f, 1.2), 0.5 * bell(f * 2, 1.0)), 2.0)
    for k, m in enumerate([86, 90, 93]):
        place(x, bell(hz(m), 1.8, 2.5), 0.72 + k * 0.02, 0.6)
    place(x, out["coins"][0], 0.9, 0.5)
    out["house"] = (x, 0.6)
    out["over"] = (run([74, 72, 69, 65, 62], 0.24, lambda f: bell(f, 1.4, 3.0), 1.6, [1.0, 0.9, 0.85, 0.8, 0.9]), 0.5)
    fwd = run([86, 81, 78, 74, 69, 66, 62], 0.07, lambda f: bell(f, 0.9, 4.0), 1.0)
    x = np.concatenate([fwd[::-1][-int(SR * 0.7):], run([62, 69, 74, 81], 0.06, lambda f: add(pluck(f, 1.0), 0.5 * bell(f * 2, 1.0)), 1.2)])
    out["minus21"] = (x, 0.55)
    # 10 Dec: the newer ones
    out["hover"] = (add(clink(5200, 0.06) * 0.6, bell(hz(100), 0.15, 30.0) * 0.4), 0.3)
    out["tick"] = (add(clink(3000, 0.05), bell(hz(96), 0.08, 40.0) * 0.5), 0.4)
    x = np.zeros(int(SR * 0.9)); place(x, bell(hz(84), 0.8, 4.5), 0.0); place(x, bell(hz(91), 0.8, 4.5), 0.03, 0.7)
    place(x, shimmer(0.3, 91, 103, 8, 7), 0.04, 0.5)
    out["patron"] = (hall(x, 1.2, 0.3), 0.5)
    x = np.zeros(int(SR * 0.95))
    at = 0.0
    for k in range(26):                                   # the riffle: ticks speeding up, then the bridge
        place(x, highpass(noise(0.012), 0.4) * np.exp(-300 * t_of(0.012)), at, float(rng.uniform(0.4, 0.9)))
        at += 0.024 - k * 0.0005
    place(x, swish(0.3, 0.03, 0.25, 0.7), at - 0.05); place(x, lowpass(noise(0.03), 0.3) * np.exp(-80 * t_of(0.03)), at + 0.22, 0.9)
    out["shuffle"] = (x, 0.45)
    x = np.zeros(int(SR * 2.6))
    rev = swish(0.8, 0.01, 0.2, 1.0) * np.linspace(0.2, 1.0, int(SR * 0.8)) ** 2
    place(x, rev, 0.0, 0.6)
    place(x, run([62, 65, 69, 72, 74, 77, 81, 84, 86, 89], 0.045, lambda f: pluck(f, 1.2, 2.0), 1.2), 0.55, 0.7)
    t = t_of(2.0); gong = sum(np.sin(2 * np.pi * hz(38) * r_ * t) * np.exp(-(1.2 + r_) * t) / r_ for r_ in (1.0, 2.31, 3.6, 5.1))
    place(x, gong * np.minimum(1.0, t / 0.01), 0.8, 0.8); place(x, shimmer(0.6, 96, 84, 12, 9), 0.85, 0.45)
    out["arrive"] = (hall(x, 2.2, 0.35), 0.55)
    x = np.zeros(int(SR * 1.0))
    t = t_of(0.7); sw = np.sin(2 * np.pi * np.cumsum(500 + 1800 * (t / 0.7)) / SR) * np.sin(np.pi * t / 0.7) * 0.25
    place(x, sw * (1 + 0.5 * np.sin(2 * np.pi * 11 * t)), 0.0); place(x, shimmer(0.55, 79, 98, 12, 11), 0.05, 0.6)
    place(x, bell(hz(93), 0.6, 5.0), 0.6, 0.6)
    out["glamour"] = (hall(x, 1.4, 0.35), 0.5)
    x = np.zeros(int(SR * 0.8))
    for k, m in enumerate([86, 88, 91, 93, 95, 98, 100, 103]):
        place(x, bell(hz(m), 0.3, 12.0), k * 0.035, 0.6)
    place(x, swish(0.35, 0.1, 0.6, 0.5), 0.0); place(x, bell(hz(98), 0.6, 5.0), 0.3, 0.7)
    out["reroll"] = (hall(x, 1.0, 0.25), 0.45)
    x = np.zeros(int(SR * 0.9)); place(x, out["coins"][0][:int(SR * 0.4)], 0.0, 0.8); place(x, shimmer(0.4, 96, 80, 9, 13), 0.1, 0.5)
    out["sell"] = (hall(x, 1.0, 0.25), 0.45)
    out["sparkle"] = (hall(shimmer(0.5, 93, 105, 10, 17), 1.2, 0.35), 0.4)
    out.update(spell_sounds())
    out.update(patron_sounds())
    out.update(option_sounds())
    out.update(spectacle_sounds())
    # the older magic ones, in the same hall
    for name in ["win", "twentyone", "lose", "spell", "ward", "shop", "house", "over", "minus21", "pack"]:
        snd, pk = out[name]
        out[name] = (hall(snd, 1.6, 0.3), pk)
    return out


# The Gilded Queen's face cracking (10 Dec): a ring of breaking gold leaf, a few clinks falling away, a low knock.
def crack():
    x = np.zeros(int(SR * 1.4))
    place(x, highpass(noise(0.05), 0.5) * np.linspace(1, 0, int(SR * 0.05)) ** 2, 0.0, 0.9)
    place(x, thud(70, 0.35), 0.0, 0.6)
    for k, f in enumerate([2600, 3400, 2100, 3900, 2900]):
        place(x, clink(f, 0.1), 0.04 + 0.11 * k + 0.02 * (k % 2), 0.55 - 0.07 * k)
    place(x, shimmer(0.9, 1800, 5200, 10, 12), 0.08, 0.25)
    return hall(x, 1.2, 0.3, 11)


# The full version's new cards (12 Dec; Z: "work on 3", sounds for the new spells, patrons and charms), in the same
# style. Run: python3 -I tools/dev/gloaming_sounds.py full
def crackle(sec, n=40, seed=7):
    r = np.random.default_rng(seed)
    x = np.zeros(int(SR * sec))
    for k in range(n):
        pop = highpass(noise(0.006), 0.4) * np.exp(-600 * t_of(0.006))
        place(x, pop, float(r.uniform(0, sec - 0.01)), float(r.uniform(0.2, 1.0)))
    return x


def full_sounds():
    o = {}
    # Hex: a falling minor chord into shadow, a dry rattle of a curse taking hold
    o["sp_hex"] = mix(1.2, (glide_tone(hz(75), hz(63), 0.5, 3, 3.0), 0.0, 0.6), (glide_tone(hz(70), hz(58), 0.5, 3, 3.0), 0.04, 0.5),
                      (crackle(0.3, 18, 11), 0.15, 0.5), (bell(hz(61), 0.8, 4.0), 0.35, 0.5))
    # Fortune: a coin flipped spinning in the air, then a bright royal fanfare of bells
    o["sp_fortune"] = mix(1.2, *[(clink(3000 + 200 * (k % 2), 0.05), 0.035 * k, 0.4) for k in range(8)],
                          *[(bell(hz(m), 0.6, 5.0), 0.32 + 0.06 * k, 0.6) for k, m in enumerate([84, 88, 91, 96])])
    # Wane: a note sagging down two steps, like a candle dimming
    o["sp_wane"] = mix(1.1, (bell(hz(86), 0.5, 5.0), 0.0, 0.6), (glide_tone(hz(86), hz(82), 0.6, 2, 2.0), 0.08, 0.6),
                       (swish(0.4, 0.3, 0.03, 0.6), 0.1, 1.0))
    # Gancanagh: the love-talker's pennywhistle, a lilting little phrase
    o["pt_gancanagh"] = run([84, 88, 86, 91], 0.08, lambda f: glide_tone(f * 0.98, f, 0.16, 2, 5.0) * np.sin(np.pi * t_of(0.16) / 0.16), 0.4)
    # Salamander: a whoosh of flame and crackle
    o["pt_salamander"] = mix(0.7, (swish(0.35, 0.05, 0.5, 0.9), 0.0, 1.0), (crackle(0.4, 25, 13), 0.05, 0.7), (bell(hz(79), 0.4, 6.0), 0.2, 0.4))
    # Grey Heron: a hoarse low "fraank" and a little splash
    o["pt_heron"] = mix(0.7, (buzz(190, 0.2, 70), 0.0, 0.8), (highpass(noise(0.15), 0.3) * np.exp(-25 * t_of(0.15)), 0.22, 0.5), (glide_tone(900, 1500, 0.06, 1, 30.0), 0.24, 0.5))
    # Cu Sith: the fairy hound's deep bay, two notes
    o["pt_cusith"] = mix(0.9, (glide_tone(hz(50), hz(53), 0.3, 5, 2.5) * np.sin(np.pi * t_of(0.3) / 0.3), 0.0, 0.9),
                         (glide_tone(hz(53), hz(48), 0.4, 5, 2.0) * np.sin(np.pi * t_of(0.4) / 0.4), 0.3, 0.8))
    # Bogle: a goofy boing (a near miss turned harmless)
    o["pt_bogle"] = mix(0.6, (glide_tone(180, 420, 0.25, 3, 4.0) * (1 + 0.5 * np.sin(2 * np.pi * 18 * t_of(0.25))), 0.0, 0.8), (wood(400, 0.1), 0.0, 0.5))
    # Ghillie Dhu: a rustle of leaves, a low reed note
    o["pt_ghillie"] = mix(0.7, (flutter(0.3, 30, 0.6), 0.0, 0.6), (swish(0.3, 0.2, 0.5, 0.6), 0.05, 1.0), (pluck(hz(67), 0.4), 0.2, 0.6))
    # Knocker: a miner's tap-tap-tap on stone, and a nugget's ring
    o["pt_knocker"] = mix(0.7, *[(wood(1200, 0.05), 0.08 * k, 0.8) for k in range(3)], (clink(3300, 0.12), 0.27, 0.6))
    # Hedgehog: a quick snuffle and a pop of a pack
    o["pt_hedgehog"] = mix(0.6, *[(lowpass(noise(0.04), 0.3) * np.sin(np.pi * t_of(0.04) / 0.04), 0.06 * k, 0.8) for k in range(3)], (pluck(hz(88), 0.3), 0.22, 0.5))
    # Clurichaun: a bottle's clink and a hiccup
    o["pt_clurichaun"] = mix(0.7, (clink(2400, 0.12), 0.0, 0.7), (clink(2550, 0.1), 0.06, 0.5), (glide_tone(500, 900, 0.08, 2, 10.0), 0.25, 0.7))
    # Wyrm: a deep rumble and a coin hoard sliding
    o["pt_wyrm"] = mix(0.9, (lowpass(noise(0.5), 0.02) * np.sin(np.pi * t_of(0.5) / 0.5) * 4, 0.0, 0.9), (glide_tone(55, 45, 0.5, 6, 2.0), 0.0, 0.7),
                       *[(clink(2600 + 250 * k, 0.08), 0.25 + 0.03 * k, 0.3) for k in range(5)])
    # the new charms as they go off on a card: a crystal's glass ping, an ember's flare, the moonstone, the rainbow drops
    o["fx_crystal"] = mix(0.8, (clink(5200, 0.15), 0.0, 0.7), (bell(hz(100), 0.6, 4.0), 0.0, 0.6), (bell(hz(107), 0.6, 4.0), 0.05, 0.4))
    o["fx_ember"] = mix(0.8, (swish(0.25, 0.05, 0.4, 0.8), 0.0, 1.0), (crackle(0.3, 14, 17), 0.05, 0.7), (bell(hz(84), 0.4, 6.0), 0.15, 0.4))
    o["fx_moon"] = mix(1.0, (bell(hz(79), 0.9, 3.0), 0.0, 0.5), (bell(hz(86), 0.9, 3.0), 0.12, 0.45), (shimmer(0.4, 86, 98, 8, 91), 0.1, 0.3))
    o["fx_drops"] = mix(1.1, *[(bell(hz(m), 0.5, 6.0), 0.05 * k, 0.55) for k, m in enumerate([84, 86, 88, 91, 93, 96, 98])], (glide_tone(900, 1400, 0.08, 1, 30.0), 0.0, 0.4))
    return {k: (hall(v, 1.0, 0.25), 0.5) for k, v in o.items()}


NEW_ITEMS = ["pack_shake", "pack_burst", "fx_gilt", "fx_clover", "fx_bloom", "fx_silver", "fx_charm"]


# Packs bursting open and card effects going off (10 Dec; Zachary: "a spectacle like balatro with sounds to match",
# "we need animations and sounds for card effects"). All in C minor.
def spectacle_sounds():
    o = {}
    x = np.zeros(int(SR * 0.6))                                    # a pack rattling, faster and faster
    at = 0.0
    while at < 0.42:
        place(x, lowpass(noise(0.02), 0.4) * np.exp(-120 * t_of(0.02)), at, 0.3 + 0.7 * at / 0.42)
        at += 0.06 - 0.09 * at
    place(x, glide_tone(hz(60), hz(72), 0.45, 2, 1.0) * 0.4, 0.0, 0.6)
    o["pack_shake"] = x
    o["pack_burst"] = mix(1.6, (thud(70, 0.3), 0.0, 0.9), (swish(0.4, 0.9, 0.1, 1.0), 0.0, 0.8), (shimmer(0.9, 96, 108, 16, 81), 0.02, 0.6),
                          (bell(hz(84), 1.2, 3.0), 0.02, 0.5), (bell(hz(87), 1.2, 3.0), 0.03, 0.45), (bell(hz(91), 1.2, 3.0), 0.04, 0.4))
    o["fx_gilt"] = mix(0.7, (clink(3800, 0.1), 0.0, 0.8), (bell(hz(96), 0.5, 6.0), 0.02, 0.6), (bell(hz(103), 0.5, 6.0), 0.07, 0.4))
    o["fx_clover"] = mix(0.9, *[(bell(hz(m), 0.4, 7.0), 0.05 * k, 0.6) for k, m in enumerate([84, 87, 91, 96])], (clink(4200, 0.08), 0.2, 0.5))
    o["fx_bloom"] = mix(0.8, (glide_tone(hz(79), hz(84), 0.3, 2, 3.0), 0.0, 0.6), (pluck(hz(91), 0.5), 0.1, 0.5), (shimmer(0.4, 91, 100, 6, 83), 0.1, 0.3))
    o["fx_silver"] = mix(1.0, (bell(hz(91), 0.9, 3.0), 0.0, 0.6), (bell(hz(91) * 1.007, 0.9, 3.0), 0.0, 0.5), (clink(5000, 0.1), 0.0, 0.4))
    o["fx_charm"] = mix(0.8, (swish(0.25, 0.1, 0.6, 0.7), 0.0, 1.0), (bell(hz(87), 0.5, 5.0), 0.12, 0.6), (bell(hz(94), 0.5, 5.0), 0.18, 0.5))
    return {k: (hall(v, 1.0, 0.25), 0.5) for k, v in o.items()}

def splash_sounds():
    """The studio splash's astronaut (Z, 12 Dec: "cute sounds for the jumping into window and waving"). Times are
    from the wave sheet at 60 fps: hop starts at frame 8 (paws on the sill), wave at frame 78."""
    out = {}
    # hop: pit-pat paws on the sill, a little bloop as the helmet peeks up, a springy boing up, a soft tap down
    x = np.zeros(int(SR * 1.6))
    place(x, wood(1250, 0.12), 0.0, 0.55); place(x, wood(1480, 0.12), 0.07, 0.5)
    place(x, chirp(520, 880, 0.14), (24 - 8) / 60, 0.7)
    t = t_of(0.34); f = 330 * (3.0 ** (t / 0.34)) * (1 + 0.035 * np.sin(2 * np.pi * 26 * t))
    boing = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.25 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.exp(-4.5 * t) * np.minimum(1, t / 0.006)
    place(x, boing, (54 - 8) / 60, 0.8)
    place(x, wood(980, 0.1), (78 - 8) / 60, 0.45)
    out["splash_hop"] = (hall(x, 0.8, 0.18), 0.5)
    # wave: a cheery "hi-hi" of two rising chirps, and a few twinkles as the hand swings
    x = np.zeros(int(SR * 1.9))
    place(x, chirp(880, 1320, 0.11), 0.0, 0.8); place(x, chirp(990, 1560, 0.13), 0.15, 0.8)
    for k, (m, at) in enumerate([(88, 0.32), (93, 0.55), (91, 0.8), (96, 1.05)]):
        place(x, bell(hz(m), 0.5, 9.0), at, 0.28 - 0.03 * k)
    out["splash_wave"] = (hall(x, 1.0, 0.25), 0.45)
    return out


if __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "splash":
    print("made:", [save(n, *v) for n, v in splash_sounds().items()])
elif __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "items":
    allsnd = {}
    allsnd.update(spell_sounds()); allsnd.update(patron_sounds()); allsnd.update(spectacle_sounds())
    print("made:", [save(n, *allsnd[n]) for n in NEW_ITEMS])
elif __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "full":
    print("made:", [save(n, *v) for n, v in full_sounds().items()])
elif __name__ == "__main__" and len(sys.argv) > 2 and sys.argv[1] == "voice":
    print("voice takes:", voices(sys.argv[2:]))       # python3 tools/dev/gloaming_sounds.py voice <dealer id> ...
elif __name__ == "__main__" and len(sys.argv) > 1 and sys.argv[1] == "queen":
    save("crack", crack(), 0.6)
    print("voice takes:", voices(["queen", "shadow_queen"]))
elif __name__ == "__main__":
    made = [save(name, x, peak) for name, (x, peak) in sounds().items()]
    print(len(made), "sounds:", ", ".join("gt_" + m for m in made))
    takes = voices()
    print(len(takes), "voice takes:", ", ".join(takes))
