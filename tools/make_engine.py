"""Gera os sons do motor da traineira (motor.ogg em ciclo, motor_liga0.ogg ao pegar o leme) e o das moedas (moeda<n>.ogg) em
game/assets/sfx. Uso: python tools/make_engine.py   (precisa de numpy e ffmpeg)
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


def stroke(rng, hard=1.0):
    """Um tempo do motor: a batida surda, o sopro na chamine e um estalo de valvula bem baixo."""
    n = int(.30 * SR)
    t = np.arange(n) / SR
    f = 62 * rng.uniform(.97, 1.03)
    thump = np.sin(2 * np.pi * (f * t + 22 * .03 * (1 - np.exp(-t / .03)))) * np.exp(-t / .055) * np.minimum(t / .003, 1)
    puff = noise(rng, n, 140, 700, .6) * np.minimum(t / .012, 1) * np.exp(-t / .05) * .30
    tick = noise(rng, n, 1200, 3200, .2) * np.exp(-np.abs(t - .05) / .004) * .05
    return (thump * 1.4 + puff + tick) * hard


def loop():
    rate, beats = 7.0, 28                       # batidas por segundo; 4 s que dao a volta
    n = int(SR * beats / rate)
    rng = np.random.default_rng(8)
    x = np.zeros(n)
    for k in range(beats):                      # quatro cilindros, um deles mais fraco
        s = stroke(rng, (1.0, .74, .92, .62)[k % 4] * rng.uniform(.95, 1.05))
        i = (int((k / rate + rng.normal(0, .0012)) * SR) + np.arange(len(s))) % n
        np.add.at(x, i, s)
    t = np.arange(n) / SR
    hum = np.sin(2 * np.pi * 35 * t) * .16 + np.sin(2 * np.pi * 70 * t + 1) * .10
    return x + hum + noise(rng, n, 60, 420, .5) * .07


def start():
    rng = np.random.default_rng(3)
    n = int(1.5 * SR)
    x = np.zeros(n)
    at, gap = .05, .30
    for k in range(9):                          # pega aos poucos
        s = stroke(rng, .55 + .05 * k)
        i = int(at * SR)
        m = min(len(s), n - i)
        x[i:i + m] += s[:m]
        at += gap
        gap = max(.143, gap * .80)
        if at > 1.3: break
    return x


def coins(rng):
    n = int(.9 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    at = 0.0
    for k in range(5):
        f, u = rng.uniform(2300, 3300), np.maximum(t - at, 0)
        ring = sum(a * np.sin(2 * np.pi * f * r * u) * np.exp(-u / d) for r, a, d in ((1, 1, .10), (1.47, .6, .07), (2.09, .45, .05), (2.9, .2, .03)))
        x += ring * (t >= at) * np.minimum(u / .0008, 1) * rng.uniform(.5, 1)
        at += rng.uniform(.045, .11)
    return x * np.clip((.9 - t) / .2, 0, 1)


def save(name, x, peak=.8, drive=1.3):
    x = np.tanh(x / np.abs(x).max() * drive)
    x *= peak / np.abs(x).max()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    os.path.join(OUT, name + ".ogg")], input=x.astype("<f4").tobytes(), check=True)


save("motor", loop())
save("motor_liga0", start())
for i in range(2): save("moeda%d" % i, coins(np.random.default_rng(70 + i)), .6)
print("ok")
