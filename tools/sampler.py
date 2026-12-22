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


class Studio:
    """Mesa de som: grupos de instrumentos, sala e volume final. O tempo e em pulsos de `pulse` segundos e da a volta no fim."""

    SEND = {"piano": .20, "harp": .28, "wind": .30, "strings": .32, "brass": .42, "bass": .06, "perc": .25}
    CLEAN = {"piano": (70, 7000), "harp": (90, 9000), "wind": (180, 8500), "strings": (110, 7000), "brass": (90, 3200), "bass": (38, 2200), "perc": (400, 6500)}

    def __init__(self, pulse, pulses, seed):
        self.pulse, self.n = pulse, int(round(pulse * pulses * SR))
        self.rng = np.random.default_rng(seed)
        self.bus = {k: np.zeros((self.n, 2)) for k in self.SEND}

    def put(self, bus, y, at, gain, pan=0.0, human=.007):
        """pan: -1 esquerda, 1 direita, sem apagar o outro lado da gravacao."""
        i = (int((at * self.pulse + self.rng.normal(0, human)) * SR) + np.arange(len(y))) % self.n
        side = np.array([1 - max(0, pan) * .8, 1 + min(0, pan) * .8])
        np.add.at(self.bus[bus], i, (y * (1 - abs(pan) * .5) + y.mean(1, keepdims=True) * abs(pan) * .5) * side * gain)

    def sing(self, who, bus, t0, line, gain, pan=0.0, up=0):
        """Melodia ligada: cada nota passa um pouco por cima da seguinte; as longas incham e assentam."""
        for at, m, d in line:
            s = d * self.pulse
            y = who.play(m + up, s * .98, release=.16 if s < .6 else .30, attack=.035)
            if s >= .85: y = y * (.86 + .2 * np.sin(np.pi * np.linspace(0, 1, len(y)) ** .8))[:, None]
            self.put(bus, y, t0 + at, gain * (.9 + .14 * min(1, s / 1.1)) * (1.04 if at == 0 else 1), pan, .009)

    def strike(self, who, bus, t0, line, gain, pan=0.0, up=0):
        for at, m, d in line:
            self.put(bus, who.play(m + up, d * self.pulse + .5, release=.5), t0 + at, gain * self.rng.uniform(.95, 1.05), pan)

    def tone(self, x, lo, hi):
        f = np.fft.rfftfreq(self.n, 1 / SR)[:, None] + 1e-6
        return np.fft.irfft(np.fft.rfft(x, axis=0) / np.sqrt(1 + (lo / f) ** 4) / np.sqrt(1 + (f / hi) ** 4), self.n, axis=0)

    def room(self, seconds):
        """Reflexos curtos e uma cauda que escurece enquanto some. seconds: quanto a cauda dura."""
        tail = int(seconds * SR)
        t = np.arange(tail) / SR
        ir = np.zeros((self.n, 2))
        for c in range(2):
            air = self.rng.standard_normal(tail)
            dark = np.convolve(air, np.hanning(24) / np.hanning(24).sum(), "same")
            ir[:tail, c] = (air * np.exp(-t * 21 / seconds) * .35 + dark * 2.2 * np.exp(-t * 7.5 / seconds)) * np.minimum(1, t / .03)
            for k in range(9): ir[int(self.rng.uniform(.009, .06) * SR), c] += self.rng.choice((-1, 1)) * 9 * np.exp(-k / 5)
            ir[:, c] = np.roll(ir[:, c], int(.018 * SR))
        return ir / np.sqrt((ir ** 2).sum(0))

    def master(self, path, seconds=2.8, rms=-17.2):
        mix, send = np.zeros((self.n, 2)), np.zeros((self.n, 2))
        for k, x in self.bus.items():
            if not x.any(): continue
            x = self.tone(x, *self.CLEAN[k])
            mix += x
            send += x * self.SEND[k]
            print("  %-8s rms %.1f dB" % (k, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))
        mix += np.fft.irfft(np.fft.rfft(self.tone(send, 200, 6000), axis=0) * np.fft.rfft(self.room(seconds), axis=0), self.n, axis=0)
        mix *= 10 ** (rms / 20) / np.sqrt(np.mean(mix ** 2))
        print("  pico antes do limite %.2f" % np.abs(mix).max())
        knee, top = .6, .93
        mix = np.where(np.abs(mix) > knee, np.sign(mix) * (knee + (top - knee) * np.tanh((np.abs(mix) - knee) / (top - knee))), mix)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", path],
                       input=mix.astype("<f4").tobytes(), check=True)
        print("OK %s %.1f s, emenda %.4f" % (os.path.basename(path), self.n / SR, np.abs(mix[0] - mix[-1]).max()))
        return mix
