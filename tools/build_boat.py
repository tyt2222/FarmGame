"""Gera game/assets/boat.glb: casco e dois remos soltos, cada um com a origem no ponto em que gira.
Uso: blender -b --factory-startup -P tools/build_boat.py

Proa em -Y (vira +Z no Godot). Altura 0 = fundo da quilha. As medidas saem do corpo do personagem:
banco na altura do joelho e cabos dos remos ao alcance dos bracos. Ver SEAT, FLOOR e LOCK em boat.gd.
"""
import math, os, random
import bpy, bmesh
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

ROOT = os.path.dirname(os.path.abspath(__file__))
HALF, BEAM = 1.42, .58          # meio comprimento e meia boca
FLOOR, SEAT = .095, .385        # alturas do estrado e do banco
LOCK = V((.592, .29, .560))     # forqueta: o remador senta em y=0 olhando para a popa (+Y)
TILE = 128 * .012               # metros por volta da textura
# secao do casco: (fracao da meia boca, fracao da altura), da quilha ao bordo
CHINE = [(.40, 0), (.70, .17), (.89, .42), (.975, .70), (1.02, 1.0)]
random.seed(5)


def clamp(a, b, x): return min(b, max(a, x))
def half_breadth(t): return .040 + (BEAM - .040) * (1 - abs(t) ** 2.4)
def keel(t): return .15 * abs(t) ** 3
def sheer(t): return .46 + (.20 if t < 0 else .15) * abs(t) ** 2.2  # a proa sobe um pouco mais


def hull(t, x, h, out=0):
    """Ponto do casco: t -1 (proa)..1 (popa), x fracao da meia boca, h fracao da altura."""
    rake = .13 * abs(t) ** 3 * (h - .4)
    return V((half_breadth(t) * x + out, math.copysign(HALF * abs(t) + rake, t), keel(t) + (sheer(t) - keel(t)) * h))


def breadth_at(t, z):
    """Meia largura interna do casco na altura z."""
    h = clamp(0, 1, (z - keel(t)) / (sheer(t) - keel(t)))
    for (xa, ha), (xb, hb) in zip(CHINE, CHINE[1:]):
        if h <= hb: return half_breadth(t) * (xa + (xb - xa) * (h - ha) / (hb - ha))
    return half_breadth(t) * CHINE[-1][0]


class Mesh:
    def __init__(self): self.bm = bmesh.new(); self.uv = self.bm.loops.layers.uv.new("UVMap")

    def solid(self, verts, faces, uvs):
        vs = [self.bm.verts.new(p) for p in verts]
        fs = []
        for f, u in zip(faces, uvs):
            face = self.bm.faces.new([vs[i] for i in f])
            for l, c in zip(face.loops, u): l[self.uv].uv = c
            fs.append(face)
        bmesh.ops.recalc_face_normals(self.bm, faces=fs)

    def loft(self, rings, row, round_=False, u0=None, stretch=1):
        """Costura secoes. Nas tabuas (4 pontos) cada lado largo recebe a fileira inteira da textura."""
        n, m = len(rings[0]), len(rings)
        u0 = random.random() if u0 is None else u0
        us = [u0]
        for a, b in zip(rings, rings[1:]):
            us.append(us[-1] + (sum(b, V()) / n - sum(a, V()) / n).length / TILE * stretch)
        tv = lambda f: 1 - (row + .03 + .94 * f) / 8
        width = [sum((r[(i + 1) % n] - r[i]).length for r in rings) / m for i in range(n)]
        faces, uvs = [], []
        for j in range(m - 1):
            for i in range(n):
                k = (i + 1) % n
                if round_: fa, fb = .12 + .76 * i / n, .12 + .76 * (i + 1) / n
                elif width[i] > .55 * max(width): fa, fb = ((1, 0) if i in (0, 3) else (0, 1))
                else: fa, fb = ((.16, .04) if i < 2 else (.80, .92))  # cantos: claros em cima, escuros embaixo
                faces.append((j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i))
                uvs.append(((us[j], tv(fa)), (us[j], tv(fb)), (us[j + 1], tv(fb)), (us[j + 1], tv(fa))))
        for j in (0, m - 1):
            faces.append(tuple(j * n + i for i in range(n)))
            c = sum(rings[j], V()) / n
            uvs.append(tuple((u0 + .02 * math.cos(2 * math.pi * i / n), tv(.35 + .2 * math.sin(2 * math.pi * i / n))) for i in range(n)))
        self.solid([p for r in rings for p in r], faces, uvs)

    def beam(self, path, size, row, up=V((0, 0, 1)), **kw):
        """Viga de secao retangular (largura, espessura na direcao up)."""
        rings = []
        for i, p in enumerate(path):
            d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            s = d.cross(up).normalized()
            w, h = size[i] if isinstance(size, list) else size
            q = s.cross(d).normalized()
            rings.append([p + s * w / 2 - q * h / 2, p + s * w / 2 + q * h / 2, p - s * w / 2 + q * h / 2, p - s * w / 2 - q * h / 2])
        self.loft(rings, row, **kw)

    def tube(self, path, radii, row, n=6, closed=False, **kw):
        rings = []
        m = len(path)
        flat = sum((path[i - 1].cross(p) for i, p in enumerate(path)), V()).normalized() if closed else None     # normal do plano do aro
        for i, p in enumerate(path):
            a, b = (path[i - 1], path[(i + 1) % m]) if closed else (path[max(i - 1, 0)], path[min(i + 1, m - 1)])
            d = (b - a).normalized()
            x = d.cross(V((0, 0, 1)) if abs(d.z) < .8 else V((1, 0, 0))).normalized()
            if closed and abs(flat.z) < .8: x = (flat - d * flat.dot(d)).normalized()   # aro em pe: a mesma referencia na volta toda, senao ele torce
            y = d.cross(x)
            r = radii[i] if isinstance(radii, list) else radii
            rings.append([p + (x * math.cos(2 * math.pi * k / n) + y * math.sin(2 * math.pi * k / n)) * r for k in range(n)])
        if closed: rings.append([q.copy() for q in rings[0]])
        self.loft(rings, row, round_=True, **kw)

    def hoop(self, c, n, r, thick, row, t0=0.0, t1=2 * math.pi, m=32, sides=10):
        """Rosquinha (ou um pedaco dela, de t0 a t1) com o furo virado para n, sem torcer nem abrir."""
        n = n.normalized()
        u = n.cross(V((0, 0, 1)) if abs(n.z) < .8 else V((1, 0, 0))).normalized()
        w = n.cross(u)
        steps = max(2, round(m * (t1 - t0) / (2 * math.pi)))
        rings = []
        for i in range(steps + 1):
            t = t0 + (t1 - t0) * i / steps
            out = u * math.cos(t) + w * math.sin(t)
            rings.append([c + out * (r + thick * math.cos(2 * math.pi * k / sides)) + n * (thick * math.sin(2 * math.pi * k / sides)) for k in range(sides)])
        self.loft(rings, row, round_=True)

    def coil(self, center, axis, radius, thick, turns, pitch, n=10):
        x = axis.cross(V((0, 0, 1)) if abs(axis.z) < .8 else V((1, 0, 0))).normalized()
        y = axis.cross(x)
        k = round(turns * n)
        self.tube([center + axis * pitch * (i / n - turns / 2) + (x * math.cos(2 * math.pi * i / n) + y * math.sin(2 * math.pi * i / n)) * radius
                   for i in range(k + 1)], thick, 7, n=5, stretch=2)


STATIONS = [-1, -.95, -.86, -.72, -.54, -.34, -.12, .12, .34, .54, .72, .86, .95, 1]


def build_hull():
    g = Mesh()
    jit = lambda: random.uniform(-.004, .004)
    for s in (1, -1):
        mir = lambda p: V((p.x * s, p.y, p.z))
        for k, ((xa, ha), (xb, hb)) in enumerate(zip(CHINE, CHINE[1:])):  # tabuas trincadas: a de cima monta na de baixo
            rings = []
            for t in STATIONS:
                e = 1 - abs(t) ** 8
                lo, hi = hull(t, xa, ha - (.035 if k else 0), (.020 if k else .004) * e + jit() * e), hull(t, xb, hb, .002)
                inn = (.030 * e + .006)
                rings.append([mir(q) for q in (lo, hi, hi - V((inn, 0, 0)), lo - V((inn, 0, -.004)))])
            g.loft(rings, (k * 2 + (s < 0)) % 5)
        # borda grossa, que encosta nos postes
        rim = [hull(t, 1.02, 1, -.008) for t in STATIONS]
        g.beam([mir(p + V((0, 0, .020 + jit()))) for p in rim], [(.112 - .030 * abs(t) ** 4, .064) for t in STATIONS], 5)
        # friso logo abaixo da borda, por fora
        g.beam([mir(hull(t, 1.012, .80, .014 * (1 - abs(t) ** 8))) for t in STATIONS], (.034, .048), 4)
        # cavernas e a longarina que segura os bancos
        for t in (-.66, -.40, -.13, .13 + .13, .50, .74):
            pts = [hull(t, x, h, -.036 if h else -.01) for x, h in CHINE[:-1]] + [hull(t, 1.0, .95, -.036)]
            g.beam([mir(p) for p in pts], (.050, .030), 3, up=V((-s, 0, .35)).normalized())
        g.beam([mir(V((breadth_at(t, SEAT - .06) - .058, HALF * t, SEAT - .058 + keel(t) * .5))) for t in (-.74, -.5, -.25, 0, .25, .5, .74)], (.030, .052), 1)
        # forqueta: calco de madeira e dois pinos, com o remo amarrado entre eles
        t = LOCK.y / HALF
        base = hull(t, 1.02, 1, .006)
        z = base.z + .052
        g.beam([mir(V((base.x, LOCK.y + d, z + .012))) for d in (-.125, -.105, .105, .125)], [(.072, .018), (.094, .044), (.094, .044), (.072, .018)], 0)
        for d in (-.064, .064):
            g.tube([mir(V((base.x + .004, LOCK.y + d, z + h))) for h in (0, .085, .112, .120)], [.018, .017, .022, .012], 6, n=6)
    # fundo, quilha e estrado
    for i in range(3):
        a, b = -.42 + .28 * i, -.42 + .28 * (i + 1)
        rings = [[hull(t, b, 0), hull(t, b, 0) + V((0, 0, .03)), hull(t, a, 0) + V((0, 0, .03)), hull(t, a, 0)] for t in STATIONS]
        g.loft(rings, i)
    g.beam([V((0, HALF * t, keel(t) - .016)) for t in STATIONS], (.058, .050), 3)
    ts = (-.80, -.62, -.40, -.18, .04, .26, .48, .68, .80)
    wide = [breadth_at(t, FLOOR + keel(t)) - .050 for t in ts]
    for i in range(5):
        a, b = (-1 + .4 * i) + .016, (-1 + .4 * (i + 1)) - .016
        dz = random.uniform(-.003, .003)
        rings = []
        for t, w in zip(ts, wide):
            z = FLOOR + keel(t) + dz
            rings.append([V((w * b, HALF * t, z - .022)), V((w * b, HALF * t, z)), V((w * a, HALF * t, z)), V((w * a, HALF * t, z - .022))])
        g.loft(rings, (i * 2 + 1) % 5)
    # bancos: o do meio e do remador; os outros sao para passageiros
    for y, parts, z in ((.0, (.125, .125), SEAT), (.86, (.12, .12), SEAT + .02), (-.84, (.11, .11), SEAT + .03)):
        y0 = y - sum(parts) / 2
        for i, d in enumerate(parts):
            yc = y0 + d / 2
            y0 += d
            w = breadth_at(yc / HALF, z) - .012
            q = random.uniform(-.004, .004)
            rings = [[V((x, yc + d / 2 - .004, z - .036 + q)), V((x, yc + d / 2 - .004, z + q)), V((x, yc - d / 2 + .004, z + q)), V((x, yc - d / 2 + .004, z - .036 + q))]
                     for x in (-w, -w * .5, 0, w * .5, w)]
            g.loft(rings, (5, 2)[i])
        for s in (1, -1):  # escora curva entre o banco e a borda
            t = y / HALF
            w = breadth_at(t, z)
            g.beam([V((s * (w - .105), y, z + .006)), V((s * (w - .058), y, z + .030)), V((s * (breadth_at(t, sheer(t)) - .040), y, sheer(t) - .004))], (.055, .030), 4, up=V((-s, 0, .6)).normalized())
    # travessa onde o remador apoia os pes
    w = breadth_at(.56 / HALF, FLOOR + .05) - .045
    g.beam([V((x, .60, FLOOR + .030)) for x in (-w, 0, w)], (.050, .062), 2)
    # postes de proa e popa
    for e in (-1, 1):
        rings = []
        top = sheer(e)
        for z, dy, w, d in ((keel(e) - .045, -.075, .088, .12), (keel(e) + .06, -.012, .100, .13), ((keel(e) + top) / 2, .030, .112, .13),
                            (top + .01, .066, .136, .145), (top + .105, .084, .156, .160), (top + .126, .088, .130, .136)):
            c = V((0, e * (HALF + dy), z))
            rings.append([c + V((w / 2, e * d / 2, 0)), c + V((w / 2, -e * d / 2, 0)), c + V((-w / 2, -e * d / 2, 0)), c + V((-w / 2, e * d / 2, 0))])
        g.loft(rings, 0 if e < 0 else 2)
        # joelho de madeira que amarra as duas bordas no poste
        y = e * (HALF - .06)
        rings = [[V((x, y + e * .07, top + .004)), V((x, y + e * .07, top + .034)), V((x, y - e * (.10 - abs(x) * .4), top + .030)), V((x, y - e * (.10 - abs(x) * .4), top))] for x in (-.09, 0, .09)]
        g.loft(rings, 5)
    # cabo enrolado na proa e a volta dele no poste
    y = -HALF - .080
    g.coil(V((0, y, sheer(-1) - .015)), V((0, 0, 1)), .108, .017, 3, .032, n=8)
    c = V((.02, -1.06, FLOOR + keel(-.75) + .020))
    for r, z in ((.105, 0), (.078, .004), (.092, .026), (.062, .028)):
        g.tube([c + V((math.cos(a) * r, math.sin(a) * r, z)) for a in [2 * math.pi * i / 10 for i in range(10)]], .0145, 7, n=5, closed=True, stretch=2)
    g.tube([V((.05, y + .08, sheer(-1) - .03)), V((.06, -1.30, .44)), V((.075, -1.20, .30)), V((.10, -1.10, c.z + .03))], .013, 7, n=5, stretch=2)
    return g


def build_oar(s):
    """Ao longo de X a partir da forqueta: cabo para dentro do barco, pa para fora."""
    g = Mesh()
    p = lambda x, y=0, z=0: V((s * x, y, z))
    g.tube([p(-.60), p(-.592), p(-.575), p(-.562)], [.018, .031, .033, .026], 3, n=8)             # ponta torneada
    g.tube([p(-.565), p(-.36), p(-.345)], [.023, .023, .031], 3, n=8)                           # punho
    g.tube([p(-.35), p(-.15), p(.30), p(.80), p(1.02)], [.034, .036, .036, .032, .029], 6, n=8)   # haste
    g.coil(p(0), p(1).normalized(), .043, .0145, 4, .029, n=8)                                    # corda que prende na forqueta
    # pa em folha, de pe na agua: larga na ponta, com a nervura no meio
    prof = [(.88, .024, .026), (.98, .038, .024), (1.07, .104, .018), (1.16, .130, .016), (1.40, .140, .015), (1.49, .118, .013), (1.53, .066, .010)]
    rings = [[p(x, 0, -h), p(x, th, 0), p(x, 0, h), p(x, -th, 0)] for x, h, th in prof]
    vs, fs, us = [q for r in rings for q in r], [], []
    for j in range(len(rings) - 1):
        for i in range(4):
            k = (i + 1) % 4
            fs.append((j * 4 + i, j * 4 + k, (j + 1) * 4 + k, (j + 1) * 4 + i))
            f = lambda a, j: 1 - (5 + .5 + .47 * (-rings[j][a].z / .140)) / 8
            us.append(tuple((prof[q][0] / TILE, f(a, q)) for a, q in ((i, j), (k, j), (k, j + 1), (i, j + 1))))
    for j in (0, len(rings) - 1):
        fs.append(tuple(j * 4 + i for i in range(4)))
        us.append(((0, .3),) * 4)
    g.solid(vs, fs, us)
    return g


_TREE = (None, None, None)


def one_tree(meshes):
    """Uma arvore so com todas as pecas: cada raio da sombra testa uma vez, e nao uma vez por peca. As pecas de uma casa
    pedem sempre o mesmo conjunto, entao a ultima arvore fica guardada."""
    global _TREE
    meshes = sorted(meshes, key=id)
    key = [(id(m), len(m.bm.verts), len(m.bm.faces)) for m in meshes]
    if _TREE[0] != key:
        verts, tris = [], []
        for m in meshes:
            m.bm.verts.index_update()
            n = len(verts)
            verts += [v.co.copy() for v in m.bm.verts]
            tris += [[n + l.vert.index for l in t] for t in m.bm.calc_loop_triangles()]
        _TREE = (key, BVHTree.FromPolygons(verts, tris, all_triangles=True), meshes)
    return _TREE[1]


def finish(g, name, others=()):
    """Quinas vivas, sombra de contato em cor de vertice e material unico."""
    me = bpy.data.meshes.new(name)
    bmesh.ops.dissolve_degenerate(g.bm, dist=1e-5, edges=g.bm.edges[:])
    g.bm.to_mesh(me)
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(34))
    me.materials.append(MAT)
    tree = one_tree([g, *others])
    dirs = [V((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z)) for k, z in enumerate((.25, .5, .75, .95)) for a in [2 * math.pi * (i + k * .4) / 7 for i in range(7)]]
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for p in me.polygons:
        q = p.normal.to_track_quat("Z", "Y")
        for l in p.loop_indices:
            co = me.vertices[me.loops[l].vertex_index].co.lerp(p.center, .12) + p.normal * .004
            hit = 0
            for d in dirs:
                best = tree.ray_cast(co, q @ d, .34)[3]
                if best is not None: hit += 1 - best / .42
            a = clamp(.30, 1, 1 - .85 * hit / len(dirs))
            col.data[l].color = (a, a, a, 1)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    print("TRIS", name, sum(len(p.vertices) - 2 for p in me.polygons))
    return ob


if __name__ == "__main__":  # build_fishing.py reaproveita as ferramentas acima
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MAT = bpy.data.materials.new("boat")
    finish(build_hull(), "casco")
    for s, n in ((1, "remo_e"), (-1, "remo_d")):
        finish(build_oar(s), n).location = V((s * LOCK.x, LOCK.y, LOCK.z))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "boat.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "..", "game", "assets", "boat.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK barco")
