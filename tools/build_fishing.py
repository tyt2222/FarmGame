"""Gera game/assets/fishing.glb: vara, manivela, boia com anzol, os peixes e o bau do tesouro.
Uso: blender -b --factory-startup -P tools/build_fishing.py

Vara de pe em +Z com a origem no meio do punho; carretilha e linha do lado de -Y (a frente no Godot, +Z) e manivela
em +X. Peixes pendurados pela boca: origem na boca, corpo para -Z. As medidas estao repetidas em fishing.gd.
"""
import math, os, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
from fish_shapes import FISH, SHEET, at, cell, fins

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
    cx, cy, W, H = cell(k, f)
    uv = lambda p: ((cx + .5 + (W - 1) * B.clamp(0, 1, -p.z / L)) / SHEET[0], 1 - (cy + B.clamp(.5, H - .5, H / 2 - p.x / L * W)) / SHEET[1])
    def solid(vs, fs): g.solid(vs, fs, [tuple(uv(vs[i]) for i in q) for q in fs])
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
        g.solid(vs + [v + V((.004, s * .004, 0)) for v in vs], [(0, 1, 2, 3), (4, 5, 6, 7)], [(uv(V((at(f["top"], (f["dorsal"][0] + f["dorsal"][1]) / 2) * L + .5 * f["dorsal"][2] * L, 0, -(f["dorsal"][0] + .4 * (f["dorsal"][1] - f["dorsal"][0])) * L)) if "tail_fin" in f else V((0, 0, -.97 * L))),) * 4] * 2)
    return g


CW, CD, CH = .50, .34, .24                    # bau: largura, fundo e altura da caixa


def chest():
    """Caixa do bau, com a origem no meio do fundo. A tampa gira na aresta de tras (chest_lid)."""
    g = B.Mesh()
    for k in range(2):
        for s in (-1, 1): g.beam([V((-CW / 2, s * (CD / 2 - .02), .06 + .12 * k)), V((CW / 2, s * (CD / 2 - .02), .06 + .12 * k))], (.118, .04), COPPER, up=V((0, s, 0)))
    for s in (-1, 1):
        g.beam([V((s * (CW / 2 - .024), 0, .006)), V((s * (CW / 2 - .024), 0, CH - .008))], (CD - .085, .036), COPPER, up=V((s, 0, 0)))
        for q in (-1, 1): g.beam([V((s * (CW / 2 - .035), q * (CD / 2 + .004), -.006)), V((s * (CW / 2 - .035), q * (CD / 2 + .004), CH + .002))], (.075, .018), IRON, up=V((0, q, 0)))
        g.beam([V((s * (CW / 2 + .006), -CD / 2 + .01, .03)), V((s * (CW / 2 + .006), CD / 2 - .01, .03))], (.055, .018), IRON, up=V((s, 0, 0)))
    g.beam([V((-CW / 2 + .05, 0, .014)), V((CW / 2 - .05, 0, .014))], (CD - .085, .02), DARK, up=V((0, 0, 1)))
    g.beam([V((0, -CD / 2 - .008, CH - .115)), V((0, -CD / 2 - .008, CH - .004))], (.11, .026), WRAP, up=V((0, -1, 0)))
    g.beam([V((0, -CD / 2 - .023, CH - .085)), V((0, -CD / 2 - .023, CH - .040))], (.022, .008), DARK, up=V((0, -1, 0)))
    return g


def chest_lid():
    """Origem na dobradica: a tampa abaulada vai para -Y e abre para tras."""
    g = B.Mesh()
    arc = [math.pi * k / 5 for k in range(6)]
    p = lambda x, a, r=0.0: V((x, -CD / 2 + math.cos(a) * (CD / 2 + r), .006 + math.sin(a) * (.125 + r)))
    for i, (a, b) in enumerate(zip(arc, arc[1:])):
        m = (a + b) / 2
        r = -.010 - .006 * (i % 2)
        g.beam([p(-CW / 2 - .008 + .005 * (i % 2), m, r), p(CW / 2 + .008 - .005 * (i % 2), m, r)], ((p(0, a) - p(0, b)).length + .012, .03), COPPER, up=V((0, math.cos(m) * .13, math.sin(m) * .17)).normalized())
    for s in (-1, 1):
        g.loft([[p(s * x, a, -.022) for a in arc] for x in (CW / 2 - .035, CW / 2 - .008)], COPPER)
        for a, b in zip(arc, arc[1:]): g.beam([p(s * (CW / 2 - .035), a, .010), p(s * (CW / 2 - .035), b, .010)], (.075, .018), IRON, up=V((0, math.cos((a + b) / 2), math.sin((a + b) / 2))))
    g.beam([V((0, -CD - .012, -.02)), V((0, -CD - .012, .055))], (.085, .022), WRAP, up=V((0, -1, 0)))
    return g


def chest_gold():
    """O monte de moedas. Fileira creme: a cor do ouro e do jogo."""
    g = B.Mesh()
    ring = lambda r, z: [V((math.cos(2 * math.pi * k / 10) * r * (CW / 2 - .05), math.sin(2 * math.pi * k / 10) * r * (CD / 2 - .045), z)) for k in range(10)]
    g.loft([ring(1, CH - .09), ring(.98, CH - .05), ring(.62, CH + .005), ring(.2, CH + .03)], CREAM)
    for k in range(9):
        a, r = k * 2.4, .25 + .55 * (k % 3) / 2
        c = V((math.cos(a) * r * (CW / 2 - .09), math.sin(a) * r * (CD / 2 - .08), CH + .035 - .07 * r))
        n = V((math.cos(a) * .5 * r + .15, math.sin(a) * .5 * r, 1)).normalized()
        g.tube([c - n * .009, c + n * .009], .042, CREAM, n=8)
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
B.finish(chest(), "bau")
B.finish(chest_lid(), "bau_tampa").location = V((0, CD / 2, CH))
B.finish(chest_gold(), "bau_ouro")
B.MAT = bpy.data.materials.new("fish")
for k, (name, f) in enumerate(FISH.items()):
    morph(B.finish(fish(k, f), "peixe_" + name), "nado", lambda co: V((0, .30 * f["length"] * (co.z / f["length"]) ** 2, 0)))
tip = V((0, bow(TIP) - .016, TIP))
print("PONTA", tuple(round(x, 3) for x in tip), tuple(round(x, 3) for x in tip + flex(tip)))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(B.ROOT, "fishing.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "fishing.glb"), export_format="GLB", export_yup=True,
                          export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("EXPORT_OK pesca")
