"""Mochila low poly da interface. Roda no Blender:
blender -b --factory-startup -P tools/build_backpack.py  ->  game/assets/backpack.glb
Frente = -Y, cima = +Z. Faces chapadas e cores lisas: ela e fotografada como icone."""
import bpy, bmesh, math, os, random
from mathutils import Vector as V

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "backpack.glb")
rnd = random.Random(4)


def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c] + [1]


def mat(name, h):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = srgb(h)
    b.inputs["Roughness"].default_value = .85
    return m


def add(bm, m, name):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def loft(rings, m, name="peca", jit=0.0):
    """Aneis de pontos ligados em sequencia, tampados nas pontas."""
    bm = bmesh.new()
    vs = [[bm.verts.new(V(p) + V((rnd.uniform(-jit, jit), rnd.uniform(-jit, jit), rnd.uniform(-jit, jit)))) for p in r] for r in rings]
    n = len(vs[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(vs[0])
    bm.faces.new(vs[-1])
    return add(bm, m, name)


def oval(cx, cy, z, w, d, n=12, p=.6):
    """Anel entre o circulo e o retangulo (p menor = mais quadrado)."""
    out = []
    for i in range(n):
        a = math.tau * (i + .5) / n
        c, s = math.cos(a), math.sin(a)
        out.append((cx + w * math.copysign(abs(c) ** p, c), cy + d * math.copysign(abs(s) ** p, s), z))
    return out


def box(c, size, m, bevel=.02):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = V((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + V(c)
    if bevel:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES")
    return add(bm, m, "caixa")


def band(path, wide, thick, m, across=V((1, 0, 0))):
    """Correia: faixa que segue os pontos, larga na direcao 'across'."""
    pts = [V(p) for p in path]
    rings = []
    for i, p in enumerate(pts):
        along = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = across.normalized() * wide / 2
        up = along.cross(across).normalized() * thick / 2
        rings.append([p - side - up, p + side - up, p + side + up, p - side + up])
    return loft(rings, m, "correia")


def buckle(c, w, h, gold, t=.022):
    x, y, z = c
    for dx in (-w / 2, w / 2):
        box((x + dx, y, z), (t, .03, h + t), gold, .005)
    for dz in (-h / 2, h / 2):
        box((x, y, z + dz), (w + t, .03, t), gold, .005)
    box((x, y - .006, z), (t * .8, .025, h), gold, .003)


bpy.ops.wm.read_factory_settings(use_empty=True)
LONA, LONA2, COURO = mat("lona", "8a5a38"), mat("lona2", "9a6942"), mat("couro", "543221")
ROLO, ROLO2, OURO = mat("rolo", "d9bd86"), mat("rolo2", "a98a58"), mat("ouro", "e8b84a")
CORDA, REFORCO = mat("corda", "c2a06a"), mat("reforco", "c8ab7c")

# corpo: mais largo embaixo, fecha em cima
loft([oval(0, 0, .00, .34, .22), oval(0, 0, .09, .43, .28), oval(0, 0, .30, .43, .29),
      oval(0, 0, .55, .38, .26), oval(0, 0, .74, .32, .22), oval(0, 0, .82, .23, .15)], LONA, "corpo", .008)
# tampa caindo na frente, em bico
flap = [V((-.30, -.20, .76)), V((.30, -.20, .76)), V((.27, -.30, .58)), V((.10, -.325, .43)), V((-.10, -.325, .43)), V((-.27, -.30, .58))]
loft([[p + V((0, .06, 0)) for p in flap], [p + V((0, -.035, 0)) for p in flap]], mat("tampa", "6b4029"), "tampa")
for a, b in zip(flap[1:], flap[2:] + flap[:1]):   # costura
    for k in range(4):
        p = a.lerp(b, (k + .5) / 4) * .94 + V((0, 0, .60)) * .06
        box((p.x, p.y - .043 - (.02 if p.z < .6 else 0), p.z), (.024, .014, .024), CORDA, 0)
# correia do meio com fivela
band([(0, -.19, .80), (0, -.315, .68), (0, -.36, .50), (0, -.34, .30), (0, -.30, .22)], .085, .025, COURO)
buckle((0, -.378, .47), .11, .11, OURO)
# rolo de cobertor em cima
for name_y, r, m in ((0, .165, ROLO),):
    loft([[(x, name_y + r * k * math.cos(math.tau * i / 10), .99 + r * k * math.sin(math.tau * i / 10)) for i in range(10)]
          for x, k in ((-.53, .86), (-.47, 1), (.47, 1), (.53, .86))], m, "rolo", .006)
for side in (-1, 1):   # espiral na ponta
    for r, m in ((.118, ROLO2), (.085, ROLO), (.052, ROLO2), (.022, ROLO)):
        x = side * (.531 + .004 * (.118 - r) * 60)
        loft([[(x + side * d, r * math.cos(math.tau * i / 10), .99 + r * math.sin(math.tau * i / 10)) for i in range(10)] for d in (-.006, .006)], m, "espiral")
for x in (-.24, .24):   # correias que prendem o rolo
    ring = [(x, .182 * math.cos(a), .99 + .182 * math.sin(a)) for a in [math.radians(d) for d in range(-35, 236, 30)]]
    band(ring[::-1], .085, .028, COURO)
    band([(x, -.17, .90), (x, -.245, .76), (x * .95, -.30, .62)], .075, .024, COURO)
    buckle((x, -.215, .89), .10, .085, OURO)
# alca de cima
band([(-.10, .13, .80), (-.085, .15, 1.20), (0, .15, 1.27), (.085, .15, 1.20), (.10, .13, .80)], .04, .035, COURO, V((0, 1, 0)))
# bolsos dos lados
for side in (-1, 1):
    x = side * .47
    loft([oval(x, -.06, .07, .10, .15, 8, .45), oval(x, -.07, .14, .135, .19, 8, .45), oval(x, -.06, .39, .12, .17, 8, .45)], LONA2, "bolso", .006)
    loft([oval(x, -.07, .355, .142, .20, 8, .45), oval(x, -.065, .43, .128, .18, 8, .45), oval(x, -.05, .465, .07, .11, 8, .45)], LONA, "aba", .004)
    box((x, -.268, .34), (.055, .02, .12), COURO, .006)
    buckle((x, -.285, .33), .062, .058, OURO, .016)
    # corda amarrada no lado
    for z in (.60, .635):
        band([(side * .20, -.265, z), (side * .34, -.215, z - .015), (side * .415, -.09, z), (side * .40, .12, z)], .028, .028, CORDA, V((0, 0, 1)))
    box((side * .405, -.12, .60), (.06, .06, .10), CORDA, .015)
    box((side * .41, -.14, .525), (.05, .05, .07), COURO, .012)
    # reforco nos cantos de baixo
    loft([oval(side * .28, -.19, -.005, .09, .09, 8), oval(side * .29, -.21, .07, .085, .085, 8), oval(side * .28, -.22, .13, .03, .04, 8)], REFORCO, "canto", .006)
# remendo costurado
box((.17, -.292, .24), (.15, .03, .14), REFORCO, .006)
for dx, dz in ((-.075, .05), (-.075, -.04), (.075, .04), (.075, -.05), (-.03, .07), (.04, -.07)):
    box((.17 + dx, -.305, .24 + dz), (.045 if abs(dx) > .05 else .012, .012, .012 if abs(dx) > .05 else .045), COURO, 0)

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True)
print("EXPORT_OK mochila")
