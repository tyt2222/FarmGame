"""Toca notas com gravacoes de instrumentos de verdade: VSCO 2 Community Edition, dominio publico (CC0),
github.com/sgossner/VSCO-2-CE. Precisa de numpy e ffmpeg."""
import glob
import os
import re
import subprocess

import numpy as np

SR = 44100
NAMES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def read(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, 2).astype(float)


def likeness(x, f):
    """Quanto o som se repete a cada 1/f s, e a frequencia exata ali perto (as gravacoes nao estao todas no tom)."""
    n = 1 << 16
    x = x[:n // 2] - x[:n // 2].mean()
    c = np.fft.irfft(np.abs(np.fft.rfft(x, n)) ** 2)
    c = c / (c[0] + 1e-12) / (1 - np.arange(len(c)) / len(x)).clip(.2)
    lags = np.arange(SR / f / 1.035, SR / f * 1.035, .02)
    v = np.interp(lags, np.arange(len(c)), c)
    # varias voltas de uma vez: afina a medida
    many = max(1, int(.02 * f))
    v2 = np.interp(lags * many, np.arange(len(c)), c)
    near = v > v.max() - .05
    return v.max(), SR / lags[np.argmax(np.where(near, v2, -9))]


class Instrument:
    """decay: som que morre sozinho (piano, harpa); senao, som sustentado, com ligadura entre as notas."""

    def __init__(self, folder, pattern, octave, decay=True, skip=0.0):
        self.decay = decay
        self.notes = {}
        self.last = {}
        for path in sorted(glob.glob(os.path.join(glob.escape(folder), "*.wav"))):
            name = os.path.basename(path)
            if not re.search(pattern, name): continue
            k = re.search(r"_([A-G]#?)(\d)(?=[_.])", name)
            m = NAMES[k[1]] + 12 * (int(k[2]) + octave)
            x = read(path)
            loud = np.abs(x).max(1)
            start = max(0, int(np.argmax(loud > loud.max() * (.02 if decay else .06))) - 60) + int(skip * SR)
            x = x[start:]
            mid = x[int(.12 * SR):int(.12 * SR) + 32768].mean(1)
            sure, f = likeness(mid, hz(m))
            cents = 1200 * np.log2(f / hz(m))
            if sure < .6 or abs(cents) > 55: cents = 0.0
            body = x[:int(.35 * SR)] if decay else x[int(.3 * SR):int(2 * SR)]
            x = x / (np.sqrt(np.mean(body ** 2)) + 1e-9) * .1
            self.notes.setdefault(m, []).append((x, cents, sure))

    def play(self, m, dur, release=.25, attack=.0):
        root = min(self.notes, key=lambda r: abs(r - m) + (.1 if r < m else 0))
        takes = self.notes[root]
        self.last[root] = (self.last.get(root, -1) + 1) % len(takes)
        x, cents, _ = takes[self.last[root]]
        step = 2 ** ((m - root - cents / 100) / 12)
        n = min(int((dur + release) * SR), int((len(x) - 4) / step))
        at = np.arange(n) * step
        i = at.astype(int)
        t = (at - i)[:, None]
        a, b, c, d = x[np.maximum(i - 1, 0)], x[i], x[i + 1], x[i + 2]     # interpolacao cubica
        y = b + .5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a)))
        r = min(int(release * SR), n)
        y[n - r:] *= np.cos(np.linspace(0, np.pi / 2, r))[:, None] ** (2 if self.decay else 1)
        if attack:
            k = min(int(attack * SR), n)
            y[:k] *= np.sin(np.linspace(0, np.pi / 2, k))[:, None]
        return y
