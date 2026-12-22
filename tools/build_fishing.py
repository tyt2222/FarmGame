"""Gera game/assets/fishing.glb: vara, manivela, boia com anzol e os peixes.
Uso: blender -b --factory-startup -P tools/build_fishing.py

Vara de pe em +Z com a origem no meio do punho; carretilha e linha do lado de -Y (a frente no Godot, +Z) e manivela
em +X. Peixes pendurados pela boca: origem na boca, corpo para -Z. As medidas estao repetidas em fishing.gd.
"""
import math, os, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
from fish_shapes import FISH, W, H, at, fins

TIP = 1.10                                   # altura da ponta
REEL = V((0, -.088, .135))                   # centro da carretilha
bow = lambda z: -.15 * max(0, z / TIP) ** 2.1  # a vara ja nasce curvada para a frente
WOOD, WRAP, IRON, LINE, RED, CREAM, DARK, COPPER = range(8)


def rod():
    g = B.Mesh()
    p = lambda z, y=0.0, x=0.0: V((x, bow(z) + y, z))
    g.tube([p(-.185), p(-.175), p(-.135), p(-.110)], [.030, .041, .043, .033], WOOD, n=6)     # pomo
    g.tube([p(-.112), p(-.02), p(.072)], [.031, .030, .031], WRAP, n=8)
    for i in range(6):                                                                        # faixas de pano, meio tortas
        z = -.100 + i * .030
        g.tube([p(z, .002 * (-1) ** i), p(z + .024, -.002 * (-1) ** i)], [.0345, .0325], WRAP, n=8)
    g.tube([p(.068), p(.10), p(.17), p(.215)], [.034, .037, .036, .028], WOOD, n=7)           # corpo grosso da carretilha
    g.tube([p(z) for z in (.21, .36, .52, .68, .84, .98, TIP)], [.0245, .0235, .0215, .0195, .017, .015, .012], WOOD, n=6)
    loops = [(.222, .031), (.47, .0245), (.72, .0215), (.94, .019)]
    for z, r in loops:                                                                        # passadores de ferro
        g.tube([p(z - .017), p(z + .017)], r + .004, IRON, n=6)
        g.beam([p(z, -r - .030), p(z, -r + .004)], (.018, .026), IRON)
    g.tube([p(TIP - .020), p(TIP + .004)], .0165, IRON, n=6)
    # linha: sai da carretilha e faz barriga entre os passadores
    pts = [V((0, REEL.y + .010, REEL.z + .055))]
    stops = [p(z, -r - .026) for z, r in loops] + [p(TIP - .006, -.016)]
    for q in stops:
        a = pts[-1]
        pts += [a.lerp(q, .5) + V((0, -.012, 0)), q]
    g.tube(pts, .0042, LINE, n=4, stretch=2)
    # carretilha: duas rodas de madeira com aro e o miolo com a linha enrolada
    c = REEL
    ax = lambda x, r, row, n=10: g.tube([c + V((x[0], 0, 0)), c + V((x[1], 0, 0))], r, row, n=n)
    ax((-.034, -.020), .064, COPPER); ax((.020, .034), .064, COPPER)
    ax((-.037, .037), .050, DARK)
    ax((-.021, .021), .054, LINE)
    g.beam([c + V((0, .030, .03)), V((0, -.028, .135))], (.030, .045), IRON)                  # pe que prende na vara
    return g


def crank():
    g = B.Mesh()
    g.tube([V((-.004, 0, 0)), V((.020, 0, 0))], .015, CREAM, n=6)
    g.beam([V((.012, 0, .004)), V((.014, 0, -.030)), V((.024, 0, -.052))], (.016, .010), IRON, up=V((1, 0, 0)))
    g.tube([V((.018, 0, -.052)), V((.026, 0, -.052)), V((.064, 0, -.052)), V((.070, 0, -.052))], [.012, .018, .019, .013], WOOD, n=6)
    return g


def bobber():
    """Origem na linha d'agua: vermelho em cima, creme embaixo, anzol pendurado."""
    g = B.Mesh()
    ring = lambda zs, rs, row, n=8: g.tube([V((0, 0, z)) for z in zs], rs, row, n=n)
    ring((-.050, -.040, -.018, .004), [.014, .034, .050, .053], CREAM)
    ring((.004, .012), [.056, .056], DARK)
    ring((.012, .032, .050, .058), [.053, .045, .026, .012], RED)
    ring((.054, .098, .106), [.009, .008, .011], CREAM, 5)
    ring((-.048, -.085), [.004, .004], LINE, 4)
    ring((-.080, -.094), [.011, .011], LINE, 6)
    hook = [V((0, 0, -.092)), V((0, 0, -.135))] + [V((0, -.022 + .022 * math.cos(a), -.135 - .024 * math.sin(a))) for a in (.8, 1.57, 2.4, 3.14)] + [V((0, -.042, -.118))]
    g.tube(hook, [.005, .006, .006, .006, .006, .005, .002], IRON, n=4)
    return g


def fish(k, f):
    g = B.Mesh()
    L = f["length"]
    cx, cy = (k % 2) * W, (k // 2) * H
    uv = lambda p: ((cx + .5 + (W - 1) * B.clamp(0, 1, -p.z / L)) / (2 * W), 1 - (cy + B.clamp(.5, H - .5, H / 2 - p.x / L * W)) / (3 * H))
    def solid(vs, fs): g.solid(vs, fs, [tuple(uv(vs[i]) for i in q) for q in fs])
    ts, n = (0, .05, .13, .24, .36, .50, .64, f["top"][-1][0]), 8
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
    for s in (1, -1):                                                                         # nadadeira do peito
        t, y = .30, f["thick"] * at(f["bottom"], .30) * .80
        vs = [V((-.02 * L, s * y * L, -t * L)), V((-.07 * L, s * y * L, -t * L)), V((-.11 * L, s * (y + .07) * L, -(t + .15) * L)), V((-.05 * L, s * (y + .06) * L, -(t + .17) * L))]
        g.solid(vs + [v + V((.004, s * .004, 0)) for v in vs], [(0, 1, 2, 3), (4, 5, 6, 7)], [(uv(V((0, 0, -.97 * L))),) * 4] * 2)
    return g


def morph(ob, name, fn):
    ob.shape_key_add(name="Basis")
    key = ob.shape_key_add(name=name)
    for v, d in zip(ob.data.vertices, key.data): d.co = v.co + fn(v.co)


def flex(co):
    k = max(0, (co.z - .20) / (TIP - .20))
    return V((0, -.40 * k ** 2, -.20 * k ** 2.6))


bpy.ops.wm.read_factory_settings(use_empty=True)
B.MAT = bpy.data.materials.new("fishing")
morph(B.finish(rod(), "vara"), "curva", flex)
B.finish(crank(), "manivela").location = REEL + V((.037, 0, 0))
B.finish(bobber(), "boia")
B.MAT = bpy.data.materials.new("fish")
for k, (name, f) in enumerate(FISH.items()):
    morph(B.finish(fish(k, f), "peixe_" + name), "nado", lambda co: V((0, .30 * f["length"] * (co.z / f["length"]) ** 2, 0)))
tip = V((0, bow(TIP) - .016, TIP))
print("PONTA", tuple(round(x, 3) for x in tip), tuple(round(x, 3) for x in tip + flex(tip)))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(B.ROOT, "fishing.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "fishing.glb"), export_format="GLB", export_yup=True,
                          export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("EXPORT_OK pesca")
