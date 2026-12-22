"""Gera o tema de quando se navega (game/assets/ocean.ogg): uma barcarola em 6/8, no balanco dos remos.

Precisa de numpy e ffmpeg. As caudas dao a volta para o comeco, entao o loop nao tem emenda.
"""
import os
import subprocess

import numpy as np

SR = 44100
EIGHTH = 0.30          # colcheia; um compasso (6 colcheias) dura 1,8 s, como uma remada
BAR = 6 * EIGHTH
CHORDS = {  # baixo, notas do acorde (MIDI)
    "D": (38, [62, 66, 69, 74]), "Bm": (35, [59, 62, 66, 71]), "G": (43, [59, 62, 67, 71]),
    "A": (33, [57, 61, 64, 69]), "F#m": (42, [57, 61, 66, 69]), "Em": (40, [59, 64, 67, 71]),
    "Gm": (43, [58, 62, 67, 70])}
SEA = "D D G D Bm G A A D F#m G D Em A D D".split()      # mare calma
OPEN = "G A F#m Bm G A D D Bm F#m G D Em Gm A A".split()  # alto-mar
SONG = SEA + SEA + OPEN + SEA
# melodia: (colcheia no compasso, nota, duracao em colcheias)
TUNE_SEA = [[(0, 74, 3), (3, 78, 2), (5, 76, 1)], [(0, 74, 6)], [(0, 71, 3), (3, 74, 3)], [(0, 69, 6)],
            [(0, 71, 2), (2, 73, 1), (3, 74, 3)], [(0, 79, 3), (3, 78, 2), (5, 76, 1)], [(0, 76, 6)], [(3, 69, 3)],
            [(0, 74, 3), (3, 78, 2), (5, 79, 1)], [(0, 81, 6)], [(0, 79, 3), (3, 83, 3)], [(0, 81, 4), (4, 78, 2)],
            [(0, 79, 3), (3, 76, 3)], [(0, 73, 2), (2, 76, 1), (3, 81, 3)], [(0, 74, 6)], []]
TUNE_OPEN = [[(0, 83, 6)], [(0, 81, 3), (3, 85, 3)], [(0, 81, 6)], [(0, 78, 3), (3, 74, 3)],
             [(0, 79, 3), (3, 83, 3)], [(0, 85, 3), (3, 81, 3)], [(0, 86, 9)], [],
             [(0, 78, 2), (2, 79, 1), (3, 78, 3)], [(0, 73, 6)], [(0, 74, 2), (2, 76, 1), (3, 79, 3)], [(0, 78, 6)],
             [(0, 76, 3), (3, 79, 3)], [(0, 82, 6)], [(0, 81, 6)], [(0, 76, 3), (3, 73, 3)]]

N = int(round(len(SONG) * BAR * SR))
rng = np.random.default_rng(11)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def add(track, sound, start, gain, pan=0.0):
    i = (int(start * SR) + np.arange(len(sound))) % N
    np.add.at(track[:, 0], i, sound * gain * np.cos((pan + 1) * np.pi / 4))
    np.add.at(track[:, 1], i, sound * gain * np.sin((pan + 1) * np.pi / 4))


def harp(m, dur=2.0):
    t = np.arange(int(dur * SR)) / SR
    f = hz(m)
    w = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t * (1.6 + 1.7 * k)) / k ** 1.4 for k in range(1, 7))
    return w * np.minimum(1, t / .006) * np.minimum(1, (dur - t) / .2)


def whistle(m, dur):
    """Flauta de lata: seno com vibrato que entra aos poucos e um pouco de sopro."""
    t = np.arange(int((dur + .15) * SR)) / SR
    vib = .006 * np.minimum(1, np.maximum(0, t - .25) * 3) * np.sin(2 * np.pi * 5.2 * t)
    ph = 2 * np.pi * np.cumsum(hz(m) * (1 + vib)) / SR
    breath = np.convolve(rng.standard_normal(len(t)), np.ones(12) / 12, "same")
    w = np.sin(ph) + .16 * np.sin(2 * ph) + .05 * np.sin(3 * ph) + .07 * breath
    return w * np.minimum(1, t / .07) * np.clip((dur + .15 - t) / .2, 0, 1)


def concertina(m, dur):
    """Fole: harmonicos suaves, levemente desafinados, que incham e murcham com o compasso."""
    t = np.arange(int(dur * SR)) / SR
    w = sum(np.sin(2 * np.pi * hz(m) * d * k * t) / k ** 2 for d in (.996, 1.004) for k in (1, 2, 3))
    return w * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** .7


def bell(m, dur=3.0):
    t = np.arange(int(dur * SR)) / SR
    f = hz(m)
    w = np.sin(2 * np.pi * f * t) + .4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 3)
    return w * np.exp(-t * 2.0) * np.minimum(1, t / .002) * np.minimum(1, (dur - t) / .2)


dry = np.zeros((N, 2))
for bar, name in enumerate(SONG):
    t0 = bar * BAR
    part = bar // 16                      # 0 entrada, 1 tema, 2 alto-mar, 3 volta
    bass, notes = CHORDS[name]
    for m in notes[:3]:
        add(dry, concertina(m, BAR + .25), t0 - .1, .022 if part != 2 else .030, (m % 3 - 1) * .4)
    add(dry, harp(bass, 2.4), t0, .20)
    add(dry, harp(bass + 7, 1.8), t0 + 3 * EIGHTH, .11)
    for step, k in enumerate([0, 1, 2, 3, 2, 1]):   # ondinha de arpejo
        add(dry, harp(notes[k] + 12 * (part == 2 and step == 3)), t0 + step * EIGHTH + rng.uniform(0, .01),
            .10 if step % 3 == 0 else .065, -.45 + .18 * step)
    phrase = TUNE_OPEN if part == 2 else TUNE_SEA
    if part or bar >= 8:                  # oito compassos so de balanco antes da melodia
        for beat, m, length in phrase[bar % 16]:
            add(dry, whistle(m, length * EIGHTH), t0 + beat * EIGHTH, .085, .15)
    if part == 3 and bar % 2 == 0 or bar % 8 == 0:
        add(dry, bell(notes[2] + 24), t0 + 3 * EIGHTH, .030, .6)

# reverb circular, mais longo que o da terra: espaco aberto
tail = int(3.2 * SR)
wet = np.zeros((N, 2))
for c in range(2):
    ir = rng.standard_normal(tail) * np.exp(-np.arange(tail) / SR * 2.0)
    ir = np.convolve(ir, np.ones(10) / 10, "same")
    ir /= np.sqrt((ir ** 2).sum())
    wet[:, c] = np.fft.irfft(np.fft.rfft(dry[:, c]) * np.fft.rfft(ir, N), N)
mix = dry + .36 * wet

assets = os.path.join(os.path.dirname(__file__), "..", "game", "assets")
# mesmo volume medio da trilha de terra, para a troca nao dar um salto
old = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", os.path.join(assets, "music.ogg"), "-f", "f32le", "-"],
                     capture_output=True, check=True).stdout
mix *= np.sqrt(np.mean(np.frombuffer(old, "<f4") ** 2.0)) / np.sqrt(np.mean(mix ** 2))
mix *= min(1.0, .9 / np.abs(mix).max())
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                "-c:a", "libvorbis", "-q:a", "4", os.path.join(assets, "ocean.ogg")], input=mix.astype("<f4").tobytes(), check=True)
print("OK ocean.ogg %.1f s pico %.2f rms %.3f" % (len(mix) / SR, np.abs(mix).max(), np.sqrt(np.mean(mix ** 2))))
