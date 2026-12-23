"""Arvores da ilha: tronco liso e continuo, com raizes e forquilhas, e a copa em camadas irregulares de folhas. Nem coqueiro, nem copa em bola.
Uso: blender -b --factory-startup -P tools/build_trees.py

Sai em game/assets/trees.glb, com uma textura por especie (build_trees, em make_textures.py). Cada uma tem a versao leve "_longe": menos folhas,
maiores, para quem esta distante e para a sombra. O pinheiro esta pronto e guardado: para usar, basta um lugar em Flora.TREES. Ver test_arvores.gd.
"""
import math, os, random, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S

UP = V((0, 0, 1))
FAR = False       # gerando a versao de longe
LEAF, LIGHT, BARK, WARM, FRUIT = 0, 1, 2, 6, 7      # fileiras da textura; a casca ocupa duas

BROAD = [.30, .92, .86, 0]                          # meia largura ao longo da folha
LANCE = [.35, .80, .62, 0]


def flat(a): return V((math.cos(a), math.sin(a), 0))


def smooth(pts, steps):
    """Curva lisa que passa por todos os pontos (x, y, z, raio)."""
    P = [V(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for s in range(steps):
            t = s / steps
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [P[-2]]


def wood(g, pts, sides=8, steps=3, lump=0.0, seed=0):
    """Tronco, galho ou raiz numa peca so; o anel de vertices nao torce nas curvas. Devolve os pontos do eixo."""
    if FAR:
        steps, sides = max(1, steps - 1), max(4, sides - 2 - sides % 2)
    path = smooth(pts, steps)
    c = [V(p[:3]) for p in path]
    x = None
    vs, fs, us, u = [], [], [], random.random()
    reps = max(2, 2 * round(2 * math.pi * max(p[3] for p in path) / .42 / 2))
    tv = lambda i: 1 - (BARK + 2 * (.04 + .92 * (1 - abs(i * reps / sides % 2 - 1)))) / 8
    for j, p in enumerate(c):
        d = (c[min(j + 1, len(c) - 1)] - c[max(j - 1, 0)]).normalized()
        x = x if x else V((1, 0, 0) if abs(d.x) < .8 else (0, 1, 0))
        x = (x - d * x.dot(d)).normalized()
        y = d.cross(x)
        for i in range(sides):
            a = 2 * math.pi * i / sides
            r = path[j][3] * (1 + lump * math.sin(a * 3 + seed + j * .35))
            vs.append(p + (x * math.cos(a) + y * math.sin(a)) * r)
    for j in range(len(c) - 1):
        w = u + (c[j + 1] - c[j]).length / B.TILE
        for i in range(sides):
            k = (i + 1) % sides
            fs.append((j * sides + i, j * sides + k, (j + 1) * sides + k, (j + 1) * sides + i))
            us.append(((u, tv(i)), (u, tv(i + 1)), (w, tv(i + 1)), (w, tv(i))))
        u = w
    fs.append(tuple((len(c) - 1) * sides + i for i in range(sides)))
    us.append([(u, tv(.5))] * sides)
    g.solid(vs, fs, us)
    return c


def roots(g, r, count, rnd, reach=.42):
    for i in range(count):
        d = flat(2 * math.pi * i / count + rnd.uniform(-.3, .3))
        far = reach * rnd.uniform(.8, 1.25)
        wood(g, [(*(d * r * .35 + UP * .42), r * .42), (*(d * r * .95 + UP * .13), r * .44), (*(d * (r + far * .6) + UP * .0), r * .30), (*(d * (r + far) - UP * .10), r * .12)], sides=6, steps=2)


def leaf(g, root, d, n, size, wide, row, shape, droop=.35, cup=.22):
    """Folha simples: degrade da base a ponta, abas que sobem um pouco da nervura."""
    s = d.cross(n).normalized()
    vs, fs, us = [], [], []
    m = len(shape) - 1
    for i, w in enumerate(shape):
        f = i / m
        p = root + d * size * f - n * droop * size * f * f
        w *= size * wide
        vs += [p - s * w + n * cup * w, p, p + s * w + n * cup * w]
    tv = lambda f: 1 - (row + .06 + .88 * f) / 8
    for i in range(m):
        for q in (0, 1):
            fs.append((i * 3 + q, i * 3 + q + 1, i * 3 + q + 4, i * 3 + q + 3))
            us.append((((i + .02) / m, tv(q / 2)), ((i + .02) / m, tv(q / 2 + .5)), ((i + .98) / m, tv(q / 2 + .5)), ((i + .98) / m, tv(q / 2))))
    g.solid(vs, fs, us)


def pad(g, mid, rad, size, rnd, count, wide=.30, shape=BROAD, droop=.35, light=.25):
    """Camada de folhas sem miolo: raminhos abrem do fim do galho em dois andares, e as folhas nascem dos dois lados deles."""
    mid, rad = V(mid), V(rad)
    root = mid - UP * rad.z * .55
    if FAR:
        size, wide, shape = size * 1.25, wide * 1.35, [shape[0], 1.0, 0]
    turn = rnd.uniform(0, 6.28)
    low = max(6, round(count / 5))
    for ring, (some, reach, lift, sag) in enumerate(((low, 1.0, .35, .50), (low - 2, .66, 1.05, .30), (4, .42, 1.20, .25))):
        for i in range(some):
            a = turn + ring * .5 + 2 * math.pi * i / some + rnd.uniform(-.22, .22)
            k = reach * rnd.uniform(.78, 1.12)
            tip = root + V((math.cos(a) * rad.x * k, math.sin(a) * rad.y * k, rad.z * (lift + rnd.uniform(-.18, .18))))
            bow = root.lerp(tip, .55) + UP * rad.z * sag * .6
            at = lambda t: root.lerp(bow, t).lerp(bow.lerp(tip, t), t)
            if ring < 2 and not FAR:
                wood(g, [(*at(0), .022), (*at(.5), .016), (*at(.96), .008)], sides=4, steps=1)
            pairs = max(1, round((tip - root).length / (size * (.95 if FAR else .52))))
            for p in range(pairs):
                t = (p + (.9 if ring == 0 else .6)) / (pairs + .5)
                along = (at(min(1, t + .05)) - at(t - .05)).normalized()
                side = along.cross(UP).normalized()
                n = side.cross(along).normalized()
                for q in (1, -1):
                    d = (along * rnd.uniform(.45, .85) + side * q + n * rnd.uniform(.0, .40)).normalized()
                    face = (n + side * q * rnd.uniform(-.25, .25)).normalized()
                    face = (face - d * face.dot(d)).normalized()
                    leaf(g, at(t), d, face, size * rnd.uniform(.80, 1.12), wide, LIGHT if rnd.random() < light * (.6 + .7 * ring) else LEAF, shape, droop * rnd.uniform(.6, 1.3))
            along = V((tip.x - at(.9).x, tip.y - at(.9).y, (tip.z - at(.9).z) * .35)) if ring == 2 else tip - at(.9)      # a ponta do topo deita, em vez de ficar espetada
            along = along.normalized()
            n = along.cross(UP).cross(along).normalized()
            leaf(g, tip, along, n, size * rnd.uniform(.9, 1.15), wide, LIGHT if rnd.random() < light else LEAF, shape, droop)


def top_of(mid, rad, a, k):
    """Ponto em cima de uma massa: k 0 no meio, 1 na borda."""
    return V(mid) + V((math.cos(a) * rad[0] * .85 * k, math.sin(a) * rad[1] * .85 * k, rad[2] * .92 * math.sqrt(1 - .95 * k * k) - .05))


def ball(g, c, r):
    g.tube([c + UP * h * r for h in (-1.0, -.72, 0, .66, .95)], [r * .28, r * .78, r, r * .74, r * .26], FRUIT, n=7)


def done(g, name, height, spread):
    return S.sway(B.finish(g, name), lambda co: .12 * max(0, co.z / height) ** 2 + (.45 * min(1, V((co.x, co.y)).length / spread) ** 1.6 if co.z > height * .35 else 0))


def almond(name, rnd):
    """Amendoeira-da-praia: galhos quase deitados que seguram camadas largas e finas, com ceu entre elas."""
    g = S.Mesh()
    wood(g, [(0, 0, -.3, .30), (.03, 0, .25, .23), (.14, .03, 1.2, .185), (.02, .05, 2.3, .150), (.10, 0, 3.3, .105), (.06, 0, 4.0, .05)], sides=8, lump=.05)
    roots(g, .24, 5, rnd)
    pads = [((1.35, .35, 2.15), (1.15, .95, .30), 40), ((-1.15, .75, 2.45), (1.10, .90, .30), 38), ((-.35, -1.25, 2.20), (1.00, .85, .28), 34),
            ((.80, -.50, 3.25), (.90, .80, .28), 30), ((-.65, .20, 3.45), (.90, .80, .28), 30), ((.15, .05, 4.20), (.85, .80, .34), 32)]
    for i, (mid, rad, count) in enumerate(pads):
        z = mid[2] - .45
        if i < 5:
            wood(g, [(.08, .03, z - .35, .10), (mid[0] * .35, mid[1] * .35, z - .02, .075), (mid[0] * .75, mid[1] * .75, mid[2] - .20, .050), (mid[0] * 1.15, mid[1] * 1.15, mid[2] - .06, .026)], sides=6)
        pad(g, mid, rad, .50, rnd, count, wide=.30)
        a = rnd.uniform(0, 6.28)
        leaf(g, top_of(mid, rad, a, .75), flat(a), UP, .46, .30, WARM, BROAD)      # uma folha velha, alaranjada
    done(g, name, 4.5, 2.6)


def flame(name, rnd):
    """Flamboyant: tronco grosso que se abre cedo e uma copa larga em guarda-sol, com cachos de flor por cima."""
    g = S.Mesh()
    wood(g, [(0, 0, -.3, .36), (0, 0, .25, .28), (-.10, .02, .85, .235), (-.04, 0, 1.45, .21), (0, 0, 1.75, .13)], sides=8, lump=.06)
    roots(g, .29, 6, rnd, .5)
    pads = [((1.65, .20, 3.00), (1.20, 1.05, .36), 42), ((.55, 1.45, 3.15), (1.15, 1.00, .36), 38), ((-1.30, .85, 2.95), (1.15, 1.00, .36), 40),
            ((-1.05, -1.05, 3.10), (1.15, 1.00, .36), 38), ((.65, -1.35, 2.90), (1.10, 1.00, .34), 38), ((.05, .05, 3.55), (1.25, 1.15, .42), 40)]
    for i, (mid, rad, count) in enumerate(pads):
        m = V(mid)
        wood(g, [(-.05, 0, 1.05, .15), (m.x * .22 - .03, m.y * .22, 1.75, .125), (m.x * .60, m.y * .60, 2.35 + .1 * (i == 5), .080), (m.x * .95, m.y * .95, m.z - .10, .040)], sides=7)
        pad(g, mid, rad, .44, rnd, count, wide=.25, shape=LANCE, droop=.42)
        for k in range(4 if i < 5 else 5):
            c = top_of(mid, rad, 6.28 * k / (4 if i < 5 else 5) + rnd.uniform(-.4, .4), rnd.uniform(.35, .75))
            t = rnd.uniform(0, 6.28)
            for j in range(5):
                leaf(g, c, (flat(t + 6.28 * j / 5) + UP * .45).normalized(), UP, .36 * rnd.uniform(.85, 1.15), .40, WARM, BROAD, .5)
    done(g, name, 3.9, 3.0)


def mango(name, rnd):
    """Fruteira de quintal: tronco torto e curto, copa cheia e irregular com um lado mais alto, frutas grandes penduradas."""
    g = S.Mesh()
    wood(g, [(0, 0, -.3, .36), (.05, 0, .25, .27), (.26, .04, .80, .225), (.18, 0, 1.35, .20), (.06, 0, 1.75, .13)], sides=8, lump=.07, seed=2)
    roots(g, .28, 5, rnd)
    pads = [((1.10, .25, 2.10), (.95, .90, .55), 40), ((-1.00, .55, 2.35), (.95, .90, .58), 42), ((.10, -1.00, 2.15), (.90, .85, .52), 36),
            ((.35, 1.05, 2.60), (.90, .85, .52), 36), ((-.35, -.05, 3.25), (.95, .90, .62), 44), ((.75, -.30, 2.85), (.75, .72, .48), 28)]
    for i, (mid, rad, count) in enumerate(pads):
        m = V(mid)
        wood(g, [(.20, 0, 1.05, .14), (.10 + m.x * .30, m.y * .30, 1.55, .11), (m.x * .85, m.y * .85, m.z - .15, .05)], sides=6)
        pad(g, mid, rad, .46, rnd, count, wide=.24, shape=LANCE, droop=.55)
        if i in (0, 1, 2, 3):
            for s in (-.35, .5):
                a = math.atan2(m.y, m.x) + s
                q = m + V((math.cos(a) * rad[0] * .86, math.sin(a) * rad[1] * .86, -.36))
                wood(g, [(*(q + UP * .30), .014), (*(q + UP * .10), .014)], sides=4, steps=1)
                ball(g, q, .13)
    done(g, name, 3.8, 2.2)


def pine(name, rnd):
    """Pinheiro torcido pelo vento do mar: tronco que serpenteia e poucas nuvens chatas de agulhas, todas para um lado."""
    g = S.Mesh()
    trunk = [(0, 0, -.3, .33), (.02, 0, .25, .24), (-.28, .04, 1.1, .20), (.08, .02, 2.1, .165), (.55, 0, 2.95, .125), (.48, 0, 3.75, .085), (.75, 0, 4.25, .04)]
    wood(g, trunk, sides=8, lump=.05, seed=1)
    roots(g, .25, 5, rnd, .5)
    pads = [((-1.05, .25, 2.25), (.85, .72, .24), 44, (-.08, .02, 1.65)), ((1.55, -.30, 2.75), (1.10, .85, .26), 54, (.22, 0, 2.3)), ((.35, .95, 3.10), (.85, .72, .24), 42, (.45, 0, 2.75)),
            ((-.35, -.45, 3.55), (.80, .70, .24), 40, (.52, 0, 3.1)), ((1.45, .20, 3.95), (.95, .78, .25), 46, (.50, 0, 3.5)), ((.70, 0, 4.50), (.80, .70, .28), 42, None)]
    for mid, rad, count, fork in pads:
        m = V(mid)
        if fork:
            f = V(fork)
            wood(g, [(*f, .085), (*(f.lerp(m, .45) + UP * -.02), .06), (*(f.lerp(m, .95) - UP * .08), .03)], sides=6)
        pad(g, mid, rad, .36, rnd, count, wide=.17, shape=LANCE, droop=.05, light=.35)
    done(g, name, 4.8, 2.4)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("trees")
    for make, name, seed in ((almond, "amendoeira", 5), (flame, "flamboyant", 8), (mango, "mangueira", 3), (pine, "pinheiro", 4)):
        for FAR in (False, True):
            random.seed(seed)
            make(name + "_longe" * FAR, random.Random(seed))
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "trees.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK arvores")
