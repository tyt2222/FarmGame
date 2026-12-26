"""Mochila e mapa dobrado da interface, fotografados como icones (ui/backpack.gd). Roda no Blender:
blender -b --factory-startup -P tools/build_backpack.py  ->  game/assets/backpack.glb e game/assets/folded_map.glb
Frente = -Y, cima = +Z. Poucos panos grandes e lisos, com quina viva entre eles, e vivo grosso em relevo. O volume e pintado:
cada pano ocupa um quadro inteiro da textura, claro no meio e escuro na beira."""
import bpy, math, os
import numpy as np
from mathutils import Vector as V

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CELL, SIDE = 128, 4            # px de um quadro; quadros por lado
rnd = np.random.default_rng(7)


# ------------------------------------------------------------------ pintura
def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


Y, X = np.mgrid[0:CELL, 0:CELL] / (CELL - 1.0)      # Y cresce para cima


def blur(n, wide, tall):
    """Mancha larga de pincel: ruido grosso esticado."""
    a = rnd.random((tall, wide))
    yi, xi = Y * (tall - 1), X * (wide - 1)
    y0, x0 = np.minimum(yi.astype(int), tall - 2), np.minimum(xi.astype(int), wide - 2)
    fy, fx = step(0, 1, yi - y0), step(0, 1, xi - x0)
    return ((a[y0, x0] * (1 - fx) + a[y0, x0 + 1] * fx) * (1 - fy) + (a[y0 + 1, x0] * (1 - fx) + a[y0 + 1, x0 + 1] * fx) * fy - .5) * n


def cushion(dark, mid, light, up=.58):
    """Pano estofado: brilho largo no meio, sombra na beira."""
    edge = np.minimum(np.minimum(X, 1 - X), np.minimum(Y, 1 - Y))
    glow = np.exp(-(((X - .5) / .30) ** 2 + ((Y - up) / .28) ** 2)) + blur(.30, 7, 5)
    k = step(0, .20, edge + blur(.05, 9, 9))[..., None]
    c = rgb(dark) * (1 - k) + rgb(mid) * k
    g = np.clip(glow, 0, 1)[..., None] * k
    return c * (1 - g * .9) + rgb(light) * g * .9


def along(dark, mid, light, marks=.25):
    """Vivo e correia: X corre no comprimento, Y da a volta; claro na crista, gasto aqui e ali."""
    ridge = np.exp(-((Y - .5) / .20) ** 2) + blur(marks, 9, 3)
    k = step(0, .30, np.minimum(Y, 1 - Y))[..., None]
    g = np.clip(ridge, 0, 1)[..., None]
    c = rgb(dark) * (1 - k) + rgb(mid) * k
    return c * (1 - g * .8) + rgb(light) * g * .8


def paint(name, cells):
    img = np.ones((CELL * SIDE, CELL * SIDE, 4), np.float32)
    for i, c in enumerate(cells):
        y, x = i // SIDE * CELL, i % SIDE * CELL
        img[y:y + CELL, x:x + CELL, :3] = np.clip(c, 0, 1)
    pic = bpy.data.images.new(name, CELL * SIDE, CELL * SIDE)
    pic.pixels.foreach_set(img.ravel())
    pic.pack()
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 1
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = pic
    m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
    return m


# ------------------------------------------------------------------ malha
class Bag:
    def __init__(self):
        self.v, self.f, self.uv = [], [], []

    def grid(self, rows, cell, flip=False):
        """Pano: linhas de pontos, de baixo para cima e da esquerda para a direita de quem olha. Enche o quadro da textura."""
        base, n, m = len(self.v), len(rows), len(rows[0])
        self.v += [tuple(p) for r in rows for p in r]
        cy, cx = divmod(cell, SIDE)
        at = lambda i, j: ((cx + .02 + .96 * j / (m - 1)) / SIDE, (cy + .02 + .96 * i / (n - 1)) / SIDE)
        for i in range(n - 1):
            for j in range(m - 1):
                q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
                q = q[::-1] if flip else q
                self.f.append([base + a * m + b for a, b in q])
                self.uv.append([at(a, b) for a, b in q])

    def tube(self, path, wide, thick, cell, out, loop=False, repeat=3):
        """Vivo ou correia de quinas quebradas. out(p): para onde aponta a grossura."""
        path = [V(p) for p in path]
        n = len(path)
        rings = []
        for i, p in enumerate(path):
            a = path[(i + 1) % n] if loop or i < n - 1 else p
            b = path[i - 1] if loop or i else p
            way = (a - b).normalized()
            up = V(out(p)).normalized()
            up = (up - way * up.dot(way)).normalized()
            side = way.cross(up)
            if 0 < i < n - 1 or loop:      # na quina a largura se mantem
                turn = (a - p).normalized().dot((p - b).normalized())
                grow = 1 / max(.6, math.sqrt((1 + turn) / 2))
            else:
                grow = 1
            w, h = wide / 2 * grow, thick
            rings.append([p + side * (x * w) + up * (y * h) for x, y in ((-1, -.3), (-1, .5), (-.55, 1), (.55, 1), (1, .5), (1, -.3))])
        if loop:
            rings.append(rings[0])
        cy, cx = divmod(cell, SIDE)
        for i in range(len(rings) - 1):
            base = len(self.v)
            self.v += [tuple(p) for p in rings[i] + rings[i + 1]]
            u0 = (i % repeat) / repeat
            for j in range(6):
                k = (j + 1) % 6
                self.f.append([base + j, base + k, base + 6 + k, base + 6 + j])
                rows = [j / 5, k / 5 if k else 1.0]
                self.uv.append([((cx + .03 + .94 * (u0 + u / repeat)) / SIDE, (cy + .04 + .92 * v) / SIDE) for u, v in ((0, rows[0]), (0, rows[1]), (1, rows[1]), (1, rows[0]))])
        if not loop:
            for r, back in ((rings[0], False), (rings[-1], True)):
                base = len(self.v)
                self.v += [tuple(p) for p in r]
                self.f.append([base + j for j in (range(5, -1, -1) if not back else range(6))])
                self.uv.append([((cx + .1) / SIDE, (cy + .2) / SIDE)] * 6)

    def box(self, levels, cells, front, side):
        """Corpo de quatro panos: levels = (z, meia largura, meia fundura, y do meio); front e side: quanto cada pano estufa."""
        fr, bk, lf, rt = [], [], [], []
        for z, w, d, y in levels:
            fr.append([(w * t, y - d - front * (1 - t * t), z) for t in (-1, -.5, 0, .5, 1)])
            bk.append([(-w * t, y + d + front * .5 * (1 - t * t), z) for t in (-1, -.5, 0, .5, 1)])
            rt.append([(w + side * (1 - t * t), y + d * t, z) for t in (-1, 0, 1)])
            lf.append([(-w - side * (1 - t * t), y - d * t, z) for t in (-1, 0, 1)])
        for rows, cell in zip((fr, bk, lf, rt), cells):
            self.grid(rows, cell)

    def object(self, name, material):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.v, [], self.f)
        layer = me.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", [c for f in self.uv for p in f for c in p])
        me.materials.append(material)
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        # os aneis do vivo se juntam; entre panos a quina fica viva
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=.0004)
        bpy.ops.object.mode_set(mode="OBJECT")
        me.set_sharp_from_angle(angle=math.radians(38))
        ob.select_set(False)
        return ob


BODY, LID, TRIM, BELT, METAL, POCKET, BASE = range(7)


def cells(body, lid, trim, belt, metal):
    return [cushion(*body), cushion(*lid, up=.45), along(*trim), along(*belt), along(*metal, marks=.5), cushion(*body, up=.5),
            along(body[0], body[0], body[1])]


def ring(m, x, y, z, w, h, lean=0.0):
    """Fivela: aro de oito lados, grosso, com o pino."""
    pts = [(x + w * a, y + lean * h * b, z + h * b) for a, b in ((-.6, -1), (.6, -1), (1, -.6), (1, .6), (.6, 1), (-.6, 1), (-1, .6), (-1, -.6))]
    m.tube(pts, .032, .034, METAL, lambda p: (0, -1, lean), loop=True)
    m.tube([(x, y - .012, z + h), (x, y - .030, z - h * .9)], .018, .02, METAL, lambda p: (0, -1, 0))


def side_pocket(m, s, z0=.10, z1=.56, deep=.13, wide=.17, y=-.02):
    """Bolso do lado, com tampa e vivo."""
    x0 = .34
    lv = [(z0, x0 + deep * .75, wide * .82), (z0 + .16, x0 + deep * 1.35, wide), (z1 - .09, x0 + deep * 1.25, wide * .96), (z1, x0 + deep * .55, wide * .82)]
    out = [[(s * (x + .012 * (1 - t * t)), y + s * d * t, z) for t in (-1, 0, 1)] for z, x, d in lv]
    m.grid(out, POCKET)
    for t in (-1, 1):
        rows = [[(s * x0 * .9, y + s * d * t, z), (s * x, y + s * d * t, z)] for z, x, d in lv]
        m.grid(rows if t * s * s < 0 else [r[::-1] for r in rows], POCKET, flip=False)
    lid = [(s * (x0 + deep * 1.42), z1 - .20), (s * (x0 + deep * 1.42), z1 - .08), (s * (x0 + deep * .72), z1 + .015), (s * x0 * .92, z1 + .06)]
    m.grid([[(x + s * .022 * (1 - t * t), y + s * d * t * 1.06, z) for t in (-1, 0, 1)] for (x, z), d in zip(lid, (wide * .98, wide, wide * .9, wide * .8))], LID)
    edge = [(lid[2][0], y - s * wide * .97, lid[2][1])] + [(lid[1][0], y - s * wide * 1.06, lid[1][1]), (lid[0][0], y - s * wide * 1.04, lid[0][1]), (lid[0][0] + s * .024, y, lid[0][1] - .018), (lid[0][0], y + s * wide * 1.04, lid[0][1]),
        (lid[1][0], y + s * wide * 1.06, lid[1][1]), (lid[2][0], y + s * wide * .97, lid[2][1])]
    m.tube(edge, .042, .022, TRIM, lambda p: (s, 0, .5))


def lid(m, path, puff=.03, trim=.075):
    """Tampa: path = (y, z, meia largura) da nuca ate a ponta da frente; o vivo da a volta na beira."""
    rows = []
    for i, (y, z, w) in enumerate(path):
        a, b = path[max(i - 1, 0)], path[min(i + 1, len(path) - 1)]
        out = V((0, -(b[1] - a[1]), b[0] - a[0])).normalized() * -1      # para fora da curva
        rows.append([(w * t, y + out.y * puff * (1 - t * t), z + out.z * puff * (1 - t * t)) for t in (-1, -.5, 0, .5, 1)])
    m.grid(rows[::-1], LID)
    tip = [V(p) for p in rows[-1]]
    edge = [V(r[0]) for r in rows[:-1]] + tip + [V(r[-1]) for r in rows[:-1]][::-1]
    mid = V((0, .02, .62))
    m.tube(edge, trim, .034, TRIM, lambda p: (p.x * .55, p.y - mid.y, p.z - mid.z))


def base_(m, w, d, z=.04, y=0.0, front=.03):
    pts = [(-w, y + d, z), (-w, y - d, z), (-w * .5, y - d - front * .75, z), (0, y - d - front, z), (w * .5, y - d - front * .75, z), (w, y - d, z), (w, y + d, z)]
    m.tube(pts, .085, .022, BASE, lambda p: (p.x, p.y * 1.5, 0), loop=True)


def handle(m, z=1.02, y=.13):
    m.tube([(-.11, y, z - .05), (-.10, y + .015, z + .08), (-.045, y + .02, z + .125), (.045, y + .02, z + .125), (.10, y + .015, z + .08), (.11, y, z - .05)], .055, .030, BELT, lambda p: (p.x, 0, p.z - z + .02))


def backpack():
    """Baixa e gordinha: um bolso grande na frente e uma correia so."""
    m = Bag()
    m.box([(.04, .375, .255, 0), (.18, .425, .300, 0), (.40, .445, .320, 0), (.58, .410, .305, 0), (.76, .325, .245, .01), (.86, .270, .175, .02)], (BODY,) * 4, .05, .035)
    lid(m, [(.23, .62, .305), (.22, .78, .295), (.12, .900, .285), (-.03, .930, .285), (-.19, .870, .305), (-.315, .70, .360), (-.375, .50, .400)], .04, .08)
    base_(m, .385, .265, front=.045)
    # bolso da frente
    m.box([(.09, .215, .06, -.35), (.17, .245, .085, -.355), (.30, .240, .080, -.36), (.40, .205, .045, -.355)], (POCKET,) * 4, .03, .01)
    m.grid([[(x * w, y - .012 * (1 - t * t), z) for t, x in ((-1, -1), (-.5, -.5), (0, 0), (.5, .5), (1, 1))] for z, w, y in ((.27, .255, -.468), (.36, .250, -.462), (.425, .215, -.385), (.44, .20, -.33))], LID)
    m.tube([(-.225, -.40, .415), (-.255, -.462, .36), (-.258, -.472, .268), (0, -.488, .252), (.258, -.472, .268), (.255, -.462, .36), (.225, -.40, .415)], .045, .024, TRIM, lambda p: (p.x * .3, -1, .2))
    m.tube([(0, -.335, .53), (0, -.405, .46), (0, -.465, .41), (0, -.502, .32), (0, -.492, .22), (0, -.470, .15)], .092, .026, BELT, lambda p: (0, -1, .15))
    ring(m, 0, -.518, .315, .060, .060)
    for s in (-1, 1):
        side_pocket(m, s, .10, .50, .15, .18)
    handle(m, .92)
    return m, cells(("6b3d1b", "95602a", "c98a3c"), ("63381a", "9a6229", "d1923f"), ("9a6a1e", "d3a236", "f0cf66"), ("3a2116", "5d3622", "86543a"), ("4a4a5c", "77788f", "c3c6d6"))


# ------------------------------------------------------------------ mapa
def folded_map():
    """Papel grosso em quatro dobras, com a ilha, o caminho tracejado e o X."""
    n = CELL * SIDE
    y, x = np.mgrid[0:n, 0:n] / (n - 1.0)
    paper, sea = rgb("ecd9a8"), rgb("9cc3bd")
    ang = np.arctan2(y - .52, x - .50)
    dist = np.hypot((x - .50) / .33, (y - .52) / .30) / (1 + .13 * np.sin(ang * 3 + .6) + .08 * np.sin(ang * 5 + 2))
    img = np.empty((n, n, 3))
    img[:] = sea
    for limit, c in ((1.13, "e9dba6"), (.98, "8fa65a"), (.55, "728a48")):
        k = step(limit + .015, limit - .015, dist)[..., None]
        img = img * (1 - k) + rgb(c) * k
    edge = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
    k = step(.085, .075, edge)[..., None]
    img = img * (1 - k) + paper * k
    img *= (.80 + .20 * step(0, .05, edge))[..., None]
    fold = np.abs(((x * 4) % 1) - .5) * 2      # 1 na dobra
    img *= (1 - .16 * step(.72, 1, fold))[..., None]
    red = rgb("b8402f")
    for i in range(6):
        t = i / 6
        cx, cy = .20 + .44 * t, .28 + .28 * t + .10 * math.sin(t * 5)
        img[np.hypot(x - cx, y - cy) < .026] = red
    dx, dy = x - .70, y - .64
    arm = (np.minimum(np.abs(dx - dy), np.abs(dx + dy)) < .030) & (np.maximum(np.abs(dx), np.abs(dy)) < .085)
    img[arm] = red
    pic = bpy.data.images.new("mapa", n, n)
    pic.pixels.foreach_set(np.dstack([np.clip(img, 0, 1), np.ones((n, n))]).astype(np.float32).ravel())
    pic.pack()
    m = bpy.data.materials.new("mapa")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 1
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = pic
    m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
    v, f, uv = [], [], []
    w, h, z, thick = .56, .42, .075, .022
    xs = [(-w + w * i / 2, -z if i % 2 else z) for i in range(5)]
    for (x0, y0), (x1, y1), i in zip(xs, xs[1:], range(4)):
        for back in (0, thick):
            k = len(v)
            v += [(x0, y0 + back, -h), (x1, y1 + back, -h), (x1, y1 + back, h), (x0, y0 + back, h)]
            f.append([k, k + 1, k + 2, k + 3] if not back else [k + 3, k + 2, k + 1, k])
            q = [(i / 4, 0), (i / 4 + .25, 0), (i / 4 + .25, 1), (i / 4, 1)] if not back else [(.02, .02)] * 4
            uv.append(q)
        for a, b_ in (((x0, y0, h), (x1, y1, h)), ((x1, y1, -h), (x0, y0, -h))):
            k = len(v)
            v += [a, b_, (b_[0], b_[1] + thick, b_[2]), (a[0], a[1] + thick, a[2])]
            f.append([k, k + 1, k + 2, k + 3])
            uv.append([(.03, .03)] * 4)
    me = bpy.data.meshes.new("mapa")
    me.from_pydata(v, [], f)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for q in uv for p in q for c in p])
    me.materials.append(m)
    ob = bpy.data.objects.new("mapa", me)
    bpy.context.collection.objects.link(ob)
    return ob


def save(name, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "game", "assets", name + ".glb"), export_format="GLB", use_selection=True, export_apply=True)


bpy.ops.wm.read_factory_settings(use_empty=True)
shape, colors = backpack()
save("backpack", [shape.object("mochila", paint("mochila", colors))])
save("folded_map", [folded_map()])
print("EXPORT_OK mochila")
