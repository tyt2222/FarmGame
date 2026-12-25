"""Folha da oficina: cada prop de tools/houses/oficina.py numa linha, com as versoes lado a lado, e o verificador so nelas.
Uso: python tools/dev.py prop [jarro fogao ...]     sai em build/testes/props.png"""
import os, sys, math, time
import bpy
from mathutils import Vector as V

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import build_houses as H
import check_model as K

CELL, ROW, TEX = 1.0, 2.3, os.path.join(ROOT, "game", "assets", "textures")
SHEETS = {"moveis": "driftwood", "estrutura": "driftwood", "pano": "props", "pedra": "stone", "oleo": "props", "copo": "props", "liquido": "props"}


def material(part):
    """A textura do jogo em pixels vivos, com a sombra de contato da cor de vertice."""
    mat = bpy.data.materials.new(part)
    mat.use_nodes = True
    t = mat.node_tree
    t.nodes.clear()
    out = t.nodes.new("ShaderNodeOutputMaterial")
    if part == "chama":
        e = t.nodes.new("ShaderNodeEmission")
        e.inputs[0].default_value, e.inputs[1].default_value = (1, .33, .05, 1), 2.2
        t.links.new(e.outputs[0], out.inputs[0])
        return mat
    img, ao, mix, bsdf = (t.nodes.new(n) for n in ("ShaderNodeTexImage", "ShaderNodeVertexColor", "ShaderNodeMixRGB", "ShaderNodeBsdfDiffuse"))
    img.image = bpy.data.images.load(os.path.join(TEX, (part[2:] if part.startswith("t_") else SHEETS.get(part, "props")) + ".png"), check_existing=True)
    img.interpolation = "Closest"
    ao.layer_name = "Col"
    mix.blend_type, mix.inputs[0].default_value = "MULTIPLY", .85
    for a, b in ((img.outputs[0], mix.inputs[1]), (ao.outputs[0], mix.inputs[2]), (mix.outputs[0], bsdf.inputs[0]), (bsdf.outputs[0], out.inputs[0])): t.links.new(a, b)
    return mat


def label(text, at, size, mat):
    c = bpy.data.curves.new(text, "FONT")
    c.body, c.size, c.align_x = text, size, "CENTER"
    o = bpy.data.objects.new(text, c)
    o.location, o.rotation_euler = at, (math.radians(62), 0, 0)
    c.materials.append(mat)
    bpy.context.scene.collection.objects.link(o)


def main(names):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    H.use("barlow")
    H.RH = 1.0                                           # canos cortados: na folha so interessa o fogao
    H.B.MAT = bpy.data.materials.new("base")
    unknown = [n for n in names if n not in H.OFICINA]
    if unknown: sys.exit("Error: prop desconhecido %s; existem: %s" % (unknown, ", ".join(H.OFICINA)))
    names = names or list(H.OFICINA)
    mats, bad = {}, 0
    ink = bpy.data.materials.new("ink")
    ink.diffuse_color = (0, 0, 0, 1)
    wide = max(len(H.OFICINA[n]) for n in names)
    for j, name in enumerate(names):
        for i, (version, make) in enumerate(H.OFICINA[name].items()):
            m = {k: H.S.Mesh() for k in ("moveis", "pano")}
            make(m, V((0, 0, 0)), V((0, -1, 0)))
            m = {k: g for k, g in m.items() if len(g.bm.verts)}
            every, obs = list(m.values()), []
            for k, g in m.items():
                if name == "fogao":                      # cano cortado: so interessa a caixa
                    for v in g.bm.verts: v.co.z = min(v.co.z, 1.0)
                ob = H.B.finish(g, "%s %s %s" % (name, version, k), [o for o in every if o is not g])
                ob.data.materials.clear()
                ob.data.materials.append(mats.setdefault(k, material(k)))
                obs.append(ob)
                if k == "chama":                         # so um pavio no modelo: aqui vira um cone aceso
                    vs = [v.co for v in ob.data.vertices]
                    for a in range(0, len(vs), 8):
                        low = sorted(range(a, a + 8), key=lambda b: vs[b].z)[:4]
                        mid = sum((vs[b] for b in low), V()) / 4
                        for b in low: ob.data.vertices[b].co = mid + (vs[b] - mid) * 5
            pts = [v.co for ob in obs for v in ob.data.vertices]
            lo, hi = (V([f(p[a] for p in pts) for a in range(3)]) for f in (min, max))
            if version != "hoje": bad += K.report("%s %s" % (name, version), K.triangles([o for o in obs if not o.name.endswith("chama")]), False)
            size = hi - lo
            s = min(.74 / max(size.x, .01), .80 / max(size.z, .01), .8 / max(size.y, .01))
            at = V((i * CELL, -j * ROW, 0))
            for ob in obs:
                ob.scale = (s, s, s)
                ob.location = at - V(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z)) * s
            label("%s %s   %.0f x %.0f cm" % (name, version, size.x * 100, size.z * 100), at + V((0, -.56, .01)), .068, ink)
    scene = bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=60)
    floor = bpy.data.materials.new("chao")
    floor.use_nodes = True
    floor.node_tree.nodes.clear()
    d, o = floor.node_tree.nodes.new("ShaderNodeBsdfDiffuse"), floor.node_tree.nodes.new("ShaderNodeOutputMaterial")
    d.inputs[0].default_value = (.42, .36, .30, 1)
    floor.node_tree.links.new(d.outputs[0], o.inputs[0])
    bpy.context.object.data.materials.append(floor)
    sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = 3.0, .03, (1, .93, .82)
    sun.rotation_euler = (math.radians(38), math.radians(-28), 0)
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new("ceu")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background") or world.node_tree.nodes.new("ShaderNodeBackground")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (.75, .82, 1, 1), .75
    scene.world = world
    tilt = math.radians(62)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    rows = len(names)
    seen = rows * ROW * math.cos(tilt) + .55 * math.sin(tilt) + .1          # altura vista, no plano da camera
    cam.data.ortho_scale = wide * CELL + .1
    cam.rotation_euler = (tilt, 0, 0)
    mid = V(((wide - 1) / 2 * CELL, -(rows - 1) / 2 * ROW - .06, .36))
    cam.location = mid + V((0, -math.sin(tilt), math.cos(tilt))) * 20
    scene.collection.objects.link(cam)
    scene.camera = cam
    r = scene.render
    r.resolution_x = 1600
    r.resolution_y = int(1600 * seen / (wide * CELL + .1))
    if r.resolution_y > r.resolution_x: cam.data.ortho_scale = seen           # o Blender mede pelo lado maior
    for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            r.engine = e
            break
        except TypeError: pass
    scene.eevee.taa_render_samples = 16
    scene.view_settings.view_transform = "Standard"
    r.filepath = os.path.join(ROOT, "build", "testes", "props.png")
    t = time.time()
    bpy.ops.render.render(write_still=True)
    print("PROPS_OK %d defeito(s), desenho em %.0f s" % (bad, time.time() - t))


main(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
