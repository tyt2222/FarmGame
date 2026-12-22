"""Gera game/assets/market.glb: a praca de lajotas da vila e a faca da peixeira.
Uso: blender -b --factory-startup -P tools/build_market.py

mercado_chao_0..2 (calcamento, um tom em cada) tem a origem no meio da praca, no chao; usam stone.png.
faca tem a origem no punho e a lamina em +Y. Ver Market em market.gd.
"""
import math, os, random, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S

P = lambda x, y, z: V((x, y, z))
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def stone(g, out, c, rnd):
    h = rnd.choice((rnd.uniform(.035, .06), rnd.uniform(.035, .06), rnd.uniform(.0, .02)))   # umas afundaram
    tilt = V((rnd.uniform(-.04, .04), rnd.uniform(-.04, .04)))
    n = len(out)
    top = [P(p.x, p.y, h + tilt.dot(p - V(c))) for p in out]
    low = [P(p.x, p.y, -.06) for p in out]
    faces = [tuple(range(n)), tuple(n + i for i in reversed(range(n)))]
    faces += [(n + i, n + (i + 1) % n, (i + 1) % n, i) for i in range(n)]
    uv = lambda p: (p.x / B.TILE, p.y / B.TILE)
    uvs = [[uv(top[i]) for i in faces[0]], [uv(low[i - n]) for i in faces[1]]]
    for f in faces[2:]:
        d = (low[f[1] - n] - low[f[0] - n]).length / B.TILE
        uvs.append([(0, 0), (d, 0), (d, .1), (0, .1)])
    g.solid(top + low, faces, uvs)


def clip(poly, n, c):
    """Corta o poligono no semiplano n.p <= c."""
    out = []
    for i, a in enumerate(poly):
        b = poly[(i + 1) % len(poly)]
        da, db = n.dot(a) - c, n.dot(b) - c
        if da <= 0: out.append(a)
        if da * db < 0: out.append(a + (b - a) * (da / (da - db)))
    return out


def paving(rnd):
    """Calcamento rustico: celulas de Voronoi de pontos sorteados, com fresta entre as pedras; a borda vai se desfazendo."""
    R = 4.4
    pts = []
    for _ in range(12000):
        p = V((rnd.uniform(-R, R), rnd.uniform(-R, R)))
        if p.length > R: continue
        gap = .40 + .14 * (p.length / R) ** 2 + rnd.uniform(-.04, .04)   # pedras menores na beira
        if all((p - q).length > gap for q in pts): pts.append(p)
    ghosts = [V((math.cos(a), math.sin(a))) * (R + .45) for a in (k * 2 * math.pi / 60 for k in range(60))]
    groups = [S.Mesh() for _ in range(3)]
    for p in pts:
        cell = [p + V((-.8, -.8)), p + V((.8, -.8)), p + V((.8, .8)), p + V((-.8, .8))]
        for q in pts + ghosts:
            d = q - p
            if q is p or d.length > 1.4: continue
            cell = clip(cell, d.normalized(), d.length / 2 + p.dot(d.normalized()))
            if len(cell) < 3: break
        if len(cell) < 3: continue
        r = p.length
        if r > R - .9 and rnd.random() < (r - R + .9) / .9 * .75: continue   # falhas na beira
        mid = sum(cell, V((0, 0))) / len(cell)
        shrunk = [mid + (v - mid) * (1 - .035 / max((v - mid).length, .05)) for v in cell]
        out = []
        for i, b in enumerate(shrunk):
            a, n = shrunk[i - 1], shrunk[(i + 1) % len(shrunk)]
            if (a - b).length > .10 and (n - b).length > .10:
                out += [b + (a - b).normalized() * .035, b + (n - b).normalized() * .035]
            else:
                out.append(b)
        stone(groups[rnd.choices((0, 1, 2), (5, 3, 2))[0]], out, mid, rnd)
    for k, g in enumerate(groups):
        S.mark(B.finish(g, "mercado_chao_%d" % k, [o for o in groups if o is not g]))


def knife():
    g = S.Mesh()
    g.beam([P(0, -.06, 0), P(0, .08, 0)], (.035, .03), 3, up=Z)                       # cabo
    g.beam([P(0, .08, 0), P(0, .095, 0)], (.04, .036), 1, up=Z)
    g.loft([[P(-.004, y, -.018), P(.004, y, -.018), P(.004, y, w), P(-.004, y, w)] for y, w in ((.095, .032), (.25, .030), (.31, .004))], 0)
    S.mark(B.finish(g, "faca"))


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("market")
    rnd = random.Random(53)
    random.seed(53)
    paving(rnd)
    knife()
    for ob in bpy.data.objects:
        print("TRIS", ob.name, sum(len(p.vertices) - 2 for p in ob.data.polygons))
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "market.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK mercado")
