"""Corpo de uma malha so: aneis limpos do pescoco aos dedos e aos pes, apoiados na forma da referencia.

Tronco com 20 colunas; cada braco sai de um furo de 12 vertices e cada perna de meio anel do quadril mais a virilha (14).
Cotovelo e joelho tem tres aneis. Tudo no espaco base (ver rig.warp).
"""
import math
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from rig import SHOULDER, ARM_DIR, WRIST_T, LEG_X, SPLAY, lerp_profile, torso_pt, warp
import reference as ref

N, NA, NL = 20, 12, 14
UPV = V((-ARM_DIR.z, 0, ARM_DIR.x))  # costas da mao
# (altura na frente, quanto sobe dos lados: o quadril acompanha a dobra da coxa)
ROWS = [(.498, .050), (.530, .045), (.562, .034), (.598, .016), (.64, 0), (.685, 0), (.725, 0), (.765, 0), (.80, 0), (.835, 0),
        (.908, 0), (.980, 0), (1.006, 0), (1.03, 0), (1.06, 0), (1.10, 0)]
HOLE = 9  # primeira das tres linhas do furo do braco
ARM_ROWS = [(.118, .026), (.150, .006), (.18, 0), (.21, 0), (.25, 0), (.30, 0), (.330, 0)]  # (t em cima, quanto avanca embaixo)
LEG_ROWS = [.43, .395, .365, .335, .30, .265, .235, .20]
# mao: (t, meia largura, meia espessura)
HAND = [(.350, .052, .046), (.370, .068, .053), (.396, .079, .057), (.424, .083, .057), (.447, .082, .054), (.471, .079, .049), (.498, .070, .041), (.517, .054, .029)]
THUMB = [(.026, .029), (.052, .027), (.073, .016)]  # (distancia da raiz, raio)
THUMB_DIR = (V((0, -.78, 0)) + ARM_DIR * .60 - UPV * .22).normalized()
THUMB_AT = SHOULDER + ARM_DIR * .397 + V((0, -.060, 0)) - UPV * .006


def tree(part): return BVHTree.FromPolygons(part[0], part[1])


def build(torso, neck, arm, leg, foot):
    """Cada peca de referencia (vertices, faces) ja encaixada no lado de x > 0. Devolve vertices, faces, tags e tipo de cada face."""
    trunk = [tree(torso), tree(neck), tree(leg)]
    limb, shank = tree(arm), tree(([warp(p, "leg") for p in leg[0]], leg[1]))
    shoe = tree(([warp(p, "foot") for p in foot[0]], foot[1]))
    vs, tags, soft, faces, kind = [], [], [], [], []

    def vert(p, tag, s=0.0):
        vs.append(V(p)); tags.append(tag); soft.append(s)
        return len(vs) - 1

    def face(f, k):
        faces.append(tuple(f)); kind.append(k)

    def outward(trees, c, d, reach, default):
        """Superficie mais de fora ao longo de d."""
        best = None
        for t in trees:
            h = t.ray_cast(c + d * reach, -d, reach)
            if h[0] is not None: best = max(best or 0, (h[0] - c).length)
        return c + d * (default if best is None else best)

    def bridge(a, b, k):
        n = len(a)
        for i in range(n): face((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]), k(i) if callable(k) else k)

    def cap(r, k, start=0):
        n = len(r)
        for i in range(n // 2 - 1): face((r[(start + i) % n], r[(start + i + 1) % n], r[(start - 2 - i) % n], r[(start - 1 - i) % n]), k)

    # ---- tronco
    grid = []
    for j, (z0, lift) in enumerate(ROWS):
        row = []
        for i in range(N):
            a = 2 * math.pi * i / N
            z = z0 + lift * math.sin(a) ** 2
            d = V((math.sin(a), -math.cos(a), 0))
            q = torso_pt(a, z)
            c = V((0, lerp_profile([(.5, 0), (.9, -.008), (1.0, .004), (1.1, .004)], z)[0], z))
            p = outward(trunk, c, d, .24, ((q - c).to_2d()).length)
            if i in (0, N // 2): p.x = 0
            row.append(p)
        for i in range(1, N // 2): row[N - i] = V((-row[i].x, row[i].y, row[i].z))
        s = .5 if j < 5 else .22 if HOLE <= j <= HOLE + 3 else .15 if j < HOLE else 0
        grid.append([vert(p, "torso", s) for p in row])
    for j in range(len(ROWS) - 1):
        for i in range(N):
            if j in (HOLE, HOLE + 1) and (3 <= i < 7 or N - 7 <= i < N - 3): continue
            face((grid[j][i], grid[j][(i + 1) % N], grid[j + 1][(i + 1) % N], grid[j + 1][i]), "torso")
    cap(grid[-1], "torso")

    # ---- bracos: angulo 0 = frente, 90 = costas da mao
    ang = [2 * math.pi * k / NA for k in range(NA)]
    around = lambda a: V((0, -math.cos(a), 0)) + UPV * math.sin(a)
    for s in (1, -1):
        m = lambda p: V((p.x * s, p.y, p.z))
        col = lambda i: i if s == 1 else (N - i) % N
        g = lambda j, i: grid[HOLE + j][col(i)]
        # furo de 4 colunas x 2 linhas, da frente para cima
        hole = [g(1, 3)] + [g(2, i) for i in range(3, 8)] + [g(1, 7)] + [g(0, i) for i in range(7, 2, -1)]
        rings = []
        for t, low in ARM_ROWS:
            r = []
            for a in ang:
                c = SHOULDER + ARM_DIR * (t + low * max(0, .3 - math.sin(a)) / 1.3)
                r.append(outward([limb], c, around(a), .12, .052))
            rings.append(r)
        prev = hole
        for f in (.34, .70):
            mid = [vert(vs[h].lerp(m(rings[0][k]), f) + V((0, 0, .020 * max(0, math.sin(ang[k])) * math.sin(math.pi * f))), "ombro" if f < .5 else "arm", .5) for k, h in enumerate(hole)]
            bridge(prev, mid, "arm")
            prev = mid
        for j, r in enumerate(rings):
            cur = [vert(m(p), "arm", .25 if j == 0 else 0) for p in r]
            bridge(prev, cur, "arm")
            prev = cur
        # ---- mao de luva com polegar
        hand = []
        for t, w, h in HAND:
            r = []
            for a in ang:
                x, y = math.cos(a), math.sin(a)
                x, y = math.copysign(abs(x) ** .72, x), math.copysign(abs(y) ** .72, y)
                r.append(vert(m(SHOULDER + ARM_DIR * t + V((0, -x * w, 0)) + UPV * y * h), "mao"))
            hand.append(r)
        side = lambda i: "lado" if i in (0, 5, 6, 11) else "mao"
        bridge(prev, hand[0], "pulso")
        for j in range(len(hand) - 1):
            for i in range(NA):
                if j in (1, 2) and i in (11, 0): continue  # raiz do polegar
                face((hand[j][i], hand[j][(i + 1) % NA], hand[j + 1][(i + 1) % NA], hand[j + 1][i]), side(i))
        cap(hand[-1], "mao", 0)
        root = [hand[1][11], hand[1][0], hand[1][1], hand[2][1], hand[3][1], hand[3][0], hand[3][11], hand[2][11]]
        e1 = (ARM_DIR - THUMB_DIR * ARM_DIR.dot(THUMB_DIR)).normalized()
        e2 = THUMB_DIR.cross(e1)
        if e2.dot(UPV) < 0: e2 = -e2
        prev, turn = root, [math.radians(225 - 45 * k) for k in range(8)]
        for d, r in THUMB:
            cur = [vert(m(THUMB_AT + THUMB_DIR * (d + .012) + (e1 * math.cos(a) * r + e2 * math.sin(a) * r)), "polegar") for a in turn]
            bridge(prev, cur, "polegar")
            prev = cur
        cap(prev, "polegar", 1)

    # ---- pernas
    crotch = [vert((0, y, .468), "torso", .3) for y in (.045, 0, -.045)]
    deg = [-45 + 27 * i for i in range(11)] + [225 + 22.5 * k for k in (1, 2, 3)]
    AX_X = LEG_X + SPLAY
    PIVOT = V((AX_X, -.118, .215))
    for s in (1, -1):
        m = lambda p: V((p.x * s, p.y, p.z))
        hip = [grid[0][(s * i) % N] for i in range(11)] + crotch
        rings = []
        for z in LEG_ROWS:
            r = []
            for a in deg:
                a = math.radians(a)
                p = outward([trunk[2]], V((LEG_X, -.002, z)), V((math.sin(a), -math.cos(a), 0)), .15, .08)
                p.x = max(.004, p.x)
                r.append(p)
            rings.append(r)
        prev = [vert(vs[h].lerp(m(rings[0][k]), .55), "leg", .5) for k, h in enumerate(hip)]
        bridge(hip, prev, "leg")
        for j, r in enumerate(rings):
            cur = [vert(m(p), "leg", .5 if j == 0 else 0) for p in r]
            bridge(prev, cur, "leg")
            prev = cur
        # tornozelo e pe, na proporcao final: os aneis giram em volta do peito do pe e seguem para a ponta
        def section(o, r, c, tag, trees):
            out = []
            for a in deg:
                a = math.radians(a)
                p = outward(trees, o + r * c, V((math.sin(a), 0, 0)) - r * math.cos(a), .16, .072)
                p.z = 0 if p.z < .024 else p.z  # sola reta
                out.append(vert(m(ref.unwarp(p, "foot" if tag == "foot" else "leg")), tag, 0))
            return out
        steps = []
        for a, c in ((16, .125), (31, .150), (44, .165), (60, .165), (76, .158), (90, .150)):  # 44 = quina do calcanhar
            a = math.radians(a)
            steps.append(section(PIVOT, V((0, math.cos(a), -math.sin(a))), c, "foot", [shoe]))
        for y, c in ((-.152, .162), (-.186, .168), (-.214, .178)):
            steps.append(section(V((AX_X, y, PIVOT.z)), V((0, 0, -1)), c, "foot", [shoe]))
        steps.insert(0, [vert(vs[a].lerp(vs[b], .5), "leg") for a, b in zip(prev, steps[0])])  # tornozelo
        for j, cur in enumerate(steps):
            bridge(prev, cur, "leg" if j == 0 else "foot")
            prev = cur
        cap(prev, "foot", 6)

    # tira o miolo dos furos
    used = sorted({i for f in faces for i in f})
    new = {q: i for i, q in enumerate(used)}
    vs, tags, soft = ([x[i] for i in used] for x in (vs, tags, soft))
    faces = [tuple(new[i] for i in f) for f in faces]

    # ---- relaxa so ombro e quadril, onde as pecas de referencia se cruzavam
    near = [set() for _ in vs]
    for f in faces:
        for a, b in zip(f, f[1:] + f[:1]): near[a].add(b); near[b].add(a)
    for _ in range(3):
        old = [p.copy() for p in vs]
        for i, k in enumerate(soft):
            if k:
                vs[i] = old[i].lerp(sum((old[q] for q in near[i]), V()) / len(near[i]), k)
                if abs(old[i].x) < 1e-6: vs[i].x = 0
    return vs, faces, tags, kind


def relax(weights, tags, edges, times=3):
    """Espalha os pesos onde uma regra encontra a outra (ombro e quadril), para a dobra sair lisa."""
    near = [[] for _ in weights]
    for a, b in edges: near[a].append(b); near[b].append(a)
    zone = {i for i, t in enumerate(tags) if any(tags[q] != t for q in near[i]) and t in ("torso", "ombro", "arm", "leg")}
    zone |= {q for i in zone for q in near[i] if tags[q] in ("torso", "ombro", "arm", "leg")}
    for _ in range(times):
        old = list(weights)
        for i in zone:
            out = {b: x * .5 for b, x in old[i].items()}
            for q in near[i]:
                for b, x in old[q].items(): out[b] = out.get(b, 0) + x * .5 / len(near[i])
            weights[i] = out
    return [{b: x for b, x in sorted(w.items(), key=lambda q: -q[1])[:4] if x > .01} for w in weights]
