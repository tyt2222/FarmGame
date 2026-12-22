"""Ruido pronto para os shaders (grain.gdshaderinc): python tools/make_grain.py -> game/assets/textures/grain.png
Cada pixel e o sorteio hash(i) que os shaders faziam na hora, para i de -128 a 127. No verde, o mesmo sorteio deslocado de
(37, 17): a camada de cima do ruido em 3D sai na mesma leitura."""
import os
import numpy as np
from PIL import Image

N = 256
f = np.float32
i = np.arange(N)
i = np.where(i < N // 2, i, i - N).astype(f)
x, y = np.meshgrid(i, i)
q = np.stack([x, y, x], -1) * f(0.1031)
q -= np.floor(q)
q += (q * (q[..., [1, 2, 0]] + f(33.33))).sum(-1, keepdims=True)
h = (q[..., 0] + q[..., 1]) * q[..., 2]
h -= np.floor(h)
up = np.roll(h, (-17, -37), (0, 1))
out = np.stack([h, up, np.zeros_like(h)], -1)
path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "textures", "grain.png")
Image.fromarray((out * 255 + .5).astype(np.uint8)).save(path)
print("ok %.3f %.3f" % (h.mean(), h.std()))
