"""The Gloaming Table: one theme in four moods (10 Dec 2026). Zachary sent a card game's soundtrack as the feel
he's after ("i dont know how to describe the vibe of the music but try and make oneyourself then we cna put
into suno to enchance"). What was taken from it is only what could be measured: every piece is the same length
and tempo (about 108 bpm with a triplet lilt), mellow and bass-heavy, one tune dressed differently for the table,
the shop, the packs and the hard dealers, so the game can slide from one to another mid-bar. The tune, chords
and sounds here are Claude's own: F minor, a slow gliding lead with a wobble, electric piano, a round bass, a
shuffling kit, tape wow over everything, and bells and harp for the Fae.
  main   the table        everything
  shop   the market       no kick or snare, the tune on bells, brighter
  pack   packs, rewards   no bass or drums: pad, harp and bells
  boss   the hard dealers heavier kit, a driving bass, the lead pushed hard
Each is 24 bars (53.3 s, under a minute so it can be uploaded to Suno for a Cover) and loops without a seam.
A second dressing, "fae" (10 Dec, later: Zachary sent a fairy-forest orchestral piece as the other half of the feel he
wants, "if we cna somehow mix that with like fairy theme music"): the same tune, chords and shuffle, with the lead on
a breathy flute and celesta, harp running through every bar, a wordless choir behind, and a lighter bass. Nothing
of that piece is used; only that it is light in the bass and carried by flute, harp, bells and voices.
Run: python3 -I tools/dev/gloaming_theme_music.py <out folder> [fae]   (needs numpy, scipy and ffmpeg; writes .ogg and .mp3)
"""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import lfilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from arcade_music import SR, put, t_of, hz, bell, pluck, kick, hit

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "Bb": 10, "B": 11}


def midi(name):
    return 12 * (int(name[-1]) + 1) + NOTE[name[:-1]]


def tune(spec):
    out = []
    for word in spec.split():
        n, l = word.split(":")
        out.append((None if n == "." else midi(n), int(l)))
    return out

rng = np.random.default_rng(1210)
BPM = 108.0
STEP = 60.0 / BPM / 3.0          # a triplet: twelve to the bar
BAR = STEP * 12
BARS = 24
CHORDS = {"Fm9": ["F2", "Ab3", "C4", "Eb4", "G4"], "Bb13": ["Bb1", "Ab3", "D4", "G4"], "Dbmaj7": ["Db2", "Ab3", "C4", "F4"],
          "Eb6": ["Eb2", "G3", "Bb3", "C4"], "Cm7": ["C2", "G3", "Bb3", "Eb4"], "C7": ["C2", "E3", "Bb3", "Eb4"],
          "Abmaj7": ["Ab1", "G3", "C4", "Eb4"], "Bbm9": ["Bb1", "Ab3", "Db4", "F4", "C5"]}
A_CH = ["Fm9", "Bb13", "Fm9", "Bb13", "Dbmaj7", "Eb6", "Cm7", "C7"]
B_CH = ["Dbmaj7", "Abmaj7", "Bbm9", "C7", "Dbmaj7", "Eb6", "Fm9", "Fm9"]
A_TUNE = ["C5:6 Eb5:3 F5:3", "D5:6 C5:3 Bb4:3", "Ab4:3 C5:3 Eb5:6", "D5:9 .:3", "F5:6 Eb5:3 C5:3", "Bb4:6 C5:3 Eb5:3", "G5:6 F5:3 Eb5:3", "E5:9 .:3"]
B_TUNE = ["Ab5:6 F5:6", "Eb5:6 C5:6", "Db5:3 F5:3 Bb5:6", "G5:6 E5:6", "F5:3 Ab5:3 C6:6", "Bb5:6 G5:6", "Ab5:3 G5:3 F5:6", "F5:9 .:3"]
FORM = [(A_CH, A_TUNE, 0), (B_CH, B_TUNE, 1), (A_CH, A_TUNE, 2)]


def epiano(f, sec, vol=1.0):
    """An electric piano: a sine bent by another, bright at the hit and round after, with a slow tremolo."""
    t = t_of(sec)
    v = np.sin(2 * np.pi * f * t + 2.2 * np.exp(-9 * t) * np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * 14 * f * t) * np.exp(-30 * t))
    return v * np.exp(-2.4 * t) * np.minimum(1.0, t / 0.004) * np.minimum(1.0, (sec - t) / 0.03) * (1 + 0.18 * np.sin(2 * np.pi * 4.6 * t)) * vol


def bass(f, sec, vol=1.0):
    t = t_of(sec)
    v = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-6 * t) + 0.12 * np.sin(2 * np.pi * 3 * f * t) * np.exp(-10 * t)
    return v * np.minimum(1.0, t / 0.006) * np.minimum(1.0, (sec - t) / 0.03) * np.exp(-1.2 * t) * vol


def saw_pad(fs, sec, vol=1.0):
    """Detuned saws with the top taken off, swelling in and out."""
    t = t_of(sec)
    v = np.zeros_like(t)
    for f in fs:
        for det in (0.994, 1.0, 1.007):
            for h in range(1, 7):
                v += np.sin(2 * np.pi * f * det * h * t + h * det * 3.1) / h ** 1.6
    e = np.minimum(1.0, t / (sec * 0.3)) * np.minimum(1.0, (sec - t) / (sec * 0.3))
    return v * e * vol / (len(fs) * 3)


def choir(fs, sec, vol=1.0):
    """Voices on "ah": each note's overtones weighed towards two vowel bands, slow in and slow out."""
    t = t_of(sec)
    v = np.zeros_like(t)
    for f in fs:
        for det in (0.996, 1.004):
            for h in range(1, 14):
                w = np.exp(-((f * h - 800) / 220.0) ** 2) + 0.7 * np.exp(-((f * h - 1150) / 260.0) ** 2) + 0.25 / h
                v += w * np.sin(2 * np.pi * f * det * h * t + h * 1.7 * det)
    v *= 1 + 0.06 * np.sin(2 * np.pi * 5.1 * t)
    e = np.minimum(1.0, t / (sec * 0.35)) * np.minimum(1.0, (sec - t) / (sec * 0.35))
    return v * e * vol / (len(fs) * 2)


def lead_line(notes, start, hard=False, flute=False):
    """The tune as one unbroken voice: it glides from note to note, wavers once a note has settled, and never quite
    sits in tune (two voices a few cents apart). notes: [(midi or None, steps), ...]. Returns (samples, start)."""
    total = sum(l for _, l in notes) * STEP
    n = int(total * SR)
    pitch = np.zeros(n); gate = np.zeros(n)
    pos = 0.0; last = None
    for m, l in notes:
        i0, i1 = int(pos * SR), int((pos + l * STEP) * SR)
        if m is not None:
            pitch[i0:i1] = m
            g = np.ones(i1 - i0); a = int((0.06 if flute else 0.02) * SR); r = int(0.09 * SR)
            g[:a] = np.linspace(0, 1, a); g[-r:] *= np.linspace(1, 0, r)
            if last is not None:                                  # slide up or down into the new note
                k = min(i1 - i0, int(0.07 * SR))
                pitch[i0:i0 + k] = np.linspace(last, m, k)
            # the waver comes in after a moment
            tt = np.arange(i1 - i0) / SR
            pitch[i0:i1] += 0.22 * np.minimum(1.0, np.maximum(0.0, tt - 0.18) / 0.3) * np.sin(2 * np.pi * 5.4 * tt)
            gate[i0:i1] = g
            last = m
        else:
            pitch[i0:i1] = last if last is not None else 60
        pos += l * STEP
    out = np.zeros(n)
    if flute:                                                    # a flute: nearly a pure tone, and the player's breath
        ph = 2 * np.pi * np.cumsum(hz(pitch)) / SR
        air = rng.uniform(-1, 1, n); air = air - lfilter([0.15], [1, -0.85], air)
        out = 1.6 * np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.1 * np.sin(3 * ph) + 0.16 * air
    else:
        for det in (-0.07, 0.07):
            ph = 2 * np.pi * np.cumsum(hz(pitch + det)) / SR
            out += np.sin(ph) + 0.45 * np.sin(2 * ph) * 0.6 + 0.22 * np.sin(3 * ph) + (0.12 * np.sin(5 * ph) if hard else 0)
    out *= gate
    if hard:
        out = np.tanh(out * 1.8)
    return out, start


def wow(x, cycles=24, depth=0.0022):
    """Tape wow: the whole piece drifts a hair sharp and flat, a whole number of times so the loop still joins."""
    n = len(x)
    t = np.arange(n, dtype=np.float64)
    src = t + depth * n / (2 * np.pi * cycles) * np.sin(2 * np.pi * cycles * t / n)      # (pitch strays by `depth` at most)
    return np.interp(src % n, t, x, period=n)


def mellow(x, a):
    y = np.concatenate([x, x, x])
    y = lfilter([a], [1, a - 1], lfilter([a], [1, a - 1], y))
    return y[len(x):2 * len(x)]


def wrap_echo(x, taps):
    out = x.copy()
    for sec, level in taps:
        out += np.roll(x, int(sec * SR)) * level
    return out


def build(mood, fae=False):
    n = int(BAR * BARS * SR)
    dry = np.zeros(n); wet = np.zeros(n); low = np.zeros(n); kit = np.zeros(n); lead = np.zeros(n)
    for s, (chords, tunes, colour) in enumerate(FORM):
        for b in range(8):
            at = (s * 8 + b) * BAR
            notes = [midi(x) for x in CHORDS[chords[b]]]
            root = notes[0] + (12 if notes[0] < midi("C2") else 0)
            # pad under everything
            put(dry, saw_pad([hz(m) for m in notes[1:]], BAR * 1.2, 0.5 if mood != "pack" else 0.8), at)
            if fae:
                put(wet, choir([hz(m + 12) for m in notes[1:4]], BAR * 1.25, 0.11 if mood != "boss" else 0.07), at)
            # bass
            if mood == "boss":
                for q in range(12):
                    if q % 3 != 1:
                        put(low, bass(hz(root + (12 if q in (5, 11) else 0)), STEP * 0.95, 0.9 if q % 3 == 0 else 0.6), at + q * STEP)
            elif mood != "pack":
                for q, m, l, v in [(0, root, 5, 1.0), (5, root + 12, 1, 0.5), (6, root, 3, 0.85), (9, root + 7, 2, 0.6), (11, root + (10 if b % 2 else 12), 1, 0.5)]:
                    put(low, bass(hz(m), STEP * l * 0.95, v * (0.7 if mood == "shop" else 1.0)), at + q * STEP)
            # electric piano: the chord on the bar, a push before beat four
            if mood != "pack":
                for q, l, v in [(0, 7, 1.0), (8, 3, 0.7)]:
                    for k, m in enumerate(notes[1:]):
                        put(wet, epiano(hz(m), STEP * l, 0.16 * v * (1.3 if mood == "shop" else 1.0)), at + q * STEP + k * 0.008)
            # harp up the chord in triplets (the packs all the way through; elsewhere only the last time round)
            if mood == "pack" or (colour == 2 and mood != "boss") or fae:
                for q in range(12):
                    m = notes[1 + q % (len(notes) - 1)] + 12 * (1 + (q // 6) % 2)
                    put(wet, pluck(hz(m), STEP * 2.5, 0.07 if mood == "pack" else (0.055 if fae else 0.04)), at + q * STEP)
            # the tune
            line = tune(tunes[b])
            if mood in ("main", "boss"):
                x, st = lead_line(line, at, mood == "boss", fae and mood == "main")
                put(lead, x * (0.2 if mood == "main" else 0.16) * (0.8 if fae and mood == "main" else 1.0), st)
                if fae and mood == "boss":                         # a flute above the hard lead
                    x2, _ = lead_line([(None if m is None else m + 12, l) for m, l in line], at, False, True)
                    put(lead, x2 * 0.07, st)
            pos = 0
            for m, l in line:
                if m is not None:
                    if mood in ("shop", "pack"):                   # the tune on bells
                        put(wet, bell(hz(m + (12 if mood == "pack" else 0)), max(1.0, STEP * l * 1.4), 0.2), at + pos * STEP)
                    elif colour == 2 or fae:                       # bells an octave up, faintly (fae: every time; else the last)
                        put(wet, bell(hz(m + 12), 1.0, 0.09 if fae else 0.07), at + pos * STEP)
                pos += l
            if b % 4 == 3:
                put(wet, bell(hz(notes[-1] + 24), 2.0, 0.06), at + 9 * STEP)
            # the kit: a shuffle, long-short on every beat
            for beat in range(4):
                q = beat * 3
                if mood in ("main", "boss"):
                    if beat in (0, 2) or (mood == "boss" and beat == 3):
                        put(kit, kick(0.8 if mood == "main" else 1.1), at + q * STEP)
                    if beat in (1, 3):
                        put(kit, hit(0.16, 0.3, 0.45 if mood == "main" else 0.7), at + q * STEP)
                    if mood == "boss" and beat == 3:
                        put(kit, hit(0.1, 0.35, 0.3), at + (q + 2) * STEP)
                if mood != "pack":
                    soft = 0.5 if mood == "shop" else 1.0
                    put(kit, hit(0.05, 0.95, 0.13 * soft), at + q * STEP)
                    put(kit, hit(0.04, 1.0, 0.08 * soft), at + (q + 2) * STEP)
    mix = dry * 0.55 + low * (0.42 if fae else 0.6) + kit * (0.55 if fae else 0.7)
    mix += wrap_echo(wet, [(0.029, 0.3), (0.043, 0.25), (0.071, 0.2), (STEP * 2, 0.22), (STEP * 5, 0.1)])
    mix += wrap_echo(lead, [(STEP * 2, 0.3), (STEP * 5, 0.16), (0.037, 0.2)])
    mix = mellow(mix, {"main": 0.34, "shop": 0.42, "pack": 0.24, "boss": 0.36}[mood] + (0.1 if fae else 0.0))     # take the top off: it wants to be soft
    mix = wow(mix)
    return mix


def save(folder, name, x, peak=0.72):
    x = x - np.mean(x)
    x = np.tanh(x / (np.abs(x).max() + 1e-9) * 1.5) / np.tanh(1.5) * peak
    tmp = os.path.join(folder, name + ".tmp.wav")
    with wave.open(tmp, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", os.path.join(folder, name + ".ogg")], check=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libmp3lame", "-q:a", "2", os.path.join(folder, name + ".mp3")], check=True)
    os.remove(tmp)
    print(name, "%.1f s" % (len(x) / SR))


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    fae = len(sys.argv) > 2 and sys.argv[2] == "fae"
    for mood in ("main", "shop", "pack", "boss"):
        save(out, ("gloaming_fae_" if fae else "gloaming_theme_") + mood, build(mood, fae))
