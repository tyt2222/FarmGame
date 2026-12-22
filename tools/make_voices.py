"""Gera a vozinha dos dialogos: game/assets/sfx/voz_<vogal><n>.ogg, silabas curtas que nao dizem nada.
Uso: python tools/make_voices.py   (precisa do ffmpeg). O tom de cada personagem sai do pitch, em speech.gd.
"""
import os, subprocess
import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "sfx")
VOWELS = {"a": (760, 1250, 2600), "e": (480, 1900, 2600), "i": (310, 2250, 3000), "o": (470, 880, 2500), "u": (330, 720, 2300)}
F0, LONG = 235.0, .105


def syllable(formants, onset, rnd):
    """onset 0: comeca macio, como m; 1: estala, como b ou d."""
    n = int(RATE * LONG)
    t = np.arange(n) / RATE
    f0 = F0 * (1.05 - .10 * t / LONG + .012 * np.sin(2 * np.pi * 27 * t))
    phase = 2 * np.pi * np.cumsum(f0) / RATE
    move = 1 - np.exp(-t / (.022 if onset else .012))       # a boca abre: as ressonancias sobem ate a vogal
    out = np.zeros(n)
    for k in range(1, 26):
        f = k * f0
        gain = 0
        for (c, w, g) in zip(formants, (110, 150, 260), (1.0, .55, .18)):
            c = c * (.62 + .38 * move)
            gain = gain + g / (1 + ((f - c) / w) ** 2)
        out += np.sin(phase * k + rnd.uniform(0, 6.28)) * gain / k ** .35
    env = np.clip(t / (.004 if onset else .014), 0, 1) * np.clip((LONG - t) / .045, 0, 1) ** 1.3
    out *= env
    return out / np.abs(out).max() * .6


for v, formants in VOWELS.items():
    for i in (0, 1):
        s = syllable(formants, i, np.random.default_rng(ord(v) + i))
        raw = (s * 32767).astype("<i2").tobytes()
        path = os.path.join(OUT, "voz_%s%d.ogg" % (v, i))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", path], input=raw, check=True)
print("ok")
