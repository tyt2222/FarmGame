"""Gera o som do peixe especial: game/assets/sfx/festa0.ogg, um arpejo curto de kalimba que sobe e fica soando.
Uso: python tools/make_catch.py   (precisa de numpy e ffmpeg)
"""
import os
import subprocess

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "sfx", "festa0.ogg")


def pluck(freq, seconds, loud):
    t = np.arange(int(SR * seconds)) / SR
    x = np.sin(2 * np.pi * freq * t) * np.exp(-t * 4.2)
    x += .30 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t * 7)
    x += .10 * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t * 26)      # o toque da unha na lamina
    return x * np.minimum(1, t / .003) * loud


mix = np.zeros(int(SR * 1.7))
for at, midi, loud in [(0, 72, .7), (.085, 76, .75), (.17, 79, .8), (.255, 84, 1), (.255, 76, .4), (.42, 88, .55)]:
    n = pluck(440 * 2 ** ((midi - 69) / 12), 1.2, loud)
    i = int(at * SR)
    mix[i:i + len(n)] += n[:len(mix) - i]
mix *= np.minimum(1, np.arange(len(mix))[::-1] / (SR * .15))
mix *= .8 / np.abs(mix).max()
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", OUT],
               input=mix.astype("<f4").tobytes(), check=True)
