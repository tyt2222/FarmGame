"""Gera a trilha relaxante (game/assets/music.ogg) e o mar (sea.ogg). Todos os sons sao sintetizados aqui.

Precisa de numpy e ffmpeg. As caudas dao a volta para o comeco, entao o loop nao tem emenda.
"""
import os
import subprocess

import numpy as np

SR = 44100
BEAT = 60 / 72
BAR = 4 * BEAT
CHORDS = {  # baixo, notas do acorde (MIDI)
    "C": (36, [60, 64, 67, 71]), "Am": (33, [57, 60, 64, 67]), "F": (41, [57, 60, 64, 65]),
    "G": (43, [55, 59, 62, 69]), "Em": (40, [55, 59, 62, 64]), "Dm": (38, [57, 60, 62, 65])}
SONG = "C Am F G C Em F G Am Em F C Dm Am F G".split() * 2
# melodia: (tempo no compasso, nota) para cada bloco de 8 compassos
MELODY_A = [[(0, 76), (1.5, 79), (2, 76)], [(0, 72), (2, 74), (3, 76)], [(0, 69), (1.5, 72)], [(0, 74), (2.5, 71)],
            [(0, 76), (1, 79), (2, 83)], [(0, 79), (2, 76)], [(0, 81), (1.5, 79), (2, 76)], [(0, 74)]]
MELODY_B = [[(0, 72), (1, 76), (2.5, 81)], [(0, 79), (2, 76)], [(0, 77), (1.5, 76), (3, 72)], [(0, 76)],
            [(0, 74), (1, 77), (2, 81)], [(0, 76), (2.5, 72)], [(0, 69), (1, 72), (2, 76)], [(0, 74), (2, 71)]]

N = int(len(SONG) * BAR * SR)
rng = np.random.default_rng(7)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def add(track, sound, start, gain, pan=0.0):
    i = (int(start * SR) + np.arange(len(sound))) % N
    np.add.at(track[:, 0], i, sound * gain * np.cos((pan + 1) * np.pi / 4))
    np.add.at(track[:, 1], i, sound * gain * np.sin((pan + 1) * np.pi / 4))


def guitar(m, dur=2.4):
    """Corda dedilhada (Karplus-Strong)."""
    period = int(round(SR / hz(m)))
    n = int(dur * SR)
    out = np.zeros(n + period)
    burst = rng.uniform(-1, 1, period)
    for _ in range(3):
        burst = (burst + np.roll(burst, 1)) / 2  # palheta macia
    out[:period] = burst - burst.mean()
    for s in range(period, n, period):
        prev = out[s - period:s]
        out[s:s + period] = .996 * (.5 * prev + .5 * np.roll(prev, 1))
    return out[:n] * np.minimum(1, np.linspace(dur, 0, n) * 4)


def kalimba(m, dur=2.2):
    t = np.arange(int(dur * SR)) / SR
    f = hz(m)
    w = np.sin(2 * np.pi * f * t) + .25 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t * 9) + .12 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 22)
    return w * np.exp(-t * 2.4) * np.minimum(1, t / .004) * np.minimum(1, (dur - t) / .1)


def pad(m, dur):
    t = np.arange(int(dur * SR)) / SR
    w = sum(np.sin(2 * np.pi * hz(m) * d * t) for d in (.997, 1.0, 1.003)) / 3
    return w * np.minimum(1, t / 1.2) * np.minimum(1, (dur - t) / 1.2)


def noise_band(n, lo, hi):
    """Ruido filtrado e periodico em n amostras."""
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / hi) ** 4)
    w = np.fft.irfft(spec, n)
    return w / np.abs(w).max()


dry = np.zeros((N, 2))
for bar, name in enumerate(SONG):
    t0 = bar * BAR
    bass, notes = CHORDS[name]
    for m in notes:
        add(dry, pad(m, BAR + 1.2), t0 - .6, .030, (m % 5 - 2) * .2)
    add(dry, pad(bass, BAR + .6), t0 - .2, .085)
    for step, k in enumerate([0, 1, 2, 3, 2, 1, 2, 1]):  # dedilhado em colcheias
        add(dry, guitar(notes[k]), t0 + step * BEAT / 2 + rng.uniform(0, .012), .16 if step % 4 == 0 else .11, -.35)
    if bar >= 4:  # introducao sem melodia
        phrase = MELODY_B if (bar // 8) % 2 else MELODY_A
        for beat, m in phrase[bar % 8]:
            add(dry, kalimba(m), t0 + beat * BEAT, .17, .3)

# reverb circular
tail = int(2.5 * SR)
wet = np.zeros((N, 2))
for c in range(2):
    ir = rng.standard_normal(tail) * np.exp(-np.arange(tail) / SR * 2.6)
    ir = np.convolve(ir, np.ones(8) / 8, "same")
    ir /= np.sqrt((ir ** 2).sum())
    wet[:, c] = np.fft.irfft(np.fft.rfft(dry[:, c]) * np.fft.rfft(ir, N), N)
mix = dry + .28 * wet

def save(name, mix):
    out = os.path.join(os.path.dirname(__file__), "..", "game", "assets", name)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", out], input=mix.astype("<f4").tobytes(), check=True)
    print("OK %s %.1f s" % (name, len(mix) / SR))


save("music.ogg", mix * .8 / np.abs(mix).max())

# mar: 8 ondas de 7 s, em arquivo proprio porque o volume depende da distancia da praia
n = 8 * 7 * SR
sea = np.zeros((n, 2))
phase = np.arange(n) / n * 8
for c in range(2):
    t = (phase + c * .02) % 1  # mesma curva do water.gdshader: sobe ate 0.4, volta ate 1
    swell = np.where(t < .4, np.sin(np.minimum(t, .4) / .4 * np.pi / 2) ** 3, (.5 + .5 * np.cos((t - .4) / .6 * np.pi)) ** 1.5)
    sea[:, c] = noise_band(n, 120, 900) * (.12 + swell) + noise_band(n, 1500, 5000) * .4 * swell
save("sea.ogg", sea * .8 / np.abs(sea).max())
