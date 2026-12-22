"""Gera game/assets/market.glb: o mercado de peixe ao ar livre (praca de lajotas e tres bancas).
Uso: blender -b --factory-startup -P tools/build_market.py

mercado_chao_0..2 (calcamento, um tom em cada) tem a origem no meio da praca, no chao; usam stone.png.
banca, banca_toldo_0..2 e os extras (banca_peixaria, banca_gelo, banca_seca, mercado_placa) tem a origem no chao, no meio da
frente do balcao: o cliente fica em -Y (vira +Z no Godot) e quem vende fica atras, em +Y. banca em driftwood.png, o resto em props.png.
faca tem a origem no punho e a lamina em +Y. Ver Market em market.gd.
"""
import math, os, random, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S
import build_menu as M

P = lambda x, y, z: V((x, y, z))
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
HALF, DEEP, TOP = .95, 1.15, .72            # meia largura da banca, fundo (postes de tras) e altura do balcao
BACK_Z, FRONT_Z, OVER = 1.86, 1.50, .30      # toldo: altura atras, na frente e quanto passa do balcao


def row_uv(row, u=.5):
    return (u, 1 - (row + .5) / 8)


def flat(g, pts, row, thick=V((0, .006, 0))):
    """Pano fino: duas faces, uma para cada lado, afastadas de leve. UV plano: x ao longo da fileira, z dentro dela."""
    n = len(pts)
    top = max(p.z for p in pts)
    uv = [(p.x * .9, 1 - (row + .08 + .84 * min(1, (top - p.z) / .14)) / 8) for p in pts]
    g.solid([p - thick / 2 for p in pts], [tuple(range(n))], [uv])
    g.solid([p + thick / 2 for p in pts], [tuple(reversed(range(n)))], [list(reversed(uv))])


def stone(g, out, c, rnd):
    h = rnd.choice((rnd.uniform(.035, .06), rnd.uniform(.035, .06), rnd.uniform(.0, .02)))   # umas afundaram
    tilt = V((rnd.uniform(-.04, .04), rnd.uniform(-.04, .04)))
    n = len(out)
    top = [P(p.x, p.y, h + tilt.dot(p - V(c))) for p in out]
    low = [P(p.x, p.y, -.06) for p in out]
    faces = [tuple(range(n)), tuple(n + i for i in reversed(range(n)))]
    faces += [(n + i, n + (i + 1) % n, (i + 1) % n, i) for i in range(n)]
    uv = lambda p: (p.x / B.TILE, p.y / B.TILE)
    uvs = [[uv(top[i]) for i in faces[0]], [uv(low[i - n]) for i in faces[1]]]
    for f in faces[2:]:
        d = (low[f[1] - n] - low[f[0] - n]).length / B.TILE
        uvs.append([(0, 0), (d, 0), (d, .1), (0, .1)])
    g.solid(top + low, faces, uvs)


def clip(poly, n, c):
    """Corta o poligono no semiplano n.p <= c."""
    out = []
    for i, a in enumerate(poly):
        b = poly[(i + 1) % len(poly)]
        da, db = n.dot(a) - c, n.dot(b) - c
        if da <= 0: out.append(a)
        if da * db < 0: out.append(a + (b - a) * (da / (da - db)))
    return out


def paving(rnd):
    """Calcamento rustico: celulas de Voronoi de pontos sorteados, com fresta entre as pedras; a borda vai se desfazendo."""
    R = 3.3
    pts = []
    for _ in range(6000):
        p = V((rnd.uniform(-R, R), rnd.uniform(-R, R)))
        if p.length > R: continue
        gap = .40 + .14 * (p.length / R) ** 2 + rnd.uniform(-.04, .04)   # pedras menores na beira
        if all((p - q).length > gap for q in pts): pts.append(p)
    ghosts = [V((math.cos(a), math.sin(a))) * (R + .45) for a in (k * 2 * math.pi / 60 for k in range(60))]
    groups = [S.Mesh() for _ in range(3)]
    for p in pts:
        cell = [p + V((-.8, -.8)), p + V((.8, -.8)), p + V((.8, .8)), p + V((-.8, .8))]
        for q in pts + ghosts:
            d = q - p
            if q is p or d.length > 1.4: continue
            cell = clip(cell, d.normalized(), d.length / 2 + p.dot(d.normalized()))
            if len(cell) < 3: break
        if len(cell) < 3: continue
        r = p.length
        if r > 2.4 and rnd.random() < (r - 2.4) / (R - 2.4) * .75: continue   # falhas na beira
        mid = sum(cell, V((0, 0))) / len(cell)
        shrunk = [mid + (v - mid) * (1 - .035 / max((v - mid).length, .05)) for v in cell]
        out = []
        for i, b in enumerate(shrunk):
            a, n = shrunk[i - 1], shrunk[(i + 1) % len(shrunk)]
            if (a - b).length > .10 and (n - b).length > .10:
                out += [b + (a - b).normalized() * .035, b + (n - b).normalized() * .035]
            else:
                out.append(b)
        stone(groups[rnd.choices((0, 1, 2), (5, 3, 2))[0]], out, mid, rnd)
    for k, g in enumerate(groups):
        S.mark(B.finish(g, "mercado_chao_%d" % k, [o for o in groups if o is not g]))


def awning_z(y):
    t = (DEEP + .05 - y) / (DEEP + .05 + OVER)
    return BACK_Z + (FRONT_Z - BACK_Z) * t


def stall(rnd):
    g = S.Mesh()
    for x in (-HALF, HALF):                                           # postes e caibros do toldo
        g.beam([P(x, 0, -.2), P(x, 0, awning_z(0) - .03)], (.08, .08), 3, up=Y)
        g.beam([P(x, DEEP, -.2), P(x, DEEP, awning_z(DEEP) - .03)], (.08, .08), 1, up=Y)
        g.beam([P(x, -OVER + .04, awning_z(-OVER + .04) - .05), P(x, DEEP + .04, awning_z(DEEP + .04) - .05)], (.05, .06), 6, up=Z)
    for y, row in ((0, 4), (DEEP, 2)):
        g.beam([P(-HALF - .05, y, awning_z(y) - .07), P(HALF + .05, y, awning_z(y) - .07)], (.06, .06), row, up=Z)
    for k in range(3):                                                # tampo do balcao (raso: o braco de quem vende e curto)
        y = .03 + k * .165
        g.beam([P(-HALF + .03, y + .08, TOP), P(HALF - .03, y + .08, TOP + rnd.uniform(-.004, .004))], (.16, .045), (5, 0, 2)[k], up=Z)
    n = 9                                                             # frente de tabuas em pe
    for k in range(n):
        x = -HALF + .05 + (k + .5) * (2 * HALF - .10) / n
        g.beam([P(x, -.01, .04), P(x, -.01, TOP - .03)], ((2 * HALF - .10) / n - .008, .03), (0, 4, 2, 5, 1, 6, 2, 0, 4)[k], up=Y)
    for x in (-HALF + .06, HALF - .06):                               # pes de tras e prateleira de baixo
        g.beam([P(x, .46, -.2), P(x, .46, TOP - .03)], (.06, .06), 3, up=Y)
    for k in range(2):
        g.beam([P(-HALF + .08, .13 + k * .19, .20), P(HALF - .08, .13 + k * .19, .20)], (.18, .035), (2, 5)[k], up=Z)
    for x in (-HALF + .08, HALF - .08):                               # laterais do balcao
        g.beam([P(x, .02, .40), P(x, .48, .40)], (.24, .03), 1, up=X)
    S.mark(B.finish(g, "banca"))


def awning(k, rows, rnd):
    g = S.Mesh()
    strips = 8
    w = 2 * HALF / strips
    y0, y1 = DEEP + .08, -OVER
    for i in range(strips):
        x = -HALF + (i + .5) * w
        row = rows[i % 2]
        path = []
        for j in range(7):
            t = j / 6
            y = y0 + (y1 - y0) * t
            path.append(P(x, y, awning_z(y) + .005 - .05 * math.sin(math.pi * t) * (.6 + .4 * (i % 2))))
        g.beam(path, (w + .004, .014), row, up=Z)
        # babado: uma aba arredondada por listra
        z = path[-1].z - .007
        a, b = x - w / 2, x + w / 2
        flat(g, [P(a, y1, z), P(b, y1, z), P(b, y1, z - .09), P(x + w * .25, y1, z - .13), P(x - w * .25, y1, z - .13), P(a, y1, z - .09)], row)
    S.mark(B.finish(g, "banca_toldo_%d" % k))


def crate(g, c, size, rows=(2, 3)):
    """Caixote raso de ripas, aberto em cima."""
    w, d, h = size
    g.beam([c + P(-w / 2 + .01, 0, .014), c + P(w / 2 - .01, 0, .014)], (d - .02, .024), rows[0], up=Z)  # fundo por dentro das ripas
    for s in (-1, 1):
        g.beam([c + P(-w / 2 - .01, s * d / 2, h / 2), c + P(w / 2 + .01, s * d / 2, h / 2)], (h, .02), rows[1], up=Y)
        g.beam([c + P(s * w / 2, -d / 2 + .01, h / 2 - .003), c + P(s * w / 2, d / 2 - .01, h / 2 - .003)], (h - .006, .02), rows[1], up=X)  # entre as laterais


def ice(g, c, w, d, rnd):
    for _ in range(int(w * d * 260)):
        p = c + P(rnd.uniform(-w / 2 + .03, w / 2 - .03), rnd.uniform(-d / 2 + .03, d / 2 - .03), rnd.uniform(0, .015))
        s = rnd.uniform(.035, .055)
        g.beam([p, p + P(0, 0, s * .8)], (s, s), rnd.choice((0, 0, 0, 5)), up=P(rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0).normalized() + Z)


def bucket(g, c, r=.13, h=.22, row=5):
    g.tube([c + P(0, 0, z) for z in (0, h)], [r * .85, r], row, n=10)
    g.tube([c + P(0, 0, h - .01), c + P(0, 0, h + .005)], [r * .92, r * .92], 0, n=10)   # agua
    g.tube([c + P(-r, 0, h), c + P(0, 0, h + .14), c + P(r, 0, h)], .008, 2, n=4)


def extras_peixaria(rnd):
    g = S.Mesh()
    g.beam([P(-.40, .38, TOP + .022), P(.10, .38, TOP + .022)], (.24, .03), 3, up=Z)   # tabua de corte
    crate(g, P(.38, .36, TOP + .022), (.34, .26, .10))                                   # peixe por limpar
    ice(g, P(.38, .36, TOP + .05), .30, .22, rnd)
    c = P(-.66, .36, TOP + .022)                                                          # bacia do peixe limpo
    g.tube([c, c + P(0, 0, .09)], [.13, .16], 5, n=12)
    g.tube([c + P(0, 0, .065), c + P(0, 0, .07)], [.145, .145], 0, n=12)
    bucket(g, P(.70, .88, 0))
    S.mark(B.finish(g, "banca_peixaria"))


def extras_gelo(rnd):
    g = S.Mesh()
    for x in (-.58, 0, .58):
        crate(g, P(x, .26, TOP + .022), (.52, .38, .11), (2, (3, 4, 3)[int(x * 2 + 1.2) % 3]))
        ice(g, P(x, .26, TOP + .06), .48, .34, rnd)
    # balanca pendurada na travessa da frente
    hook = P(.62, 0, awning_z(0) - .10)
    g.tube([hook, hook - P(0, 0, .20)], .008, 7, n=4)
    dial = hook - P(0, 0, .28)
    g.tube([dial - P(0, .02, 0), dial + P(0, .02, 0)], .075, 0, n=12)
    g.tube([dial - P(0, .025, 0), dial - P(0, .021, 0)], .066, 1, n=12)
    pan = dial - P(0, 0, .30)
    for a in range(3):
        q = pan + P(.11 * math.cos(a * 2.1), .11 * math.sin(a * 2.1), .02)
        g.tube([dial - P(0, 0, .07), q], .005, 1, n=4)
    g.tube([pan, pan + P(0, 0, .03)], [.09, .13], 1, n=12)
    S.mark(B.finish(g, "banca_gelo"))


def extras_seca(rnd):
    g = S.Mesh()
    line = awning_z(0) - .16
    g.tube([P(-HALF, -.02, line), P(0, -.02, line - .03), P(HALF, -.02, line)], .009, 7, n=4)      # varal
    for k, x in enumerate((-.35, .35)):                                                             # cestos no balcao
        c = P(x, .26, TOP + .022)
        g.tube([c, c + P(0, 0, .12)], [.13, .16], 7, n=10)
    for k, (x, y) in enumerate(((HALF + .32, .15), (HALF + .30, .62))):                            # barris ao lado
        c = P(x, y, 0)
        g.tube([c + P(0, 0, z) for z in (0, .16, .32, .48)], [.17, .195, .195, .17], (2, 5)[k], n=12)
        for z in (.07, .41):
            g.tube([c + P(0, 0, z), c + P(0, 0, z + .03)], [.19 if z < .2 else .19] * 2, 1, n=12)
    S.mark(B.finish(g, "banca_seca"))


def knife():
    g = S.Mesh()
    g.beam([P(0, -.06, 0), P(0, .08, 0)], (.035, .03), 3, up=Z)                       # cabo
    g.beam([P(0, .08, 0), P(0, .095, 0)], (.04, .036), 1, up=Z)
    g.loft([[P(-.004, y, -.018), P(.004, y, -.018), P(.004, y, w), P(-.004, y, w)] for y, w in ((.095, .032), (.25, .030), (.31, .004))], 0)
    S.mark(B.finish(g, "faca"))


def board_sign():
    for k, v in {"X": "10001 10001 01010 00100 01010 10001 10001"}.items():
        M.GLYPHS.setdefault(k, v)
    M.sign("mercado_placa", "PEIXARIA", 9)
    for n in ("mercado_placa", "mercado_placa_texto"):
        ob = bpy.data.objects[n]
        ob.location, ob.scale = (0, -.075, .44), (.78,) * 3   # na frente do balcao


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("market")
    rnd = random.Random(53)
    random.seed(53)
    paving(rnd)
    stall(rnd)
    for k, rows in enumerate(((4, 0), (5, 0), (6, 3))):
        awning(k, rows, rnd)
    extras_peixaria(rnd)
    extras_gelo(rnd)
    extras_seca(rnd)
    knife()
    board_sign()
    for ob in bpy.data.objects:
        print("TRIS", ob.name, sum(len(p.vertices) - 2 for p in ob.data.polygons))
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "market.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK mercado")
