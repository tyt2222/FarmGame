"""Gera o som da chuva: game/assets/sfx/chuva.ogg (o chiado) e chuva_perto.ogg (os pingos em volta). Emendam sem corte.
Uso: python tools/make_rain.py   (precisa de numpy e ffmpeg)
"""
import os, subprocess
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "sfx")
rng = np.random.default_rng(3)


def hiss(seconds):
    """Ruido desenhado no espectro: macio nos graves, cheio no meio e caindo nos agudos. Ja nasce em volta fechada."""
    n = int(seconds * SR)
    f = np.maximum(np.fft.rfftfreq(n, 1 / SR), 1)
    shape = (f / 500) ** .5 / (1 + (f / 500) ** 1.15) / (1 + (f / 7500) ** 4) * (f > 90)
    x = np.fft.irfft(shape * np.exp(2j * np.pi * rng.random(len(f))), n)
    t = np.arange(n) / n * 2 * np.pi
    return x / x.std() * (1 + .10 * np.sin(2 * t) + .07 * np.sin(5 * t + 1))


def drops(seconds, per_second):
    """Pingos: um estalinho abafado e, em alguns, a bolha que canta subindo."""
    n = int(seconds * SR)
    out = np.zeros(n)
    for _ in range(int(seconds * per_second)):
        at, loud = rng.integers(n), rng.lognormal(-1.6, .75)
        k = int(rng.uniform(.012, .035) * SR)
        t = np.arange(k) / SR
        f0 = rng.uniform(700, 2600)
        y = rng.normal(size=k) * np.exp(-t / .0016) * .45
        y += np.sin(2 * np.pi * (f0 * t + f0 * rng.uniform(1, 6) * t * t)) * np.exp(-t / rng.uniform(.004, .010)) * np.minimum(t / .0008, 1)
        out[(at + np.arange(k)) % n] += y * loud
    s = np.fft.rfft(out)
    f = np.fft.rfftfreq(n, 1 / SR)
    return np.fft.irfft(s * (f > 250) / (1 + (f / 5200) ** 3), n)


def save(name, x, rms):
    x = x / x.std() * 10 ** (rms / 20)
    x = np.tanh(x * 1.2) / 1.2
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    os.path.join(OUT, name + ".ogg")], input=x.astype("<f4").tobytes(), check=True)


save("chuva", hiss(14), -22)
save("chuva_perto", drops(11, 130), -24)
print("ok")
