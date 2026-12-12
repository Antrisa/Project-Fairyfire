"""The Gloaming Table's music, in layers (10 Dec 2026; Zachary: "we need some more sounds music effects stuff for
effects and dealers talking, and some magicy sounding stuff, games like balatro and gambonaza have very mesmorizing
sounds and soundtracks").

One slow, swaying loop in D minor (84 bpm, 32 bars, about 91 seconds) split into four stems of exactly the same
length. scripts/music_director.gd plays all four together and turns each up or down with what's happening at the
table (scripts/arcade_cards.gd music_mood()), the way Balatro's one song shifts between the table and the shop:
  gt_stem_base.ogg     always on: a wide, slow pad, a round bass line, a soft brushed beat, fairy dust
  gt_stem_table.ogg    at the table: a hypnotic celesta figure with a swirling echo, and a glass-organ melody
  gt_stem_market.ogg   in the market and on the reward screens: harp and a breathy fae flute, warmer
  gt_stem_tense.ogg    high stakes (late dealers, free play, low on gold): a heartbeat, shaker, tremolo strings, choir
and amb_gloaming.ogg, the room under it all: a low hum of far-off fae voices, glass chimes in a draught, a hearth.
Everything is stereo and loops without a seam (echoes and reverb that run past the end come back in at the start).
Stand-ins built from tones like tools/dev/arcade_music.py; a real stem saved as audio/music/<name>.mp3 replaces one.
Run from the repo root: python3 -I tools/dev/gloaming_music.py   (needs numpy and ffmpeg)
"""
import os, subprocess, wave
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
BPM = 84.0
BEAT = 60.0 / BPM
BAR = 4 * BEAT
BARS = 32
N = int(round(BARS * BAR * SR))
rng = np.random.default_rng(1210)


def hz(m): return 440.0 * 2 ** ((m - 69) / 12.0)
def t_of(sec): return np.arange(int(SR * sec)) / SR
def buf(): return np.zeros((2, N))


def put(dst, x, at, pan=0.0, vol=1.0):
    """Add mono x into the stereo loop at `at` seconds (pan -1 left .. 1 right); wraps round the end."""
    l, r = np.cos((pan + 1) * np.pi / 4) * vol, np.sin((pan + 1) * np.pi / 4) * vol
    i = int(at * SR) % N
    while len(x) > 0:
        k = min(len(x), N - i)
        dst[0, i:i + k] += x[:k] * l
        dst[1, i:i + k] += x[:k] * r
        x = x[k:]
        i = 0


def env(sec, a=0.01, r=0.2):
    t = t_of(sec)
    e = np.minimum(1.0, t / max(a, 1e-4))
    tail = np.clip((sec - t) / max(r, 1e-4), 0.0, 1.0)
    return e * tail


def lp(x, cutoff):
    """Low-pass by FFT (gentle slope above cutoff)."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / np.sqrt(1 + (f / cutoff) ** 4)
    return np.fft.irfft(X, len(x))


def hp(x, cutoff):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / np.sqrt(1 + (cutoff / np.maximum(f, 1e-3)) ** 4)
    return np.fft.irfft(X, len(x))


# ---------------------------------------------------------------- voices
def celesta(f, sec=1.6):
    t = t_of(sec)
    x = np.sin(2 * np.pi * f * t) * np.exp(-2.6 * t) + 0.45 * np.sin(2 * np.pi * 4.0 * f * t) * np.exp(-7 * t) \
        + 0.18 * np.sin(2 * np.pi * 6.97 * f * t) * np.exp(-12 * t) + 0.25 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-4 * t)
    return x * np.minimum(1.0, t / 0.004)


def glass_organ(f, sec):
    """Odd harmonics, two voices a few cents apart, a slow vibrato that fades in: a wobbly, dreamy lead."""
    t = t_of(sec)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1.0, t / 0.6)
    x = np.zeros_like(t)
    for det in (-0.0035, 0.0035):
        ph = 2 * np.pi * np.cumsum(f * (1 + det) * vib) / SR
        for h, a in ((1, 1.0), (3, 0.33), (5, 0.16), (7, 0.07), (2, 0.12)):
            x += a * np.sin(h * ph)
    return x * env(sec, 0.04, min(0.35, sec * 0.5)) * 0.5


def harp(f, sec=2.0):
    t = t_of(sec)
    x = sum(np.sin(2 * np.pi * k * f * t) * np.exp(-(1.6 + 1.3 * k) * t) / k ** 1.2 for k in range(1, 7))
    return x * np.minimum(1.0, t / 0.003)


def flute(f, sec):
    t = t_of(sec)
    vib = 1 + 0.005 * np.sin(2 * np.pi * 4.6 * t) * np.minimum(1.0, t / 0.5)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    tone = np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph)
    breath = lp(rng.uniform(-1, 1, len(t)), f * 2.5) * 0.25 * (0.5 + 0.5 * np.exp(-6 * t))
    return (tone + breath) * env(sec, 0.07, min(0.3, sec * 0.4)) * 0.55


def pad(fs, sec):
    """A slow swell of soft saws (a few detuned voices each), filtered dark."""
    t = t_of(sec)
    out = np.zeros_like(t)
    for f in fs:
        for det in (-0.006, -0.002, 0.003, 0.007):
            ph = 2 * np.pi * f * (1 + det) * t + rng.uniform(0, 6.28)
            out += sum(np.sin(k * ph) / k for k in range(1, 7))
    return out * env(sec, sec * 0.35, sec * 0.45) / (len(fs) * 4)


def bass(f, sec):
    t = t_of(sec)
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) * np.exp(-3 * t) + 0.12 * np.sin(6 * np.pi * f * t) * np.exp(-6 * t)
    return x * env(sec, 0.008, 0.12) * (0.55 + 0.45 * np.exp(-2.2 * t))


def kick(vol=1.0):
    t = t_of(0.35)
    return np.sin(2 * np.pi * (48 * t + 70 * (1 - np.exp(-28 * t)) / 28)) * np.exp(-9 * t) * vol


def brush(sec=0.09, bright=5000):
    n = rng.uniform(-1, 1, int(SR * sec))
    return hp(n, bright) * np.exp(-np.arange(len(n)) / SR * 38)


def twinkle(f):
    t = t_of(0.9)
    return (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-6 * t)) * np.exp(-5 * t) * np.minimum(1, t / 0.002)


def choir(fs, sec):
    """'Ooh': buzzing voices through a low vowel formant, slow swell."""
    t = t_of(sec)
    out = np.zeros_like(t)
    for f in fs:
        for det in (-0.004, 0.0, 0.005):
            vib = 1 + 0.003 * np.sin(2 * np.pi * (4.5 + det * 200) * t)
            ph = 2 * np.pi * np.cumsum(f * (1 + det) * vib) / SR
            for h in range(1, 14):
                fh = f * h
                a = np.exp(-((fh - 380) / 180) ** 2) + 0.5 * np.exp(-((fh - 800) / 250) ** 2) + 0.05 / h
                out += a * np.sin(h * ph)
    return out * env(sec, sec * 0.4, sec * 0.4) / (len(fs) * 3)


def strings_trem(fs, sec):
    t = t_of(sec)
    trem = 0.6 + 0.4 * np.sin(2 * np.pi * (BPM / 60 * 4) * t) ** 2
    out = np.zeros_like(t)
    for f in fs:
        for det in (-0.003, 0.004):
            ph = 2 * np.pi * f * (1 + det) * t
            out += sum(np.sin(k * ph) / k ** 1.4 for k in range(1, 8))
    return out * trem * env(sec, sec * 0.6, 0.3) / (len(fs) * 2)


# ---------------------------------------------------------------- space
def reverb(x, sec=3.2, mix=0.35, bright=4500, seed=0):
    """Circular convolution with a made-up hall (decaying stereo noise, darker as it fades): it loops seamlessly."""
    r = np.random.default_rng(seed)
    n = int(SR * sec)
    t = np.arange(n) / SR
    out = np.empty_like(x)
    for ch in range(2):
        ir = r.uniform(-1, 1, n) * np.exp(-6.9 * t / sec)
        ir = lp(ir, bright) * 0.6 + lp(ir, bright / 4) * 0.4
        ir[:int(0.012 * SR)] = 0                                   # a moment of pre-delay
        ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
        pad_ir = np.zeros(N); pad_ir[:n] = ir
        wet = np.fft.irfft(np.fft.rfft(x[ch]) * np.fft.rfft(pad_ir), N)
        out[ch] = x[ch] + mix * wet * 3.0
    return out


def pingpong(x, delay, fb=0.45, taps=6, tone=3500):
    """Echoes bouncing left and right, each darker: the swirl under the celesta."""
    out = x.copy()
    d = int(delay * SR)
    src = (x[0] + x[1]) * 0.5
    for k in range(1, taps + 1):
        e = np.roll(src, d * k) * fb ** k
        e = lp(e, tone / (1 + 0.4 * k))
        ch = k % 2
        out[ch] += e
        out[1 - ch] += e * 0.25
    return out


# ---------------------------------------------------------------- the song
# Two bars a chord: Dm9, Bbmaj7, Gm9, A7 (sus, then b9). (bass midi, pad notes, arpeggio notes)
CHORDS = [
    (38, [50, 53, 57, 60, 64], [62, 65, 69, 72, 76]),
    (34, [46, 50, 53, 57, 60], [58, 62, 65, 69, 72]),
    (31, [43, 46, 50, 53, 57], [55, 58, 62, 65, 69]),
    (33, [45, 49, 52, 55, 58], [57, 61, 64, 67, 70]),
]


def chord_at(bar): return CHORDS[(bar // 2) % 4]
def at(bar, beat): return bar * BAR + beat * BEAT


def swing(beat):
    """Lazy swing on the off-eighths."""
    frac = beat % 1.0
    return beat + (0.08 if abs(frac - 0.5) < 1e-6 else 0.0)


# melodies: (beat in the 8-bar phrase, midi, length in beats)
TABLE_A = [(0, 69, 1.5), (1.5, 72, .5), (2, 74, 1), (3, 76, 1), (4, 77, 2), (6, 76, 1), (7, 72, 1),
           (8, 74, 3), (11, 69, 1), (12, 70, 1.5), (13.5, 72, .5), (14, 74, 2),
           (16, 70, 1.5), (17.5, 69, .5), (18, 67, 1), (19, 65, 1), (20, 67, 2), (22, 69, 1), (23, 70, 1),
           (24, 69, 3), (27, 73, 1), (28, 76, 1.5), (29.5, 74, .5), (30, 73, 2)]
TABLE_B = [(0, 77, 1.5), (1.5, 76, .5), (2, 74, 1), (3, 81, 1), (4, 79, 2), (6, 77, 1), (7, 76, 1),
           (8, 77, 3), (11, 74, 1), (12, 72, 1.5), (13.5, 74, .5), (14, 77, 2),
           (16, 74, 1.5), (17.5, 72, .5), (18, 70, 1), (19, 69, 1), (20, 70, 1), (21, 74, 1), (22, 79, 2),
           (24, 76, 3), (27, 79, 1), (28, 81, 2), (30, 73, 2)]
MARKET_A = [(0, 74, 2), (2, 69, 2), (4, 72, 3), (7, 69, 1), (8, 74, 2), (10, 77, 2), (12, 76, 4),
            (16, 74, 2), (18, 70, 2), (20, 69, 3), (23, 67, 1), (24, 69, 2), (26, 73, 2), (28, 76, 4)]
MARKET_B = [(0, 77, 1.5), (1.5, 76, .5), (2, 74, 2), (4, 72, 2), (6, 74, 1), (7, 76, 1), (8, 77, 3), (11, 81, 1),
            (12, 79, 2), (14, 77, 2), (16, 79, 2), (18, 77, 1), (19, 74, 1), (20, 70, 4),
            (24, 73, 2), (26, 76, 2), (28, 74, 4)]
ARP = [0, 2, 4, 1, 3, 4, 2, 1]


def stem_base():
    x = buf()
    for bar in range(0, BARS, 2):
        b, notes, _ = chord_at(bar)
        put(x, pad([hz(m) for m in notes], 2 * BAR + 1.2), at(bar, 0) - 0.3, 0.0, 0.55)
    for bar in range(BARS):
        b, _, _ = chord_at(bar)
        # a round, rocking bass: root, the fifth on the "and" of two, the octave, a walk back
        line = [(0, b, 1.3), (1.5, b + 7, 0.45), (2, b + 12, 0.9), (3, b + 7, 0.4), (3.5, b + 10 if bar % 2 else b + 3, 0.4)]
        for beat, m, d in line:
            put(x, bass(hz(m), d * BEAT), at(bar, swing(beat)), 0.0, 0.5)
        if bar % 4 != 0 or bar == 0:
            put(x, kick(0.55), at(bar, 0))
        put(x, kick(0.3), at(bar, 2))
        for e in range(8):
            beat = e * 0.5
            v = 0.16 if e % 2 else 0.1
            if e in (2, 6):
                v = 0.22                                # brushed backbeat
            put(x, brush(0.07 if e % 2 else 0.12, 6000 if e % 2 else 3500), at(bar, swing(beat)), 0.35 if e % 2 else -0.3, v)
    # fairy dust: a few high twinkles drifting about
    for k in range(70):
        bar = int(rng.integers(0, BARS))
        _, _, arp = chord_at(bar)
        m = int(rng.choice(arp)) + 24
        put(x, twinkle(hz(m)), at(bar, float(rng.integers(0, 16)) / 4), float(rng.uniform(-0.9, 0.9)), float(rng.uniform(0.04, 0.09)))
    x = reverb(x, 3.4, 0.32, 5000, 1)
    return x


def stem_table():
    x = buf()
    for bar in range(BARS):
        _, _, arp = chord_at(bar)
        cyc = bar // 8
        up = 12 if cyc == 2 else 0                              # the third pass climbs an octave
        for e in range(8):
            m = arp[ARP[(e + (bar % 2) * 3) % 8]] + up
            v = 0.32 if e % 2 == 0 else 0.22
            put(x, celesta(hz(m), 1.4), at(bar, swing(e * 0.5)), 0.45 if e % 2 else -0.45, v)
    x = pingpong(x, 0.75 * BEAT, 0.5, 6, 4000)
    lead = buf()
    for cyc, phrase in ((1, TABLE_A), (3, TABLE_B)):
        for beat, m, d in phrase:
            put(lead, glass_organ(hz(m), d * BEAT * 0.95 + 0.1), at(cyc * 8, swing(beat)), 0.1, 0.42)
    # a soft bell answering the first pass from far off
    for beat, m, d in TABLE_A[::3]:
        put(lead, celesta(hz(m + 12), 1.2), at(16, swing(beat)), -0.6, 0.12)
    lead = pingpong(lead, 1.5 * BEAT, 0.3, 3, 3000)
    x = reverb(x + lead, 3.6, 0.45, 6000, 2)
    return x


def stem_market():
    x = buf()
    for bar in range(BARS):
        _, notes, arp = chord_at(bar)
        tones = [notes[0] + 12] + arp[:4]
        # broken chords in lilting triplets, rising then falling
        for k in range(12):
            idx = [0, 1, 2, 3, 4, 3, 2, 1, 2, 3, 4, 3][k]
            put(x, harp(hz(tones[idx]), 1.6), at(bar, k / 3.0), -0.5 + idx * 0.25, 0.3 if k % 3 == 0 else 0.2)
    lead = buf()
    for cyc, phrase in ((1, MARKET_A), (3, MARKET_B), (2, [(b, m - 12, d) for b, m, d in MARKET_A[:7]])):
        for beat, m, d in phrase:
            put(lead, flute(hz(m), d * BEAT * 0.92 + 0.08), at(cyc * 8, beat), 0.15, 0.5)
    x = reverb(x + pingpong(lead, BEAT, 0.28, 3, 3000), 3.2, 0.42, 5500, 3)
    return x


def stem_tense():
    x = buf()
    for bar in range(BARS):
        b, notes, arp = chord_at(bar)
        for beat in range(4):                                   # a heartbeat on every beat: lub-dub
            put(x, kick(0.5) * 0.9, at(bar, beat))
            put(x, kick(0.3), at(bar, beat + 0.22))
        for s in range(16):
            v = 0.07 + (0.05 if s % 4 == 2 else 0)
            put(x, brush(0.04, 8000), at(bar, swing(s * 0.25)), 0.6 if s % 2 else -0.6, v)
    for bar in range(0, BARS, 2):
        _, notes, arp = chord_at(bar)
        put(x, strings_trem([hz(arp[0] + 12), hz(arp[2] + 12), hz(arp[4])], 2 * BAR), at(bar, 0), 0.3, 0.22)
        put(x, choir([hz(notes[0] + 12), hz(notes[2] + 12)], 2 * BAR + 0.8), at(bar, 0) - 0.4, -0.3, 0.35)
    x = reverb(x, 3.0, 0.38, 4500, 4)
    return x


def ambience():
    """The room: far-off murmur, a hearth, glass chimes swinging in a draught."""
    x = buf()
    murmur = rng.uniform(-1, 1, N)
    murmur = lp(hp(murmur, 250), 900)
    t = np.arange(N) / SR
    swell = 0.6 + 0.25 * np.sin(2 * np.pi * t / (N / SR) * 3) + 0.15 * np.sin(2 * np.pi * t / (N / SR) * 7 + 1)
    # voices: wobbling vowel bands that come and go
    voices = np.zeros(N)
    for k in range(60):
        f0 = float(rng.uniform(150, 320)); sec = float(rng.uniform(0.8, 2.2))
        tt = t_of(sec)
        ph = 2 * np.pi * np.cumsum(f0 * (1 + 0.05 * np.sin(2 * np.pi * rng.uniform(2, 5) * tt))) / SR
        v = sum(np.sin(h * ph) * np.exp(-((f0 * h - rng.uniform(500, 1100)) / 300) ** 2) for h in range(1, 8))
        v *= np.sin(np.pi * tt / sec) ** 2 * (0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(3, 6) * tt) ** 2)
        i = int(rng.integers(0, N)); n = len(v)
        idx = (np.arange(n) + i) % N
        voices[idx] += v * 0.08
    voices = lp(voices, 1400)
    crackle = np.zeros(N)
    pops = rng.integers(0, N, 900)
    crackle[pops] = rng.uniform(-1, 1, len(pops)) * rng.uniform(0.2, 1.0, len(pops)) ** 2
    crackle = hp(crackle, 1500)
    hearth = lp(rng.uniform(-1, 1, N), 220) * 2.5
    for ch, pan in ((0, -1), (1, 1)):
        x[ch] += murmur * swell * 0.18 + voices * (1.0 + 0.3 * pan) + hearth * 0.25 + crackle * (0.5 if ch == 0 else 0.3)
    for k in range(40):
        m = int(rng.choice([86, 89, 93, 96, 98, 100, 105]))
        put(x, twinkle(hz(m)), float(rng.uniform(0, N / SR)), float(rng.uniform(-0.9, 0.9)), float(rng.uniform(0.05, 0.12)))
    return reverb(x, 2.4, 0.3, 4000, 5)


def save(name, x, peak, folder="music"):
    x = x - x.mean(axis=1, keepdims=True)
    x = np.tanh(x / (np.abs(x).max() + 1e-9) * 1.3) / np.tanh(1.3) * peak
    tmp = os.path.join(ROOT, "audio", folder, name + ".tmp.wav")
    with wave.open(tmp, "wb") as f:
        f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x.T, -1, 1) * 32767).astype(np.int16).tobytes())
    out = os.path.join(ROOT, "audio", folder, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", out], check=True)
    os.remove(tmp)
    print(name, "%.2f s" % (x.shape[1] / SR), "%d KB" % (os.path.getsize(out) // 1024))


if __name__ == "__main__":
    # the stems are mixed against each other here, so their levels stay as written (one shared peak each)
    save("gt_stem_base", stem_base(), 0.62)
    save("gt_stem_table", stem_table(), 0.5)
    save("gt_stem_market", stem_market(), 0.5)
    save("gt_stem_tense", stem_tense(), 0.45)
    save("amb_gloaming", ambience(), 0.5, "")
