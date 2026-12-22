"""Sons de ambiente: vento, grilos, gaivotas, fogo, chaleira, portas e a taverna (game/assets/sfx).

Vento, chaleira e murmurio sao sintetizados; o resto e corte das gravacoes CC0 citadas em sfx/LICENCA.txt.
Uso: python tools/make_ambience.py <pasta com as gravacoes baixadas>. Precisa de numpy e ffmpeg.
"""
import os
import subprocess
import sys

import numpy as np

SR = 44100
SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "sfx")
rng = np.random.default_rng(11)


def load(name):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", os.path.join(SRC, name), "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float)


def band(x, lo, hi):
    """Filtro suave no espectro inteiro: como a conta da a volta, um laco continua sem emenda."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (lo / f) ** 4) / np.sqrt(1 + (f / hi) ** 4), len(x))


def loop(x, seconds, fade=1.0):
    """Corta um trecho e cruza a sobra do fim com o comeco."""
    n, k = int(seconds * SR), int(fade * SR)
    y, t = x[:n].copy(), np.linspace(0, np.pi / 2, k)
    y[:k] = y[:k] * np.sin(t) + x[n:n + k] * np.cos(t)
    return y


def slow(n, points):
    """Curva lenta de 0 a 1 que termina onde comecou."""
    v = rng.random(points)
    return np.interp(np.arange(n) / n * points, np.arange(points + 1), np.append(v, v[0]))


def save(name, x, rms=None, peak=.8):
    x = x - x.mean()
    x = x * (10 ** (rms / 20) / np.sqrt(np.mean(x ** 2)) if rms else peak / np.abs(x).max())
    if rms: x = np.tanh(x / .7) * .7        # estalo alto nao estoura
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                    os.path.join(OUT, name + ".ogg")], input=x.astype("<f4").tobytes(), check=True)
    print("%-12s %5.1f s  pico %.2f  rms %.1f dB  emenda %.4f" % (name, len(x) / SR, np.abs(x).max(), 20 * np.log10(np.sqrt(np.mean(x ** 2))), abs(x[0] - x[-1])))


def cut(x, lo, hi, limit=9.0):
    """Um som so: sem o silencio das pontas."""
    x = band(np.pad(x, 400), lo, hi)
    on = np.flatnonzero(np.abs(x) > np.abs(x).max() * .03)
    x = x[max(0, on[0] - 200):on[-1] + 2000][:int(limit * SR)]
    k = min(len(x) // 4, 3000)
    x[-k:] *= np.linspace(1, 0, k)
    x[:100] *= np.linspace(0, 1, 100)
    return x


def wind():
    n = 24 * SR
    a, b = slow(n, 7), slow(n, 11)
    return band(rng.standard_normal(n), 90, 320) * (.5 + a) + band(rng.standard_normal(n), 350, 900) * (.05 + .3 * b * a)


def kettle():
    """Chiado baixo e bolhas."""
    n = 10 * SR
    y = band(rng.standard_normal(n), 1800, 5000) * (.05 + .04 * slow(n, 9))
    for _ in range(150):
        k = int(rng.uniform(.02, .05) * SR)
        t = np.arange(k) / SR
        f = rng.uniform(320, 800)
        i = rng.integers(0, n)
        y[(i + np.arange(k)) % n] += rng.uniform(.05, .2) * np.sin(2 * np.pi * (f * t + f * 5 * t * t)) * np.sin(np.pi * np.arange(k) / k) ** 2
    return y


VOWELS = ((700, 1200), (500, 1700), (350, 2100), (480, 950), (350, 800), (600, 1500))


def murmur():
    """Conversa sem palavras: oito vozes, silabas de vogais sorteadas, ouvidas do outro lado da sala."""
    n = 26 * SR
    out = np.zeros(n)
    for v in range(8):
        base = (105, 122, 95, 135, 185, 205, 170, 115)[v]
        at = rng.uniform(0, 2)
        one = np.zeros(n)
        while at < 24:
            count = rng.integers(4, 13)
            tone = base * rng.uniform(.92, 1.1)
            for s in range(count):
                d = rng.uniform(.12, .26)
                k = int(d * SR)
                f0 = tone * (1.12 - .22 * s / count) * (1 + rng.uniform(-.05, .05)) * np.linspace(1, rng.uniform(.94, 1.05), k)
                ph = 2 * np.pi * np.cumsum(f0) / SR
                f1, f2 = VOWELS[rng.integers(0, len(VOWELS))]
                y = np.zeros(k)
                for h in range(1, int(2400 / base)):
                    f = h * tone
                    y += np.sin(ph * h + h) * (np.exp(-((f - f1) / 160) ** 2) + .45 * np.exp(-((f - f2) / 240) ** 2) + .12 / h)
                i = int(at * SR)
                one[(i + np.arange(k)) % n] += y * np.sin(np.pi * np.arange(k) / k) ** .8 * rng.uniform(.5, 1)
                at += d * rng.uniform(.8, 1.05)
            at += rng.uniform(.6, 3.0)
        out += one * rng.uniform(.6, 1)
    wet = out.copy()                         # a sala: varios ecos curtos
    for k in range(24): wet += np.roll(out, int(rng.uniform(.012, .32) * SR)) * .30 * np.exp(-k / 14)
    return band(wet, 140, 850)


save("vento", wind(), rms=-22)
save("chaleira", kettle(), rms=-26)
save("murmurio", murmur(), rms=-22)
save("grilos", loop(band(load("crickets.mp3"), 1500, 9000), 10.2, .8), rms=-24)
save("fogo", loop(band(load("fire.wav"), 120, 7000), 26), rms=-26)
for i, k in enumerate((1, 2, 4, 5, 6)): save("gaivota%d" % i, cut(load("gull%d.wav" % k), 500, 6000))
for i in range(2): save("porta_abre%d" % i, cut(load("rpg/OGG/doorOpen_%d.ogg" % (i + 1)), 90, 5000, .9))
for i in range(3): save("porta_fecha%d" % i, cut(load("rpg/OGG/doorClose_%d.ogg" % (i + 1)), 70, 4000, .7))
for i in range(4): save("caneca%d" % i, cut(load("cc/dishes_0%d.ogg" % (i + 1)), 250, 3200, .5))
