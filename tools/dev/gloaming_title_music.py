"""Glimmerjack's title music (10 Dec 2026).

First pass: a made-up build (a filtered tail, a noise wash, a drum roll and a boom) in front of the table theme.
Zachary: "the intro was a bit harsh compared to the music, and i'm sure the music has a bit of a wind up to use at
the start". It has: Suno's full take of the theme (audio/music/gloaming_table_boss.mp3) opens with eight quiet bars
that wind up into the band coming in. So the title now plays that wind-up as it is, and on the downbeat where the
band comes in (WIND_UP below, found from the beat and the loudness) it goes into the table theme's loop
(audio/music/gloaming_table_main.ogg), with a short blend. Nothing is added on top.

Writes audio/music/gloaming_table_title.ogg: the wind-up, then the whole loop. scripts/music_director.gd goes round
again from the start of the loop (LOOP_FROM = WIND_UP), and the title's animation lands on WIND_UP
(scripts/arcade_cards.gd TITLE_HIT).

The theme is in C minor (found from the notes of both takes). gt_ding.wav, the title's chime, is a C.

    python3 tools/dev/gloaming_title_music.py
"""
import os, subprocess, wave, numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
INTRO = os.path.join(ROOT, "audio/music/gloaming_table_boss.mp3")
LOOP = os.path.join(ROOT, "audio/music/gloaming_table_main.ogg")
OUT = os.path.join(ROOT, "audio/music/gloaming_table_title.ogg")
FS = 48000
WIND_UP = 18.03          # the boss take's first beat (0.19 s) + 32 beats at 107.65 bpm: where the band comes in
BLEND = 0.35


def load(path, ch=2):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "s16le", "-ac", str(ch), "-ar", str(FS), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.int16).astype(np.float32).reshape(-1, ch) / 32768


intro = load(INTRO)
loop = load(LOOP)
cut = int(WIND_UP * FS)
b = int(BLEND * FS)
head = intro[:cut + b].copy()
head[cut:] *= np.cos(np.linspace(0, np.pi / 2, b))[:, None]   # the wind-up's last moment fades under the loop's first
song = np.concatenate([head[:cut], loop])
song[cut:cut + b] += head[cut:]
song[:int(0.05 * FS)] *= np.linspace(0, 1, int(0.05 * FS))[:, None]
song = np.clip(song, -1, 1)
tmp = OUT + ".raw"
(song * 32767).astype(np.int16).tofile(tmp)
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(FS), "-ac", "2", "-i", tmp,
                "-c:a", "libvorbis", "-q:a", "5", OUT], check=True)
os.remove(tmp)
print("LOOP_FROM / TITLE_HIT %.3f; song %.2f s, %d KB" % (WIND_UP, len(song) / FS, os.path.getsize(OUT) // 1024))


# The title's chime (audio/gt_ding.wav): a soft glass bell on C5, the theme's key note. The title plays it up the
# C minor pentatonic (C Eb F G Bb) as the sigil draws and the cards arrive.
def ding():
    sr = 44100
    tt = np.arange(int(sr * 2.4)) / sr
    f0 = 523.25
    x = np.zeros_like(tt)
    for mult, amp, dec in ((1.0, 1.0, 2.2), (2.0, 0.3, 3.5), (3.0, 0.1, 5.5), (4.0, 0.04, 8.0)):
        x += amp * np.sin(2 * np.pi * f0 * mult * tt) * np.exp(-tt * dec)
    x *= np.minimum(1.0, tt / 0.012)                     # a soft strike, not a hard one
    x += 0.12 * np.sin(2 * np.pi * f0 * 0.5 * tt) * np.exp(-tt * 2.5)
    r = np.random.default_rng(4)
    n = int(1.8 * sr); ti = np.arange(n) / sr
    ir = r.uniform(-1, 1, n) * np.exp(-6.9 * ti / 1.8); ir /= np.sqrt(np.sum(ir ** 2))
    m = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)[:len(x)]
    y = 0.8 * x + 0.6 * wet
    y = y / np.abs(y).max() * 0.6
    out = os.path.join(ROOT, "audio/gt_ding.wav")
    with wave.open(out, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes((y * 32767).astype(np.int16).tobytes())
    print("wrote", out)


ding()
