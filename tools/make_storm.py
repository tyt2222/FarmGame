"""Gera os sons da tempestade: game/assets/sfx/trovao<n>.ogg e estouro_agua<n>.ogg (a agua que salta onde o raio cai).
Uso: python tools/make_storm.py   (precisa de numpy e ffmpeg)
"""
import os, subprocess
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "sfx")


def noise(rng, n, lo, hi, slope):
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)
    shape = f ** -slope / (1 + (lo / f) ** 4) / (1 + (f / hi) ** 4)
    x = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(len(f))), n)
    return x / x.std()


def thunder(rng):
    n = int(5.2 * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    crack = noise(rng, n, 300, 5000, .4) * np.exp(-t / .07)              # o estalo
    for k in range(5): crack += .5 * np.roll(noise(rng, n, 250, 3500, .5) * np.exp(-t / .03), int(rng.uniform(.02, .28) * SR))
    roll = noise(rng, n, 32, 210, .7)                                    # e o ronco, que vai e volta
    env = np.zeros(n)
    at = 0.03
    while at < 3.8:
        env += rng.uniform(.4, 1) * np.exp(-at / 1.7) * np.where(t > at, np.minimum((t - at) / .05, 1) * np.exp(-np.maximum(t - at, 0) / rng.uniform(.25, .7)), 0)
        at += rng.uniform(.15, .5)
    out = crack * .55 + roll * env * 1.5
    return out * np.clip((5.2 - t) / 1.2, 0, 1)


def splash(rng):
    n = int(2.6 * SR)
    t = np.arange(n) / SR
    thump = np.sin(2 * np.pi * (75 * t - 14 * t * t)) * np.exp(-t / .16) * 2.6
    body = noise(rng, n, 120, 1800, .5) * np.minimum(t / .01, 1) * np.exp(-t / .32) * 1.2
    fall = noise(rng, n, 700, 6500, .3) * np.clip((t - .25) / .5, 0, 1) * np.exp(-np.maximum(t - .75, 0) / .45) * .45     # as gotas voltando
    return (thump + body + fall) * np.clip((2.6 - t) / .5, 0, 1)


def save(name, x, peak=.85):
    x = np.tanh(x / np.abs(x).max() * 1.8)
    x *= peak / np.abs(x).max()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    os.path.join(OUT, name + ".ogg")], input=x.astype("<f4").tobytes(), check=True)


for i in range(3): save("trovao%d" % i, thunder(np.random.default_rng(20 + i)))
for i in range(2): save("estouro_agua%d" % i, splash(np.random.default_rng(50 + i)))
print("ok")
