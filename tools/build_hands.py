"""Gera game/assets/map_hands.glb: as maos que seguram o mapa em primeira pessoa (ui/chart.gd).
Uso: python tools/dev.py modelo maos

So a direita; a esquerda e ela espelhada no jogo. A origem e a beirada do papel, que fica em z = 0 para -X; quem olha esta em +Z e
a mao vem de baixo, por tras: na frente so aparece o polegar. Pecas: mao_pele, unha_pele, manga_pano (so com blusa de manga comprida).
"""
import math, os
import bpy
from mathutils import Vector as V

P = lambda x, y, z: V((x, -z, y))       # eixos do Godot


def tube(name, path, n=16, wide=1.0, up=P(0, 0, 1), caps=True):
    """Volume liso por uma linha: path = [(ponto, raio)]; wide achata na direcao de up."""
    pts = []
    for i in range(len(path) - 1):           # curva passando pelos pontos
        a, b, c, d = (path[min(max(k, 0), len(path) - 1)] for k in (i - 1, i, i + 1, i + 2))
        for k in range(5):
            t = k / 5
            f = lambda a, b, c, d: .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
            pts.append((f(a[0], b[0], c[0], d[0]), f(a[1], b[1], c[1], d[1])))
    pts.append(path[-1])
    first, last = pts[0], pts[-1]
    d0, d1 = (pts[1][0] - first[0]).normalized(), (last[0] - pts[-2][0]).normalized()
    if caps:                                  # pontas redondas
        ends = [(math.sin(a), math.cos(a)) for a in (math.pi / 2 * k / 4 for k in range(1, 5))]
        pts = [(first[0] - d0 * first[1] * s, max(first[1] * c, 1e-4)) for s, c in reversed(ends)] + pts + [(last[0] + d1 * last[1] * s, max(last[1] * c, 1e-4)) for s, c in ends]
    verts, faces = [], []
    for i, (p, r) in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)][0] - pts[max(i - 1, 0)][0]).normalized()
        x = d.cross(up).normalized()
        y = x.cross(d).normalized()
        verts += [p + (x * math.cos(a) + y * math.sin(a) * wide) * r for a in (2 * math.pi * k / n for k in range(n))]
    for i in range(len(pts) - 1):
        faces += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    faces += [tuple(range(n))[::-1], tuple(range(len(verts) - n, len(verts)))]
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def apply(ob, kind, **how):
    bpy.context.view_layer.objects.active = ob
    m = ob.modifiers.new(kind, kind)
    for k, v in how.items(): setattr(m, k, v)
    bpy.ops.object.modifier_apply(modifier=m.name)


def melt(name, parts, voxel, smooth, faces):
    """Junta os volumes numa pele so, sem emendas."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts: o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    ob = parts[0]
    ob.name = ob.data.name = name
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    apply(ob, "REMESH", mode="VOXEL", voxel_size=voxel)
    apply(ob, "SMOOTH", factor=.5, iterations=smooth)
    apply(ob, "DECIMATE", ratio=min(1, faces / len(ob.data.polygons)))
    return ob


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    elbow, wrist = P(.215, -.25, .035), P(.082, -.082, -.008)
    parts = [
        tube("braco", [(elbow, .037), (P(.145, -.162, .012), .032), (wrist, .0255), (P(.062, -.055, -.018), .027)], wide=.88),
        tube("palma", [(P(.070, -.062, -.016), .027), (P(.050, -.026, -.026), .035), (P(.030, .008, -.034), .036), (P(.014, .030, -.038), .030)], wide=.62),
        tube("polegar", [(P(.064, -.046, -.010), .022), (P(.046, -.018, .006), .0205), (P(.020, .006, .018), .0165), (P(-.006, .026, .0195), .0148), (P(-.026, .042, .0165), .0135), (P(-.034, .049, .0145), .0105)], wide=.90),
    ]
    for k in range(4):      # os outros dedos, por tras do papel
        y = .046 - k * .021
        parts.append(tube("dedo", [(P(.026, y - .010, -.036), .012), (P(-.010, y, -.030), .0115), (P(-.046 + .005 * abs(k - 1), y + .005, -.018), .0095)]))
    hand = melt("mao_pele", parts, .0022, 9, 3600)
    nail = tube("unha", [(P(-.015, .0340, .0325), .0068), (P(-.025, .0415, .0300), .0078), (P(-.0345, .0490, .0250), .0066)], wide=.34, up=P(-.25, .2, 1).normalized())
    nail = melt("unha_pele", [nail], .0010, 3, 500)
    sleeve = tube("manga_pano", [(elbow + P(.02, -.025, .005), .053), (P(.160, -.181, .017), .046), (P(.104, -.110, -.002), .040)], wide=.92, caps=False)
    cuff = tube("punho", [(P(.114, -.123, .001), .044), (P(.094, -.098, -.005), .042)], wide=.92)
    sleeve = melt("manga_pano", [sleeve, cuff], .0030, 4, 1200)
    mat = bpy.data.materials.new("maos")
    for ob in (hand, nail, sleeve):
        ob.data.materials.append(mat)
        for f in ob.data.polygons: f.use_smooth = True
    bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "map_hands.glb"),
                              export_format="GLB", export_yup=True, export_animations=False)
    print("EXPORT_OK map_hands")


if __name__ == "__main__":
    build()
