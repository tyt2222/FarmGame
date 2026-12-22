"""Gera o som do mar (game/assets/sea.ogg), sintetizado aqui. Precisa de numpy e ffmpeg. A trilha da ilha sai de make_island_music.py."""
import os
import subprocess

import numpy as np

SR = 44100
rng = np.random.default_rng(7)


def noise_band(n, lo, hi):
    """Ruido filtrado e periodico em n amostras."""
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / hi) ** 4)
    w = np.fft.irfft(spec, n)
    return w / np.abs(w).max()


def save(name, mix):
    out = os.path.join(os.path.dirname(__file__), "..", "game", "assets", name)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", out], input=mix.astype("<f4").tobytes(), check=True)
    print("OK %s %.1f s" % (name, len(mix) / SR))


# mar: 8 ondas de 7 s, em arquivo proprio porque o volume depende da distancia da praia
n = 8 * 7 * SR
sea = np.zeros((n, 2))
phase = np.arange(n) / n * 8
for c in range(2):
    t = (phase + c * .02) % 1  # mesma curva do water.gdshader: sobe ate 0.4, volta ate 1
    swell = np.where(t < .4, np.sin(np.minimum(t, .4) / .4 * np.pi / 2) ** 3, (.5 + .5 * np.cos((t - .4) / .6 * np.pi)) ** 1.5)
    sea[:, c] = noise_band(n, 120, 900) * (.12 + swell) + noise_band(n, 1500, 5000) * .4 * swell
save("sea.ogg", sea * .8 / np.abs(sea).max())
