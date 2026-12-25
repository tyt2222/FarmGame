"""O pacote de tapetes: game/assets/rugs.glb, um objeto por tapete, com o meio na origem e deitado no chao.
Uso: python tools/dev.py modelo tapetes. A lista, os tamanhos e a pintura ficam em tools/make_rugs.py; no jogo, Rugs.make(nome).
Cor de vertice: r = sombra, g = 0 na beirada e 1 para dentro (o pelo e mais baixo e tomba na beirada), b = 1 na franja."""
import math, os, random, sys
import bpy, bmesh
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
from make_rugs import RUGS, PX, HEM

THICK = .016


def outline(shape, w, d):
    a, b, out = w / 2, d / 2, []
    if shape == "reto":
        r = .035
        for sx, sy, t0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
            for k in range(4):
                t = math.radians(t0 + 30 * k)
                out.append(V((sx * (a - r) + r * math.cos(t), sy * (b - r) + r * math.sin(t), 0)))
        return out
    if shape == "oval":
        r, n = min(a, b), 20
        for s in (1, -1):
            for k in range(n + (a > b)):
                t = math.pi * k / n - math.pi / 2
                out.append(V((s * (a - r + r * math.cos(t)), s * r * math.sin(t), 0)))
        return out
    for k in range(48):                                   # pele: corpo comprido, com quatro pontas arredondadas e o pescoco
        t = 2 * math.pi * k / 48
        r = .80 - .11 * math.cos(4 * t) + .05 * math.cos(2 * t) + .025 * math.sin(3 * t + 1) + .015 * math.sin(7 * t)
        out.append(V((a * r * math.cos(t), b * r * math.sin(t), 0)))
    top = max(abs(p.x) for p in out), max(abs(p.y) for p in out)
    return [V((p.x / top[0] * a, p.y / top[1] * b, 0)) for p in out]


def rug(name):
    shape, w, d, pile, fringe, wave = RUGS[name]
    bm = bmesh.new()
    uv, col = bm.loops.layers.uv.new("UVMap"), bm.loops.layers.float_color.new("Col")
    full = w * PX + HEM
    lift = lambda p: wave * (1 + math.sin(p.x * 5.2 + .5 * math.sin(p.y * 2.4))) * min(1, (w / 2 - abs(p.x)) / .25) if wave else 0

    def face(pts, inner, shade=1.0, uvs=None, tail=0.0):
        f = bm.faces.new([bm.verts.new(p) for p in pts])
        for l, p, i, k in zip(f.loops, pts, inner, range(9999)):
            l[uv].uv = uvs[k] if uvs else (((p.x / w + .5) * (w * PX - 2) + 1) / full, min(max(p.y / d + .5, .006), .994))
            l[col] = (shade, i, tail, 1)
        f.smooth = False

    ring = outline(shape, w, d)
    n = len(ring)
    if wave:                                              # tecido solto: tiras de lado a lado
        m = 32
        rows = [V((-w / 2 + w * k / m, 0, 0)) for k in range(m + 1)]
        at = lambda k, y, z: V((rows[k].x, y, z + lift(V((rows[k].x, y, 0)))))
        for k in range(m):
            ys = [-d / 2 + d * j / 6 for j in range(7)]
            for y0, y1 in zip(ys, ys[1:]): face([at(k, y0, THICK), at(k + 1, y0, THICK), at(k + 1, y1, THICK), at(k, y1, THICK)], [1] * 4)
            face([at(k, -d / 2, 0), at(k + 1, -d / 2, 0), at(k + 1, -d / 2, THICK), at(k, -d / 2, THICK)], [0] * 4, .72)
            face([at(k + 1, d / 2, 0), at(k, d / 2, 0), at(k, d / 2, THICK), at(k + 1, d / 2, THICK)], [0] * 4, .72)
        for k, s in ((0, -1), (m, 1)):
            q = [at(k, -s * d / 2, 0), at(k, s * d / 2, 0), at(k, s * d / 2, THICK), at(k, -s * d / 2, THICK)]
            face(q[::-1] if s > 0 else q[::-1], [0] * 4, .72)
    else:
        bev = .006
        inset = lambda p, k: V((p.x * (1 - k / (w / 2)), p.y * (1 - k / (d / 2)), 0))
        rings = [(ring, 0, 0), (ring, THICK - bev, 0), ([inset(p, bev) for p in ring], THICK, .15 if pile else 1)]
        if pile: rings += [([inset(p, .05) for p in ring], THICK, .8), ([inset(p, .11) for p in ring], THICK, 1)]
        for (r0, z0, i0), (r1, z1, i1) in zip(rings, rings[1:]):
            for k in range(n):
                p, q, u, v = r0[k] + V((0, 0, z0)), r0[(k + 1) % n] + V((0, 0, z0)), r1[(k + 1) % n] + V((0, 0, z1)), r1[k] + V((0, 0, z1))
                face([p, q, u, v], [i0, i0, i1, i1], .78 if z1 < THICK else 1.0)
        last, z, i = rings[-1]
        face([p + V((0, 0, z)) for p in last], [i] * n)
    if fringe:                                            # franja: um tufo chato a cada 4 cm, meio torto
        rnd = random.Random(name)
        k = round(d / .042)
        for s in (-1, 1):
            for j in range(k):
                y = -d / 2 + d * (j + .5) / k
                L, lean = rnd.uniform(.070, .095), rnd.uniform(-.014, .014)
                p0, p1 = V((s * (w / 2 - .008), y, .012)), V((s * (w / 2 + L * .5), y + lean * .4, .012))
                p2 = V((s * (w / 2 + L), y + lean, .004))
                sec = lambda p, a, h: [p + V((0, -a, 0)) - V((0, 0, min(p.z, h))), p + V((0, -a * .6, h * .6)), p + V((0, a * .6, h * .6)), p + V((0, a, 0)) - V((0, 0, min(p.z, h)))]
                A, M, E = sec(p0, .011, .010), sec(p1, .015, .010), sec(p2, .008, .005)
                v = .02 + .96 * (j + .5) / k
                for r0, r1, t0, t1 in ((A, M, 0, .5), (M, E, .5, 1)):
                    for e in range(3):
                        q = [r0[e], r1[e], r1[e + 1], r0[e + 1]]
                        tone = (1 - 2 / full - 5 / full * (1 - t0), v)
                        face(q if s > 0 else q[::-1], [0] * 4, (.82, 1, .9)[e] * (1 - .1 * t0), [tone] * 4, 1)
                face(E if s > 0 else E[::-1], [0] * 4, .7, [(1 - 3 / full, v)] * 4, 1)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    me.materials.append(B.MAT)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    print("TRIS", name, sum(len(p.vertices) - 2 for p in me.polygons))


bpy.ops.wm.read_factory_settings(use_empty=True)
B.MAT = bpy.data.materials.new("rugs")
for name in RUGS: rug(name)
bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "rugs.glb"), export_format="GLB", export_yup=True,
                          export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("EXPORT_OK tapetes")
