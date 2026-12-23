"""O corpo dos peixes do jogo, para a pesca (build_fishing.py) e para os pendurados nas casas (houses/bea.py)."""
import math
from mathutils import Vector as V

import build_boat as B
from fish_shapes import FISH, SHEET, at, cell, fins


def fish(g, k, f, put=lambda p: p):
    """O peixe pendurado pela boca (na origem), corpo para -Z e dorso em +X; put leva cada ponto para outro lugar."""
    L = f["length"]
    cx, cy, W, H = cell(k, f)
    uv = lambda p: ((cx + .5 + (W - 1) * B.clamp(0, 1, -p.z / L)) / SHEET[0], 1 - (cy + B.clamp(.5, H - .5, H / 2 - p.x / L * W)) / SHEET[1])
    def solid(vs, fs): g.solid([put(p) for p in vs], fs, [tuple(uv(vs[i]) for i in q) for q in fs])
    ts, n = f.get("ts", (0, .05, .13, .24, .36, .50, .64, f["top"][-1][0])), 8
    vs = []
    for t in ts:
        a, b = at(f["top"], t) * L, at(f["bottom"], t) * L
        for i in range(n):
            w = 2 * math.pi * i / n
            vs.append(V(((a if math.cos(w) > 0 else b) * math.cos(w), (a + b) / 2 * f["thick"] * math.sin(w) * (1 - .55 * t), -t * L)))
    fs = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(ts) - 1) for i in range(n)]
    solid(vs, fs + [tuple(range(n)), tuple((len(ts) - 1) * n + i for i in range(n))])
    for poly in fins(f):                                                                      # laminas finas
        m = len(poly)
        # a cauda bifurcada e concava: vira um leque a partir do entalhe
        tris = [(3, 0, 1, 2), (3, 4, 5, 6), (3, 6, 0)] if m == 7 else [tuple(range(m))]
        vs = [V((y * L, s * .005, -t * L)) for s in (1, -1) for t, y in poly]
        solid(vs, [q for q in tris] + [tuple(i + m for i in q) for q in tris] + [(i, (i + 1) % m, (i + 1) % m + m, i + m) for i in range(m)])
    for s in (1, -1) if f.get("pec", True) else ():                                           # nadadeira do peito
        t = f.get("pec", .30)
        y = f["thick"] * at(f["bottom"], t) * .80
        vs = [V((-.02 * L, s * y * L, -t * L)), V((-.07 * L, s * y * L, -t * L)), V((-.11 * L, s * (y + .07) * L, -(t + .15) * L)), V((-.05 * L, s * (y + .06) * L, -(t + .17) * L))]
        g.solid([put(p) for p in vs + [v + V((.004, s * .004, 0)) for v in vs]], [(0, 1, 2, 3), (4, 5, 6, 7)], [(uv(V((at(f["top"], (f["dorsal"][0] + f["dorsal"][1]) / 2) * L + .5 * f["dorsal"][2] * L, 0, -(f["dorsal"][0] + .4 * (f["dorsal"][1] - f["dorsal"][0])) * L)) if "tail_fin" in f else V((0, 0, -.97 * L))),) * 4] * 2)
    return g
