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
import bmesh
from rig import (SHOULDER, ARM_DIR, WRIST_T, ARM_T0, ARM_CUT, HAND_S, LEG_X, SPLAY, ZMAP, HEAD_SX, HEAD_SY, HEAD_SZ,
                 HEAD_Z0, HEAD_DROP, smooth, lerp_profile)

SCALE = .917  # da altura da referencia para a do jogo
AX = V((.83, 0, -.50)).normalized()  # eixo do braco na referencia
UP = V((-AX.z, 0, AX.x))
ARM_C, ARM_Y, WRIST_S = .948, .014, -.055  # centro do braco e pulso, medidos nesse eixo
ARM_W = [(-.42, 1.0), (-.30, .85), (-.277, .85), (-.2765, 1.0)]  # some com o degrau de manga no cotovelo
LEG_TILT = math.radians(5)  # fecha as pernas da referencia ate a abertura do esqueleto
HIP = (.089, .65)
# engrossamento da perna por altura: tira o inchaco da panturrilha e deixa a canela reta
LEG_W = [(.16, .98), (.31, .69), (.35, .75), (.42, .86), (.455, .93), (.60, 1.0)]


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


def place_limb(tag):
    """Braco ou mao: gira do eixo da referencia para o do esqueleto."""
    up = V((-ARM_DIR.z, 0, ARM_DIR.x))
    def f(p):
        s, k = p.dot(AX), SCALE * (lerp_profile(ARM_W, p.dot(AX))[0] if tag == "arm" else 1)
        t = WRIST_T - (WRIST_T - ARM_T0) * ARM_CUT + (s - WRIST_S) * SCALE
        return unwarp(SHOULDER + ARM_DIR * t + up * (p.dot(UP) - ARM_C) * k + V((0, (p.y - ARM_Y) * k, 0)), tag)
    return f


def place_leg(p):
    c, s = math.cos(LEG_TILT), math.sin(LEG_TILT)
    ref = .0855 / .50  # inclinacao da perna na referencia
    d = V((ref, 0, -1)).normalized()
    o = V((HIP[0], -.005, HIP[1]))
    axis = o + d * (p - o).dot(d)
    q = axis + (p - axis) * lerp_profile(LEG_W, axis.z)[0] - o
    q = V((q.x * c + q.z * s, q.y, q.z * c - q.x * s))  # gira em torno do quadril
    q = V((LEG_X + q.x * SCALE, (q.y - .005) * SCALE, (HIP[1] + q.z) * SCALE))
    return unwarp(q, "leg")


def place_foot(p):
    return unwarp(V((LEG_X + SPLAY + (p.x - .1765) * SCALE, p.y * SCALE, p.z * SCALE)), "foot")


def cut(verts, faces, planes, tri=False):
    """Insere aneis nas alturas pedidas, sem mudar o volume, para dobras e shape keys terem vertices."""
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in verts]
    for f in faces:
        try: bm.faces.new([vs[i] for i in f])
        except ValueError: pass
    if tri:  # corta sobre os mesmos triangulos que iriam para o jogo: a superficie nao muda
        bmesh.ops.triangulate(bm, faces=bm.faces)
    for co, no in planes:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=.002, plane_co=co, plane_no=no)
    bm.verts.index_update()
    out = [v.co.copy() for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return out


def wrap_uv(verts, faces, ang, height, uv):
    """UV cilindrica; ang(p) em voltas (0..1). Cada face fica do mesmo lado da emenda."""
    out = []
    for f in faces:
        c = ang(sum((verts[i] for i in f), V()) / len(f)) % 1
        out.append(tuple(uv(c + (ang(verts[i]) - c + .5) % 1 - .5, height(verts[i])) for i in f))
    return out


def hand_uv(verts, faces):
    """Tela 64x32. Costas da mao, ponta e palma (x 0..32): linhas dos dedos correm na largura da mao. Lados (x 32..64): lisos."""
    up = V((-ARM_DIR.z, 0, ARM_DIR.x))
    ys = [p.y for p in verts]
    ts = [(p - SHOULDER).dot(ARM_DIR) for p in verts]
    us = [(p - SHOULDER).dot(up) for p in verts]
    f01 = lambda a, x: min(.98, max(.02, (x - min(a)) / (max(a) - min(a))))
    out = []
    for f in faces:
        n = (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]]).normalized()
        side = abs(n.y) > .6
        out.append(tuple((.5 + .5 * f01(us, us[i]) if side else .5 * f01(ys, ys[i]), 1 - f01(ts, ts[i])) for i in f))
    return out
