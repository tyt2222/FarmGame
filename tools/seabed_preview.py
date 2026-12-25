"""Folha do fundo do mar: cada naufragio de tools/houses/wreck.py dentro d'agua, com corais, algas, nevoa e luz de cima.
Uso: python tools/dev.py fundo [A B C]     sai em build/testes/fundo_<versao>.png"""
import math, os, random, sys, time
import bpy
from mathutils import Vector as V

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import build_houses as H
import check_model as K

NEAR, DEEP = (.030, .36, .50, 1), (.004, .060, .150, 1)


def nodes(mat):
    mat.use_nodes = True
    t = mat.node_tree
    t.nodes.clear()
    return t, lambda kind, **k: [n := t.nodes.new("ShaderNode" + kind), [setattr(n, a, b) for a, b in k.items()]][0]


def sea(t, new):
    """A cor da agua ao longe: clara em cima, escura embaixo."""
    at, split, ramp = new("TexCoord"), new("SeparateXYZ"), new("ValToRGB")
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = DEEP, NEAR
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .25, 1.0
    t.links.new(at.outputs["Window"], split.inputs[0]); t.links.new(split.outputs[1], ramp.inputs[0])
    return ramp.outputs[0]


def material(name, image=None, color=(.66, .56, .38, 1)):
    mat = bpy.data.materials.new(name)
    t, new = nodes(mat)
    link = t.links.new
    if image:
        base = new("TexImage", interpolation="Closest")
        base.image = bpy.data.images.load(os.path.join(ROOT, "game", "assets", "textures", image), check_existing=True)
        ao, mul = new("VertexColor", layer_name="Col"), new("MixRGB", blend_type="MULTIPLY")
        mul.inputs[0].default_value = .85
        link(base.outputs[0], mul.inputs[1]); link(ao.outputs[0], mul.inputs[2])
        tone = mul.outputs[0]
    else:
        spots, mix = new("TexNoise"), new("MixRGB")
        spots.inputs["Scale"].default_value = 1.4
        mix.inputs[1].default_value, mix.inputs[2].default_value = [c * .78 for c in color[:3]] + [1], color
        link(spots.outputs[0], mix.inputs[0])
        tone = mix.outputs[0]
    tint = new("MixRGB", blend_type="MULTIPLY")                 # a agua come o vermelho
    tint.inputs[0].default_value, tint.inputs[2].default_value = 1, (.74, .96, 1, 1)
    link(tone, tint.inputs[1])
    geo, cell, edge, glow = new("NewGeometry"), new("TexVoronoi", feature="SMOOTH_F1"), new("ValToRGB"), new("MixRGB", blend_type="ADD")
    cell.inputs["Scale"].default_value = 1.05
    edge.color_ramp.elements[0].position, edge.color_ramp.elements[1].position = .52, .80
    link(geo.outputs["Position"], cell.inputs["Vector"]); link(cell.outputs[0], edge.inputs[0])
    up, cut = new("SeparateXYZ"), new("Math", operation="MULTIPLY", use_clamp=True)
    link(geo.outputs["Normal"], up.inputs[0]); link(up.outputs[2], cut.inputs[0]); link(edge.outputs[0], cut.inputs[1])
    amount = new("Math", operation="MULTIPLY"); amount.inputs[1].default_value = .55
    link(cut.outputs[0], amount.inputs[0]); link(amount.outputs[0], glow.inputs[0]); link(tint.outputs[0], glow.inputs[1]); glow.inputs[2].default_value = (.62, .90, .74, 1)
    body, fog, far, mixer, out = new("BsdfDiffuse"), new("Emission"), new("CameraData"), new("MixShader"), new("OutputMaterial")
    link(glow.outputs[0], body.inputs[0]); link(sea(t, new), fog.inputs[0])
    a, b, c = new("Math", operation="MULTIPLY"), new("Math", operation="EXPONENT"), new("Math", operation="SUBTRACT")
    a.inputs[1].default_value = -.047; c.inputs[0].default_value = 1
    link(far.outputs["View Distance"], a.inputs[0]); link(a.outputs[0], b.inputs[0]); link(b.outputs[0], c.inputs[1])
    link(c.outputs[0], mixer.inputs[0]); link(body.outputs[0], mixer.inputs[1]); link(fog.outputs[0], mixer.inputs[2]); link(mixer.outputs[0], out.inputs[0])
    return mat


def shaft(x, y, w, lean):
    """Um raio de luz que desce da superficie."""
    me = bpy.data.meshes.new("raio")
    me.from_pydata([V((x - w, y, 0)), V((x + w, y, 0)), V((x + w * .6 + lean, y, 12)), V((x - w * .6 + lean, y, 12))], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new()
    for l, c in zip(uv.data, ((0, 0), (1, 0), (1, 1), (0, 1))): l.uv = c
    ob = bpy.data.objects.new("raio", me)
    mat = bpy.data.materials.new("raio")
    t, new = nodes(mat)
    at, s, side, tall, k, e, clear, add, out = new("TexCoord"), new("SeparateXYZ"), new("ValToRGB"), new("Math", operation="MULTIPLY"), new("Math", operation="MULTIPLY"), new("Emission"), new("BsdfTransparent"), new("AddShader"), new("OutputMaterial")
    r = side.color_ramp
    r.elements[0].color = (0, 0, 0, 1); r.elements[1].color = (0, 0, 0, 1); r.elements.new(.5).color = (1, 1, 1, 1)
    link = t.links.new
    link(at.outputs["UV"], s.inputs[0]); link(s.outputs[0], side.inputs[0]); link(side.outputs[0], tall.inputs[0]); link(s.outputs[1], tall.inputs[1])
    k.inputs[1].default_value = .34
    link(tall.outputs[0], k.inputs[0]); link(k.outputs[0], e.inputs[1]); e.inputs[0].default_value = (.45, .95, .90, 1)
    link(e.outputs[0], add.inputs[0]); link(clear.outputs[0], add.inputs[1]); link(add.outputs[0], out.inputs[0])
    mat.surface_render_method = "BLENDED"
    me.materials.append(mat)
    ob.visible_shadow = False
    bpy.context.scene.collection.objects.link(ob)


def ground(x, y): return .16 * math.sin(x * .55 + 1) * math.cos(y * .48) + .05 * math.sin(x * 1.7 + y) + .0022 * max(0, y - 3) ** 2


def garden(m, seed):
    """Pedras, corais e algas em volta do navio, sem tapar a frente."""
    g, r = H.tex(m, "fundo"), random.Random(seed)
    p = lambda x, y, z=-.04: V((x, y, ground(x, y) + z))
    for k, (x, y, s) in enumerate(((-6.2, 1.6, 1.3), (-5.6, .4, .7), (6.3, 1.9, 1.5), (5.7, -1.7, .8), (2.4, 4.4, 1.6), (-2.9, 4.8, 1.2), (-4.6, -3.0, .55), (8.6, 5, 2.2), (-9, 5.5, 2.4))):
        H.rock_(g, p(x, y), s, s * r.uniform(.7, 1.1), k + seed)
    for k, (x, y, s) in enumerate(((-5.0, -1.9, 1.5), (4.9, -2.7, 1.7), (-6.9, -.4, 1.9), (3.4, -3.3, 1.0), (6.9, .3, 1.8), (-1.9, -3.4, 1.1))):
        H.coral_branch(g, p(x, y), s, (H.W_PINK, H.W_ORANGE, H.W_VIOLET)[k % 3], k + seed)
    for k, (x, y, s) in enumerate(((-3.9, -2.4, 1.0), (5.9, -3.0, 1.1), (-6.4, -2.4, 1.2), (4.2, 3.6, 1.6))):
        H.coral_tubes(g, p(x, y), s, (H.W_VIOLET, H.W_CREAM, H.W_ORANGE)[k % 3], k + seed)
    for k, (x, y, s) in enumerate(((2.5, -3.0, .32), (-5.7, -3.2, .42), (5.3, -3.5, .30), (-3.1, -3.6, .24))):
        H.dome_(g, p(x, y), s, s * .8, (H.W_CREAM, H.W_PINK)[k % 2], k)
    for k, (x, y, s) in enumerate(((-7.4, 2.4, 3.6), (-6.6, 3.3, 4.2), (7.5, 2.9, 4.0), (6.6, 3.8, 3.2), (.4, 5.2, 3.4), (-4.4, 5.2, 3.0), (7.7, -1.2, 2.1), (-7.9, -1.7, 2.3))):
        H.kelp_(g, p(x, y), s, k + seed)


def swimmer(at, mat):
    """So um vulto de 1,45 m, para dar o tamanho."""
    g = H.S.Mesh()
    ax = V((.96, 0, .28))
    H.tubo(g, [at, at + ax * .22, at + ax * .62, at + ax * .78], [.10, .13, .15, .07], H.Y, H.W_CREAM, 8)
    H.dome_(g, at + ax * .86 + V((0, 0, -.08)), .13, .20, H.W_ORANGE)
    for e in (-1, 1):
        H.tubo(g, [at + V((0, e * .06, 0)), at + V((-.34, e * .08, -.10 * e)), at + V((-.68, e * .08, .02 * e))], [.075, .06, .035], H.Y, H.W_IN, 6)
        H.tubo(g, [at + ax * .66 + V((0, e * .13, 0)), at + ax * .92 + V((0, e * .30, -.06)), at + ax * 1.2 + V((0, e * .24, .02))], [.05, .045, .035], H.Z, H.W_CREAM, 6)
    ob = H.B.finish(g, "pessoa")
    ob.data.materials.clear(); ob.data.materials.append(mat)


def main(which):
    t = time.time()
    for v in which:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        H.B.MAT = bpy.data.materials.new("base")
        scene = bpy.context.scene
        wood = material("fundo", "fundo.png")
        m = {}
        H.WRECKS[v](m)
        ob = H.B.finish(m["t_fundo"], "naufragio " + v)
        ob.data.materials.clear(); ob.data.materials.append(wood)
        K.report("naufragio " + v, K.triangles([ob]), False)
        lo, hi = ([f(q.co[a] for q in ob.data.vertices) for a in range(3)] for f in (min, max))
        print("NAUFRAGIO %s  %.1f x %.1f x %.1f m, %d triangulos" % (v, hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2], sum(len(p.vertices) - 2 for p in ob.data.polygons)))
        m = {}
        garden(m, ord(v))
        ob = H.B.finish(m["t_fundo"], "jardim")
        ob.data.materials.clear(); ob.data.materials.append(wood)
        swimmer(V((-.9, -2.6, 3.35)), wood)
        n = 90
        me = bpy.data.meshes.new("areia")
        P = lambda i, j: (-30 + 60 * i / n, -14 + 54 * j / n)
        me.from_pydata([(*P(i, j), ground(*P(i, j))) for j in range(n + 1) for i in range(n + 1)], [], [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)])
        me.shade_smooth(); me.materials.append(material("areia"))
        scene.collection.objects.link(bpy.data.objects.new("areia", me))
        for x, y, w, lean in ((-4.5, 3.5, .8, 2.2), (-1.0, 2.6, .5, 2.4), (1.6, 4.0, 1.1, 2.8), (5.0, 2.8, .6, 3.0), (-7.5, 6, 1.0, 2.4)): shaft(x, y, w, lean)
        sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
        sun.data.energy, sun.data.angle, sun.data.color = 3.9, .12, (.96, 1, .86)
        sun.rotation_euler = (math.radians(30), math.radians(-16), 0)
        scene.collection.objects.link(sun)
        world = bpy.data.worlds.new("mar")
        world.use_nodes = True
        wt = world.node_tree
        bg = wt.nodes.get("Background")
        new = lambda kind, **k: wt.nodes.new("ShaderNode" + kind)
        wt.links.new(sea(wt, new), bg.inputs[0])
        bg.inputs[1].default_value = 1
        scene.world = world
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cam.data.lens = 30
        cam.location = (-1.6, -11.2, 3.7)
        cam.rotation_euler = (V((.1, 0, 1.45)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(cam)
        scene.camera = cam
        r = scene.render
        r.resolution_x, r.resolution_y = 1280, 720
        for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
            try: r.engine = e
            except TypeError: continue
            break
        scene.eevee.taa_render_samples = 16
        scene.view_settings.view_transform = "Standard"
        r.filepath = os.path.join(ROOT, "build", "testes", "fundo_%s.png" % v)
        bpy.ops.render.render(write_still=True)
    print("FUNDO_OK %.0f s" % (time.time() - t))


main([a for a in sys.argv[sys.argv.index("--") + 1:]] or list(H.WRECKS) if "--" in sys.argv else list(H.WRECKS))
