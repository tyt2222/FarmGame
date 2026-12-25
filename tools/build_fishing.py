"""Gera game/assets/fishing.glb: a boia com anzol, os peixes e o bau do tesouro. A vara sai de build_rod.py.
Uso: blender -b --factory-startup -P tools/build_fishing.py

Peixes pendurados pela boca: origem na boca, corpo para -Z. As medidas estao repetidas em fishing.gd.
"""
import math, os, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
from fish_model import fish
from fish_shapes import FISH

WOOD, WRAP, IRON, LINE, RED, CREAM, DARK, COPPER = range(8)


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


bpy.ops.wm.read_factory_settings(use_empty=True)
B.MAT = bpy.data.materials.new("fishing")
B.finish(bobber(), "boia")
B.finish(chest(), "bau")
B.finish(chest_lid(), "bau_tampa").location = V((0, CD / 2, CH))
B.finish(chest_gold(), "bau_ouro")
B.MAT = bpy.data.materials.new("fish")
for k, (name, f) in enumerate(FISH.items()):
    morph(B.finish(fish(B.Mesh(), k, f), "peixe_" + name), "nado", lambda co: V((0, .30 * f["length"] * (co.z / f["length"]) ** 2, 0)))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(B.ROOT, "fishing.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "fishing.glb"), export_format="GLB", export_yup=True,
                          export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("EXPORT_OK pesca")
