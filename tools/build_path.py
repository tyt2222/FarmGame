"""Gera game/assets/path.glb: o que fica pelos caminhos. A ponte arqueada ate a ilhota do farol e as caixas de correio.
Uso: blender -b --factory-startup -P tools/build_path.py

ponte: X ao longo dela, origem no meio, altura 0 = o chao nas duas pontas. Medidas repetidas em bridge.gd.
correio_poste e correio_caixa_N (N = fileira de cor de props.png): origem no chao, a portinhola olha para -Y.
"""
import math, os, random, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S

P = lambda x, y, z: V((x, y, z))
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
LONG, HIGH, HALF = 13.5, 1.5, .92        # comprimento, altura do meio e meia largura do piso
RAIL = .85
PILES, SMALL = (2.6, 4.6), (.9, 6.35)    # esteios que descem ate o fundo (fora do vao do barco) e os que so seguram o corrimao


def rise(x):
    return HIGH * .5 * (1 + math.cos(2 * math.pi * x / LONG))


def lean(x):
    return -HIGH * math.pi / LONG * math.sin(2 * math.pi * x / LONG)


def curve(y, lift, x0=-LONG / 2, x1=LONG / 2, n=28):
    return [P(x0 + (x1 - x0) * k / n, y, rise(x0 + (x1 - x0) * k / n) + lift) for k in range(n + 1)]


def bridge():
    rnd = random.Random(21)
    random.seed(21)
    g, piles = S.Mesh(), S.Mesh()
    x = -LONG / 2
    while x < LONG / 2 - .05:                        # tabuas atravessadas, acompanhando o arco
        w = rnd.uniform(.21, .28)
        c = x + w * .5 * math.cos(math.atan(lean(x)))
        a = math.atan(lean(c))
        n = P(-math.sin(a), 0, math.cos(a))
        q = P(c, 0, rise(c)) + n * rnd.uniform(-.004, .004)
        g.beam([q - Y * (HALF + rnd.uniform(-.02, .03)), q + Y * (HALF + rnd.uniform(-.02, .03))], (w - .014, .06), rnd.choice((0, 1, 2, 4, 5, 0, 2)), up=n)
        x += w * math.cos(a)
    for y in (-.62, .62):                            # vigas em arco
        g.beam(curve(y, -.15), (.13, .22), 3)
    for sx in (-1, 1):
        for px in PILES:
            z = rise(px) - .33
            g.beam([P(sx * px, -RAIL - .16, z), P(sx * px, RAIL + .16, z)], (.13, .15), 6)
            if px < 4:                               # escoras em X entre os esteios
                g.beam([P(sx * px - .075, -RAIL, -.1), P(sx * px - .075, RAIL, z - .16)], (.1, .05), 1, up=X)
                g.beam([P(sx * px + .075, RAIL, -.1), P(sx * px + .075, -RAIL, z - .16)], (.1, .05), 4, up=X)
        for sy in (-1, 1):
            for px in PILES:
                r = rnd.uniform(.095, .108)
                top = P(sx * px, sy * RAIL, rise(px) + 1.02)
                piles.tube([P(sx * px, sy * RAIL, -2.6), P(sx * px, sy * RAIL, .1), top - Z * .03, top], [r * 1.12, r * 1.04, r * .94, r * .7], (3, 6, 1)[int(px) % 3], n=7)
            for px in SMALL:
                r = .115 if px > 5 else .075         # os das pontas sao mais grossos, com capa
                h = 1.12 if px > 5 else .98
                g.beam([P(sx * px, sy * RAIL, rise(px) - (.6 if px > 5 else .3)), P(sx * px, sy * RAIL, rise(px) + h)], (r * 1.7, r * 1.7), 3, up=X)
                if px > 5:
                    g.beam([P(sx * px, sy * RAIL, rise(px) + h - .005), P(sx * px, sy * RAIL, rise(px) + h + .05)], (.26, .26), 1, up=X)
        g.beam([P(sx * (LONG / 2 + .035), -HALF - .05, -.1), P(sx * (LONG / 2 + .035), HALF + .05, -.1)], (.24, .1), 3, up=X)   # soleira: fecha a ponta do piso
    end = SMALL[1]
    for sy in (-1, 1):                               # corrimao e duas tabuas por dentro dos esteios
        g.beam(curve(sy * RAIL, .93, -end, end), (.15, .06), 1)
        for lift, row in ((.32, 2), (.64, 4)):
            g.beam(curve(sy * (RAIL - .02), lift, -end, end), (.14, .045), row, up=Y)
    S.mark(B.finish(g, "ponte", (piles,)))
    S.mark(B.finish(piles, "ponte_estacas", (g,)))


def mailbox():
    """Poste de madeira com mao-francesa e a caixa de teto redondo, em cinco cores."""
    g = S.Mesh()
    g.beam([P(0, .06, -.4), P(0, .06, .94)], (.11, .11), 3, up=X)
    g.beam([P(0, -.21, .965), P(0, .25, .965)], (.3, .05), 1, up=Z)
    g.beam([P(0, .03, .68), P(0, -.17, .93)], (.055, .06), 3, up=X)
    S.mark(B.finish(g, "correio_poste"))
    def arch(y, r, wall, z=.992, lift=0.0):
        pts = [P(-r, y, z - lift)] + [P(-r * math.cos(math.pi * k / 8), y, z + wall + r * math.sin(math.pi * k / 8)) for k in range(9)] + [P(r, y, z - lift)]
        return pts[::-1]
    for row in (2, 3, 4, 5, 6):
        c = S.Mesh()
        c.loft([arch(-.25, .155, .16), arch(.02, .155, .16), arch(.29, .155, .16)], row)
        c.loft([arch(-.285, .17, .155, lift=-.006), arch(-.247, .17, .155, lift=-.006)], 0)      # portinhola
        c.tube([P(0, -.28, 1.25), P(0, -.325, 1.25)], .022, 2, n=6)
        red = 3 if row == 4 else 4                                                               # bandeirinha
        c.beam([P(.172, .1, 1.08), P(.172, .1, 1.4)], (.035, .02), red, up=X)
        c.beam([P(.172, .118, 1.35), P(.172, .0, 1.35)], (.11, .024), red, up=X)
        S.mark(B.finish(c, "correio_caixa_%d" % row))


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("path")
    bridge()
    mailbox()
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "path.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK caminho")
