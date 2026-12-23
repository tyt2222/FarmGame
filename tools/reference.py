"""Malhas de referencia (tools/referencia/*.obj): leitura e separacao em pecas."""
import os
from collections import defaultdict
from mathutils import Vector as V

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "referencia")


def load(name):
    """Pecas soltas do OBJ, da maior para a menor: [(vertices, faces)], com vertices soldados."""
    raw, weld, verts, faces, remap = [], {}, [], [], {}
    with open(os.path.join(DIR, name + ".obj")) as fh:
        for l in fh:
            p = l.split()
            if not p: continue
            if p[0] == "v":
                c = tuple(map(float, p[1:4]))
                k = tuple(round(x, 4) for x in c)
                if k not in weld:
                    weld[k] = len(verts)
                    verts.append(V(c))
                remap[len(raw)] = weld[k]
                raw.append(c)
            elif p[0] == "f":
                f = tuple(remap[int(q.split("/")[0]) - 1] for q in p[1:])
                if len(set(f)) == len(f): faces.append(f)
    root = list(range(len(verts)))
    def find(a):
        while root[a] != a: a = root[a]
        return a
    for f in faces:
        for i in f[1:]: root[find(i)] = find(f[0])
    parts = defaultdict(list)
    for f in faces: parts[find(f[0])].append(f)
    out = []
    for fs in sorted(parts.values(), key=len, reverse=True):
        idx = {i: k for k, i in enumerate(sorted({i for f in fs for i in f}))}
        out.append(([verts[i] for i in idx], [tuple(idx[i] for i in f) for f in fs]))
    return out


# ---------------------------------------------------------------- encaixe no esqueleto do jogo
import math
from rig import (SHOULDER, ARM_DIR, WRIST_T, ARM_T0, ARM_CUT, HAND_S, LEG_X, SPLAY, ZMAP, HEAD_SX, HEAD_SY, HEAD_SZ,
                 HEAD_Z0, HEAD_DROP, smooth)

SCALE = .917  # da altura da referencia para a do jogo


def unwarp(p, tag):
    """Inversa de rig.warp para pontos com x > 0 (a malha entra no espaco base das pecas)."""
    if tag == "head":
        z = p.z + HEAD_DROP
        return V((p.x / HEAD_SX, p.y / HEAD_SY, z if z < HEAD_Z0 else HEAD_Z0 + (z - HEAD_Z0) / HEAD_SZ))
    if tag == "arm":
        t = (p - SHOULDER).dot(ARM_DIR)
        return p + ARM_DIR * (max(t, ARM_T0) - ARM_T0) * ARM_CUT / (1 - ARM_CUT)
    if tag == "hand":
        wt = (WRIST_T - ARM_T0) * ARM_CUT
        return SHOULDER + ARM_DIR * WRIST_T + (p - SHOULDER - ARM_DIR * (WRIST_T - wt)) / HAND_S
    z = p.z
    for (a, b), (c, d) in zip(ZMAP, ZMAP[1:]):
        if b <= p.z <= d: z = a + (c - a) * (p.z - b) / (d - b)
    if tag == "torso": return V((p.x, p.y, z))
    k = 1 + .72 * (1 - smooth(.07, .15, z))
    return V((LEG_X + (p.x - SPLAY * (1 - smooth(.08, .48, z)) - LEG_X) / k, p.y / k, z))


def place_torso(p): return unwarp(p * SCALE, "torso")


def place_head(p): return unwarp(p * SCALE, "head")


def wrap_uv(verts, faces, ang, height, uv):
    """UV cilindrica; ang(p) em voltas (0..1). Cada face fica do mesmo lado da emenda."""
    out = []
    for f in faces:
        c = ang(sum((verts[i] for i in f), V()) / len(f)) % 1
        out.append(tuple(uv(c + (ang(verts[i]) - c + .5) % 1 - .5, height(verts[i])) for i in f))
    return out
