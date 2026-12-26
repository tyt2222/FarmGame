"""Base compartilhada: perfis do corpo, loft low-poly, esqueleto, pesos e exportacao."""
import math
import bpy, bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
import raised
from mathutils.kdtree import KDTree

V = Vector
TILE = 0.22  # metros por repeticao de textura

# ---------------------------------------------------------------- perfis
# z: (rx, ry, cy)
TORSO = [(.46, .168, .096, -.004), (.50, .168, .098, -.006), (.56, .160, .101, -.007), (.64, .151, .101, -.011), (.72, .146, .100, -.018),
         (.82, .141, .100, -.021), (.92, .135, .099, -.011), (.975, .128, .091, -.002), (1.01, .112, .073, .006),
         (1.035, .056, .058, .004), (1.10, .052, .054, .004)]
# medidos na malha de referencia (tools/reference.py): as roupas e os cabelos seguem estes perfis
HEAD = [(1.046, .040, .060, -.098), (1.06, .084, .083, -.084), (1.08, .122, .101, -.078), (1.10, .145, .130, -.062), (1.12, .156, .153, -.050),
        (1.14, .161, .172, -.044), (1.163, .165, .177, -.028), (1.19, .171, .181, -.010), (1.22, .178, .188, -.002), (1.25, .182, .192, -.001),
        (1.29, .181, .197, .000), (1.33, .178, .194, -.004), (1.37, .174, .178, -.003), (1.40, .155, .165, -.003), (1.43, .128, .139, -.003),
        (1.45, .108, .106, .003), (1.478, .050, .052, .004)]
LEG = [(.56, .087, .089, .001), (.43, .089, .088, .001), (.40, .087, .085, -.001), (.35, .080, .079, -.003), (.30, .077, .078, -.010), (.26, .077, .077, -.001),
       (.22, .079, .078, .008), (.18, .074, .074, .010), (.15, .063, .065, .007), (.12, .049, .056, .001), (.07, .043, .046, .006)]  # raio x, raio y, centro y: medidos na perna de new_body.py
ARM = [(-.04, .057), (.06, .057), (.12, .054), (.215, .057), (.27, .055), (.32, .051), (.345, .046)]
LEG_X = .095
SPLAY = .035  # quanto os pes se afastam em relacao ao quadril
HAND_S = .90  # tamanho da mao
HEAD_SX, HEAD_SY, HEAD_SZ, HEAD_Z0 = .71, .75, .78, 1.05
HEAD_DROP = -.010  # pescoco curto
ZMAP = [(0, 0), (.09, .09), (.30, .335), (.462, .560), (.70, .708), (.865, .865), (9, 9)]
SHOULDER = V((.122, .004, .953))
ARM_DIR = V((math.cos(math.radians(56)), 0, -math.sin(math.radians(56))))
HOLE = (.865, .925, .985)  # alturas do tronco que formam a abertura do braco
CROTCH_Z, SPLIT_Z, ARM_T0 = .462, .50, .085
ARM_CUT = .07  # quanto o braco encurta
ELBOW_T, WRIST_T, KNEE_Z, ANKLE_Z = .18, .34, .30, .09


def lerp_profile(prof, z):
    if z <= prof[0][0]: return prof[0][1:]
    if z >= prof[-1][0]: return prof[-1][1:]
    for a, b in zip(prof, prof[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return tuple(x + (y - x) * t for x, y in zip(a[1:], b[1:]))


def warp(p, tag):
    """Proporcao final. As pecas sao modeladas em um espaco base e todas passam por aqui:
    cabeca mais estreita, pernas mais longas e abertas, pes grandes, maos menores."""
    base = tag.split(".")[0]
    if base in ("head", "orelha", "hair", "tail"): return V((p.x * HEAD_SX, p.y * HEAD_SY, (p.z if p.z < HEAD_Z0 else HEAD_Z0 + (p.z - HEAD_Z0) * HEAD_SZ) - HEAD_DROP))
    if base in ("arm", "ombro", "hand", "upperarm", "forearm", "axila"):  # braco mais curto; a mao so acompanha o pulso
        t = (V((abs(p.x), p.y, p.z)) - SHOULDER).dot(ARM_DIR)
        cut = (WRIST_T if base == "hand" else max(t, ARM_T0)) - ARM_T0
        q = V(p) - V((math.copysign(ARM_DIR.x, p.x), 0, ARM_DIR.z)) * cut * ARM_CUT
        if base == "hand":
            wt = WRIST_T - (WRIST_T - ARM_T0) * ARM_CUT
            w = V((math.copysign(SHOULDER.x + ARM_DIR.x * wt, p.x), SHOULDER.y, SHOULDER.z + ARM_DIR.z * wt))
            q = w + (q - w) * HAND_S
        return q
    q = V((p.x, p.y, p.z))
    if base in ("leg", "foot", "shin"):
        k = 1 - smooth(.07, .15, p.z)
        c = math.copysign(LEG_X, p.x)
        q.x, q.y = c + (p.x - c) * (1 + .72 * k), p.y * (1 + .72 * k)
    if base in ("leg", "foot", "shin", "thigh") and p.x:
        q.x += math.copysign(SPLAY * (1 - smooth(.08, .48, p.z)), p.x)
    for (a, b), (c, d) in zip(ZMAP, ZMAP[1:]):
        if a <= p.z <= c: q.z = b + (d - b) * (p.z - a) / (c - a)
    return q


def smooth(a, b, x):
    t = min(1, max(0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def sup(a, n):
    s, c = math.sin(a), math.cos(a)
    return math.copysign(abs(s) ** (2 / n), s), math.copysign(abs(c) ** (2 / n), c)


def torso_pt(th, z, off=0):
    """theta 0 = frente (-Y), positivo = +X."""
    rx, ry, cy = lerp_profile(TORSO, z)
    s, c = sup(th, 3.1)  # tronco quase quadrado
    return V(((rx + off) * s, cy - (ry + off) * c, z))


def head_pt(th, z, off=0):
    rx, ry, cy = lerp_profile(HEAD, z)
    s, c = sup(th, 2.5)
    return V(((rx + off) * s, cy - (ry + off) * c, z))


def leg_pt(side):
    def f(th, z, off=0):
        rx, ry, cy = lerp_profile(sorted(LEG), z)
        s, c = sup(th, 2.2)
        x = max(.002, LEG_X + side * (rx + off) * s)  # nunca cruza para a outra perna
        return V((side * x, cy - (ry + off) * c, z))
    return f


def arm_pt(side):
    ax = V((side * ARM_DIR.x, 0, ARM_DIR.z))
    up = V((-ax.z * side, 0, ARM_DIR.x))
    def f(th, t, off=0):
        r = lerp_profile(ARM, t)[0] + off
        o = V((side * SHOULDER.x, SHOULDER.y, SHOULDER.z)) + ax * t
        return o + V((0, -1, 0)) * r * math.cos(th) + up * r * math.sin(th)
    return f


# ---------------------------------------------------------------- geometria
class Geo:
    """Acumula solidos fechados. Cada solido leva material e uma regra de pesos (tag)."""
    def __init__(self):
        self.solids = []

    def add(self, verts, faces, uvs, mat, tag, group=None, flat=False):
        """tag: uma regra para o solido inteiro ou uma lista com a regra de cada vertice."""
        tags = tag if isinstance(tag, list) else [tag] * len(verts)
        self.solids.append(dict(v=verts, f=faces, uv=uvs, mat=mat, tags=tags, group=group, flat=flat))

    def rings(self, rings, mat, tag, group=None, cap=(0, 0), flat=False, tile=TILE):
        """Costura aneis (listas de pontos de mesmo tamanho). cap = quanto a tampa entra no solido."""
        n, m = len(rings[0]), len(rings)
        verts = [p for r in rings for p in r]
        circ = max(sum((r[i] - r[(i + 1) % n]).length for i in range(n)) for r in rings)
        reps = max(1, round(circ / tile))
        cen = [sum(r, V()) / n for r in rings]
        vlen = [0]
        for i in range(1, m):
            vlen.append(vlen[-1] + sum((rings[i][k] - rings[i - 1][k]).length for k in range(n)) / n / tile)
        faces, uvs = [], []
        for j in range(m - 1):
            for i in range(n):
                k = (i + 1) % n
                faces.append((j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i))
                u0, u1 = reps * i / n, reps * (i + 1) / n
                uvs.append(((u0, vlen[j]), (u1, vlen[j]), (u1, vlen[j + 1]), (u0, vlen[j + 1])))
        for e, j, o in ((0, 0, 1), (1, m - 1, m - 2)):
            d = cen[o] - cen[j]
            c = cen[j] + (d.normalized() * cap[e] if d.length > 1e-6 else V())
            verts.append(c)
            ci = len(verts) - 1
            for i in range(n):
                k = (i + 1) % n
                faces.append((j * n + i, j * n + k, ci))
                uvs.append(tuple(((p - c).x / tile, (p - c).y / tile) for p in (verts[j * n + i], verts[j * n + k], c)))
        self.add(verts, faces, uvs, mat, tag, group, flat)

    def surf(self, fn, levels, mat, tag, n=12, phase=0, **kw):
        """levels: (altura, offset) sobre uma superficie do corpo."""
        self.rings([[fn(2 * math.pi * (i + phase) / n - math.pi, z, o) for i in range(n)] for z, o in levels], mat, tag, **kw)

    def trunk(self, levels, mat, sleeve=None, legs=None, hand=None, group=None, cap=.02, tile=TILE):
        """Tronco continuo: bracos e pernas saem da propria malha, sem juncao sobreposta.

        levels: (z, offset) de baixo para cima. Com mangas, precisa conter as alturas HOLE.
        sleeve: (t, offset) ao longo do braco, a partir de ARM_T0. legs: (z, offset) de cima para baixo.
        hand: funcao lado -> aneis extras (8 pontos) emendados no punho.
        """
        N, verts, tags, faces, uvs = 12, [], [], [], []
        paint = ".p_" in mat  # roupa pintada: UV em pixels de uma tela 128x96 (ver Paint)
        px = lambda x, y: (x / 128, 1 - y / 96)
        uv_torso = lambda i, z: px(6 * i, (1.10 - z) * 80) if paint else (max(1, round(.80 / tile)) * i / N, z / tile)
        uv_arm = lambda k, v: px(80 + 4 * k, min(40, v * 80)) if paint else (k / 4, v / tile)
        uv_leg = lambda k, z: px(5 * k, 48 + (.50 - z) * 96) if paint else (k / 4, -z / tile)
        def vert(p, t):
            verts.append(p)
            tags.append(t)
            return len(verts) - 1
        def face(f, uv):
            faces.append(f)
            uvs.append(uv)
        def fan(ring, depth, toward, t):
            c = sum((verts[i] for i in ring), V()) / len(ring)
            ci = vert(c + (toward - c).normalized() * depth, t)
            for k, i in enumerate(ring):
                f = (i, ring[(k + 1) % len(ring)], ci)
                face(f, tuple((verts[q].x / tile, verts[q].y / tile) for q in f))
        def bridge(a, b, v0, v1, uv, turn=0):
            for k in range(8):
                m, q = (k + 1) % 8, (k + turn) % 8
                face((a[k], a[m], b[m], b[k]), (uv(q, v0), uv(q + 1, v0), uv(q + 1, v1), uv(q, v1)))
        mean = lambda ring: sum((verts[i] for i in ring), V()) / len(ring)
        grid = [[vert(torso_pt(2 * math.pi * i / N, z, o), "torso") for i in range(N)] for z, o in levels]
        zs = [z for z, _ in levels]
        h0 = zs.index(HOLE[0]) if sleeve else -9
        for j in range(len(levels) - 1):
            for i in range(N):
                if j in (h0, h0 + 1) and i in (2, 3, 8, 9): continue  # abertura do braco
                k = (i + 1) % N
                q = (i + 6) % N  # frente no meio da tela
                face((grid[j][i], grid[j][k], grid[j + 1][k], grid[j + 1][i]),
                     (uv_torso(q, zs[j]), uv_torso(q + 1, zs[j]), uv_torso(q + 1, zs[j + 1]), uv_torso(q, zs[j + 1])))
        fan(grid[-1], 0, mean(grid[-1]) + V((0, 0, 1)), "torso")
        if sleeve:
            a, b, c = grid[h0:h0 + 3]
            for s, (f, m, r) in ((1, (2, 3, 4)), (-1, (10, 9, 8))):
                # ordem: angulo crescente a partir da frente, passando por cima
                hole = [b[f], c[f], c[m], c[r], b[r], a[r], a[m], a[f]]
                ang = [2 * math.pi * k / 8 for k in range(8)]
                fn, first = arm_pt(s), sleeve[0]
                ring0 = [fn(x, *first) for x in ang]
                axis = sum(ring0, V()) / 8
                mid = []
                for k in range(8):  # anel do deltoide, levemente arredondado
                    bulge = .002 if math.sin(ang[k]) > .5 else .003 if math.sin(ang[k]) > -.5 else 0
                    mid.append(vert(verts[hole[k]].lerp(ring0[k], .52) + (ring0[k] - axis).normalized() * bulge, "ombro"))
                bridge(hole, mid, 0, .04, uv_arm, 4)
                prev, v = mid, .04
                rs = [ring0] + [[fn(x, t, o) for x in ang] for t, o in sleeve[1:]] + (hand(s) if hand else [])
                for q in rs:
                    cur = [vert(p, "arm") for p in q]
                    v1 = v + (mean(cur) - mean(prev)).length
                    bridge(prev, cur, v, v1, uv_arm, 4)
                    back, prev, v = prev, cur, v1
                fan(prev, cap, mean(back), "arm")
        if legs:
            z, o = levels[0]
            crotch = vert(V((0, .005, CROTCH_Z - o)), "torso")
            for s in (1, -1):
                prev = [grid[0][(s * i) % N] for i in range(7)] + [crotch]
                ang = [math.radians(x) for x in (-45, 0, 45, 90, 135, 180, 225, 270)]
                v = z
                for lz, lo in legs:
                    cur = []
                    for x in ang:
                        p = leg_pt(s)(s * x, lz, lo)
                        p.x = s * max(.003, s * p.x)  # nao cruza para a outra perna
                        cur.append(vert(p, "leg"))
                    bridge(prev, cur, v, lz, uv_leg)
                    back, prev, v = prev, cur, lz
                fan(prev, cap, mean(back), "leg")
        else:
            fan(grid[0], cap, mean(grid[1]), "torso")
        self.add(verts, faces, uvs, mat, tags, group)

    def tube(self, pts, radii, mat, tag, n=6, up=V((0, 0, 1)), **kw):
        """pts: polilinha; radii: r ou (largura, espessura)."""
        pts = [V(p) for p in pts]
        rs = []
        for i, p in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            u = up if isinstance(up, Vector) else V(up[i])
            x = t.cross(u)
            x = x.normalized() if x.length > 1e-4 else t.orthogonal().normalized()
            y = x.cross(t).normalized()
            r = radii[i] if isinstance(radii, (list, tuple)) and isinstance(radii[0], (list, tuple)) or (
                isinstance(radii, list)) else radii
            a, b = r if isinstance(r, (list, tuple)) else (r, r)
            rs.append([p + x * a * math.cos(2 * math.pi * (k + .5) / n) + y * b * math.sin(2 * math.pi * (k + .5) / n) for k in range(n)])
        self.rings(rs, mat, tag, **kw)

    def patch(self, fn, u0, u1, v0, v1, off, mat, tag, nu=2, nv=2, thick=.012, taper=0, **kw):
        """Placa que acompanha uma superficie (bolso, avental, peitilho)."""
        def grid(o):
            g = []
            for j in range(nv + 1):
                v = v0 + (v1 - v0) * j / nv
                k = 1 - taper * j / nv
                g.append([fn((u0 + u1) / 2 + (u1 - u0) * k * (i / nu - .5), v, o) for i in range(nu + 1)])
            return g
        a, b = grid(off), grid(off - thick)
        idx = lambda s, j, i: s * (nu + 1) * (nv + 1) + j * (nu + 1) + i
        verts = [p for g in (a, b) for r in g for p in r]
        W, H = (a[0][0] - a[0][-1]).length / TILE, (a[0][0] - a[-1][0]).length / TILE
        uvp = [(W * i / nu, H * j / nv) for _ in range(2) for j in range(nv + 1) for i in range(nu + 1)]
        faces = []
        for s in (0, 1):
            for j in range(nv):
                for i in range(nu):
                    faces.append((idx(s, j, i), idx(s, j, i + 1), idx(s, j + 1, i + 1), idx(s, j + 1, i)))
        for i in range(nu):
            for j in (0, nv):
                faces.append((idx(0, j, i), idx(0, j, i + 1), idx(1, j, i + 1), idx(1, j, i)))
        for j in range(nv):
            for i in (0, nu):
                faces.append((idx(0, j, i), idx(0, j + 1, i), idx(1, j + 1, i), idx(1, j, i)))
        self.add(verts, faces, [tuple(uvp[q] for q in f) for f in faces], mat, tag, flat=True, **kw)

    def ball(self, c, r, mat, tag, n=8, m=5, squash=(1, 1, 1), **kw):
        c = V(c)
        rs = []
        for j in range(m):
            a = math.pi * (j + .6) / (m + .2)
            rs.append([c + V((math.cos(2 * math.pi * i / n) * math.sin(a) * squash[0], math.sin(2 * math.pi * i / n) * math.sin(a) * squash[1],
                              -math.cos(a) * squash[2])) * r for i in range(n)])
        self.rings(rs, mat, tag, cap=(-r * .05, -r * .05), **kw)


# ---------------------------------------------------------------- pesos
def w_torso(p):
    z = p.z
    a, b, c, d = smooth(.60, .72, z), smooth(.74, .86, z), smooth(1.0, 1.05, z), smooth(1.06, 1.10, z)
    w = {"pelvis": 1 - a, "spine": a * (1 - b), "chest": b * (1 - c), "neck": c * (1 - d), "head": d}
    # ombro e quadril ja acompanham um pouco o membro, para a dobra se espalhar
    s, x = ("L" if p.x > 0 else "R"), abs(p.x)
    arm = .30 * smooth(.080, .125, x) * smooth(.90, .97, z) * (1 - smooth(1.0, 1.04, z))
    leg = .50 * smooth(.0, .10, x) * (1 - smooth(.48, .60, z))
    w = {k: v * (1 - arm - leg) for k, v in w.items()}
    w["upperarm." + s], w["thigh." + s] = arm, leg
    return w


def w_shoulder(p):
    s = "L" if p.x > 0 else "R"
    a = .64 - .36 * under_arm(p)      # embaixo o anel fica no tronco, como o comeco da manga: senao ela dobra sobre si mesma ao erguer o braco
    return {"chest": 1 - a, "upperarm." + s: a}


def under_arm(p):
    """0 na lateral e em cima da raiz do braco, 1 embaixo dela."""
    q = V((abs(p.x), p.y, p.z)) - SHOULDER
    return smooth(-.015, .055, q.x * ARM_DIR.z - q.z * ARM_DIR.x)


def w_arm(p):
    s = "L" if p.x > 0 else "R"
    q = V((abs(p.x), p.y, p.z)) - SHOULDER
    t = q.dot(ARM_DIR)
    k = under_arm(p)  # parte de baixo da raiz fica no tronco, senao sai pela axila
    a, b, c = smooth(-.06, .07 + .02 * k, t), smooth(ELBOW_T - .035, ELBOW_T + .035, t), smooth(WRIST_T - .015, WRIST_T + .02, t)
    return {"chest": 1 - a, "upperarm." + s: a * (1 - b), "forearm." + s: b * (1 - c), "hand." + s: c}


def w_leg(p):
    s = "L" if p.x > 0 else "R"
    a, b, c = 1 - smooth(.37, .56, p.z), 1 - smooth(KNEE_Z - .04, KNEE_Z + .04, p.z), 1 - smooth(ANKLE_Z - .015, ANKLE_Z + .03, p.z)
    return {"pelvis": 1 - a, "thigh." + s: a * (1 - b), "shin." + s: b * (1 - c), "foot." + s: c}


def w_skirt(p):
    a = 1 - smooth(.42, .64, p.z)  # segue a coxa pelo menos tanto quanto a pele, senao ela fura a frente
    l = smooth(-.045, .045, p.x)
    w = w_torso(V((0, p.y, p.z)))
    w = {k: v * (1 - a) for k, v in w.items()}
    h = 1 - smooth(KNEE_Z - .05, KNEE_Z + .05, p.z)
    w["thigh.L"], w["thigh.R"] = a * l * (1 - h), a * (1 - l) * (1 - h)
    w["skirt.L"], w["skirt.R"] = a * l * h, a * (1 - l) * h
    return w


def w_hair(p):
    a = .6 * (1 - smooth(1.02, 1.24, p.z))
    b = 1 - smooth(.92, 1.06, p.z)
    return {"head": 1 - a, "hair1": a * (1 - b), "hair2": b}


def w_tail(p):  # rabo de cavalo: segue a cabeca na raiz
    a = smooth(.20, .27, p.y)
    b = 1 - smooth(1.08, 1.24, p.z)
    return {"head": 1 - a, "hair1": a * (1 - b), "hair2": a * b}


def w_foot(p):
    s = "L" if p.x > 0 else "R"
    a = smooth(ANKLE_Z + .0, ANKLE_Z + .05, p.z)
    return {"foot." + s: 1 - a, "shin." + s: a}


BUCKLE = V((0, -.112, .678))  # a fivela anda inteira com este ponto do cinto: nao estica nem entorta com a barriga
RULES = dict(fivela=lambda p: w_torso(BUCKLE), ombro=w_shoulder, orelha=lambda p: {"head": 1}, torso=w_torso, arm=w_arm, leg=w_leg, skirt=w_skirt, hair=w_hair, **{"head.coque": lambda p: {"head": 1}}, tail=w_tail, foot=w_foot)


def weights(p, tag):
    if tag in RULES:
        w = RULES[tag](p)
    elif tag.endswith(".*"):
        w = {tag[:-1] + ("L" if p.x > 0 else "R"): 1}
    else:
        w = {tag: 1}
    return {k: v for k, v in w.items() if v > .004}


def halve(w):
    """Onde o vertice fica entre o tronco e o braco, passa pelo osso da axila: tronco, axila, braco, nunca direto de um para o outro."""
    s = next((b[-2:] for b in w if b.startswith("upperarm")), None)
    if not s or "chest" not in w: return w
    c, a = w["chest"], w["upperarm" + s]
    u, out = a / (a + c), {b: x for b, x in w.items() if b not in ("chest", "upperarm" + s)}
    out["axila" + s] = (c + a) * (1 - abs(2 * u - 1))
    out["chest" if u < .5 else "upperarm" + s] = (c + a) * abs(2 * u - 1)
    return out


def relax_armpit(W, P, tags, edges, times=8):
    """Na costura de baixo do braco cada vertice ia para um lado (um com o tronco, o vizinho com o braco) e a pele abria em pontas."""
    near = [[] for _ in W]
    for a, b in edges:
        near[a].append(b)
        near[b].append(a)
    seam = [i for i, t in enumerate(tags) if t == "arm" and any(tags[q] == "torso" for q in near[i]) and under_arm(P[i]) > .3 and P[i].z < .93]
    kd = KDTree(len(seam))
    for n, i in enumerate(seam): kd.insert(P[i], n)
    kd.balance()
    zone = {i: max(0, 1 - kd.find(p)[2] / (.04 if tags[i] == "torso" else .05)) for i, p in enumerate(P) if tags[i] in ("arm", "torso")}
    for _ in range(times):
        old = list(W)
        for i, k in zone.items():
            if k <= 0: continue
            m = min(1, k * 2) * .6
            out = {b: x * (1 - m) for b, x in old[i].items()}
            for q in near[i]:
                for b, x in old[q].items(): out[b] = out.get(b, 0) + x * m / len(near[i])
            W[i] = out
    return W


def ease_ring(W, P, tags, edges, times=6):
    """O anel da manga entre o tronco e o braco fica no meio-termo dos vizinhos, sem vinco embaixo do braco."""
    near = [[] for _ in W]
    for a, b in edges:
        near[a].append(b)
        near[b].append(a)
    ring = {i: under_arm(P[i]) for i, t in enumerate(tags) if t == "ombro"}
    ring = {i: k for i, k in ring.items() if k > 0}
    for _ in range(times):
        old = list(W)
        for i, k in ring.items():
            out = {b: x * (1 - k) for b, x in old[i].items()}
            for q in near[i]:
                for b, x in old[q].items(): out[b] = out.get(b, 0) + x * k / len(near[i])
            W[i] = {b: x for b, x in sorted(out.items(), key=lambda q: -q[1])[:4] if x > .004}
    return W


def remember_armpit(P, tags, faces):
    """Guarda a pele do tronco e a do braco separadas, e a costura entre elas, para snug()."""
    seam = [P[i] for f in faces for i in f if tags[i] == "arm" and any(tags[q] == "torso" for q in f) and P[i].z < .95]
    kd = KDTree(len(seam))
    for n, p in enumerate(seam): kd.insert(p, n)
    kd.balance()
    SKIN["seam"] = kd
    for part in ("arm", "torso"):
        f = [q for q in faces if all(tags[i] == part for i in q)]
        SKIN[part] = dict(v=P, f=f, tree=BVHTree.FromPolygons(P, f))


def snug(w, p, tag):
    """Em volta da axila o tecido se mexe igual a pele embaixo dele: com regra propria, ou ela furava a roupa ou a manga embolava."""
    if tag not in ("torso", "arm", "ombro", "cling") or "seam" not in SKIN: return w
    k = min(1, 1.7 * max(0, 1 - SKIN["seam"].find(p)[2] / .10))
    if tag == "ombro": k *= under_arm(p)
    if k <= 0: return w
    out = {b: x * (1 - k) for b, x in w.items()}
    for j, f in cling(p, SKIN["torso" if tag == "cling" else "arm" if tag == "ombro" else tag]):
        for b, x in SKIN["w"][j].items(): out[b] = out.get(b, 0) + x * f * k
    return {b: x for b, x in sorted(out.items(), key=lambda q: -q[1])[:4] if x > .004}


def relax(W, tags, edges, times=5):
    """Espalha os pesos onde uma peca encontra a outra (o quadril), para a dobra sair lisa. No ombro isso amassaria o braco."""
    body = ("torso", "leg")
    near = [[] for _ in W]
    for a, b in edges:
        near[a].append(b)
        near[b].append(a)
    zone = {i for i, t in enumerate(tags) if t in body and any(tags[q] != t and tags[q] in body for q in near[i])}
    for _ in range(2): zone |= {q for i in zone for q in near[i] if tags[q] in body}
    for _ in range(times):
        old = list(W)
        for i in zone:
            out = {b: x * .5 for b, x in old[i].items()}
            for q in near[i]:
                for b, x in old[q].items(): out[b] = out.get(b, 0) + x * .5 / len(near[i])
            W[i] = out
    return [{b: x for b, x in sorted(w.items(), key=lambda q: -q[1])[:4] if x > .01} for w in W]


# ---------------------------------------------------------------- formas do corpo
def shape_offset(p, w, kind):
    """Mesma deformacao aplicada em corpo e roupas, por isso tudo continua encaixando. O braco vai junto pelo osso (wide_arms.gd)."""
    trunk = sum(w.get(b, 0) for b in ("pelvis", "spine", "chest"))
    thigh = w.get("thigh.L", 0) + w.get("thigh.R", 0)
    d, z, sx = V(), p.z, (1 if p.x > 0 else -1)
    if kind == "feminino":
        waist = math.exp(-((z - .74) / .10) ** 2)
        hip = (1 - smooth(.56, .70, z)) * smooth(.27, .40, z)  # do alto do quadril ate logo acima do joelho
        d.x += trunk * p.x * (-.17 * waist - .10 * smooth(.80, .92, z) + .04 * hip)
        d.y += trunk * p.y * (-.12 * waist + (.10 if p.y > 0 else 0) * hip)
        front = smooth(0, .07, -p.y) * math.exp(-((z - .872) / (.072 if z > .872 else .056)) ** 2) * math.exp(-((abs(p.x) - .060) / .052) ** 2)
        d.y -= trunk * front * .032
        d.x += trunk * front * p.x * .07
        shin, foot = w.get("shin.L", 0) + w.get("shin.R", 0), w.get("foot.L", 0) + w.get("foot.R", 0)
        slim = .03 * shin + .14 * foot  # pe menor
        side = abs(p.x) - LEG_X  # para dentro engrossa menos, para uma coxa nao entrar na outra
        d.x += sx * side * ((.09 if side > 0 else .05 * smooth(0, .03, abs(p.x))) * thigh * hip - slim)
        d.y += p.y * (.07 * thigh * hip - slim)
    elif kind == "robusto":
        belly = math.exp(-((z - .68) / .15) ** 2)
        d.x += trunk * p.x * (.26 * belly + .08)
        d.y += trunk * (p.y * (.16 * belly + .06) - smooth(0, .08, -p.y) * math.exp(-((z - .74) / .115) ** 2) * .050)  # a barriga volta antes do cos
        c = V((sx * LEG_X, 0, z))
        d += thigh * V(((p.x - c.x) * (.16 if abs(p.x) > LEG_X else 0), p.y * .16, 0)) + V((thigh * .008 * sx, 0, 0))
    return d


SHAPES = ("feminino", "robusto")

# ---------------------------------------------------------------- cena
BONES = {  # nome: (cabeca, cauda, pai)
    "root": ((0, 0, 0), (0, .12, 0), None),
    "pelvis": ((0, 0, .56), (0, 0, .68), "root"),
    "spine": ((0, 0, .68), (0, 0, .82), "pelvis"),
    "chest": ((0, 0, .82), (0, 0, 1.02), "spine"),
    "neck": ((0, .004, 1.02), (0, 0, 1.09), "chest"),
    "head": ((0, 0, 1.09), (0, 0, 1.48), "neck"),
    "hair1": ((0, .20, 1.26), (0, .20, 1.06), "head"),
    "hair2": ((0, .20, 1.06), (0, .20, .86), "hair1"),
}
for _s, _n in ((1, "L"), (-1, "R")):
    _m = lambda v: (v[0] * _s, v[1], v[2])
    _a = lambda t: _m(SHOULDER + ARM_DIR * t)
    BONES["upperarm." + _n] = (_a(0), _a(ELBOW_T), "chest")
    BONES["axila." + _n] = (_a(0), _a(ELBOW_T), "chest")  # gira metade do que o braco gira (half_shoulder.gd)
    BONES["forearm." + _n] = (_a(ELBOW_T), _a(WRIST_T), "upperarm." + _n)
    BONES["hand." + _n] = (_a(WRIST_T), _a(WRIST_T + .13), "forearm." + _n)
    BONES["thigh." + _n] = (_m((LEG_X, 0, .54)), _m((LEG_X, 0, KNEE_Z)), "pelvis")
    BONES["skirt." + _n] = (_m((LEG_X, 0, KNEE_Z)), _m((LEG_X, 0, KNEE_Z - .12)), "thigh." + _n)  # barra das saias: so age sentado
    BONES["shin." + _n] = (_m((LEG_X, 0, KNEE_Z)), _m((LEG_X, .01, ANKLE_Z)), "thigh." + _n)
    BONES["foot." + _n] = (_m((LEG_X, .01, ANKLE_Z)), _m((LEG_X, -.12, .03)), "shin." + _n)

for _b, (_h, _t, _p) in BONES.items():
    _k = "hair" if _b.startswith("hair") else "head" if _b == "head" else _b if "." in _b else "torso"
    BONES[_b] = (warp(V(_h), _k), warp(V(_t), _k), _p)


def make_armature():
    arm = bpy.data.armatures.new("Rig")
    ob = bpy.data.objects.new("Rig", arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (h, t, par) in BONES.items():
        b = arm.edit_bones.new(n)
        b.head, b.tail = h, t
        if par: b.parent = arm.edit_bones[par]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


_mats = {}


def material(name):
    if name not in _mats:
        _mats[name] = bpy.data.materials.new(name)
    return _mats[name]


def _solid_object(s, tags, mats):
    me = bpy.data.meshes.new("s")
    me.from_pydata(s["v"], [], s["f"])
    uv = me.uv_layers.new(name="UVMap")
    li = 0
    for f in s["uv"]:
        for c in f:
            uv.data[li].uv = c
            li += 1
    for m in mats: me.materials.append(material(m))
    at = me.attributes.new("tag", "INT", "POINT")
    for d, t in zip(at.data, s["tags"]): d.value = tags.index(t)
    fl = me.attributes.new("flat", "INT", "FACE")
    for d in fl.data: d.value = int(s["flat"])
    for i, p in enumerate(me.polygons): p.material_index = mats.index(s["mat"][i] if isinstance(s["mat"], list) else s["mat"])
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("s", me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def melt(bm, kind, pair, reach, times):
    """Derrete a emenda entre duas partes do corpo: alisa os vertices em volta dela. Devolve a zona, que fica sem quina."""
    a, b = pair
    seam = [v.co.copy() for v in bm.verts if v[kind] in pair and any(e.other_vert(v)[kind] in pair and e.other_vert(v)[kind] != v[kind] for e in v.link_edges)]
    if not seam: return set()
    kd = KDTree(len(seam))
    for i, p in enumerate(seam): kd.insert(p, i)
    kd.balance()
    zone = {v: max(0, 1 - kd.find(v.co)[2] / reach) for v in bm.verts if v[kind] in pair}
    zone = {v: k for v, k in zone.items() if k > 0}
    for _ in range(times):
        new = {v: v.co.lerp(sum((e.other_vert(v).co for e in v.link_edges), V()) / len(v.link_edges), .5 * min(1, k * 1.6)) for v, k in zone.items()}
        for v, p in new.items(): v.co = p
    return set(zone)


def realize(geo, name, sharp=48, weld=0):
    """Une solidos do mesmo grupo com boolean (normais continuas nas juntas) e junta o resto."""
    tags = sorted({t for s in geo.solids for t in s["tags"]})
    mats = sorted({m for s in geo.solids for m in (s["mat"] if isinstance(s["mat"], list) else [s["mat"]])})
    groups, loose, src = {}, [], {}
    for s in geo.solids:
        ob = _solid_object(s, tags, mats)
        if s["group"]:
            groups.setdefault(s["group"], []).append(ob)
            src.setdefault(s["group"], []).extend((p, tags.index(t)) for p, t in zip(s["v"], s["tags"]))
        else:
            loose.append(ob)
    done = list(loose)
    for gname, obs in groups.items():
        base = obs[0]
        for o in obs[1:]:
            m = base.modifiers.new("b", "BOOLEAN")
            m.operation, m.solver, m.object = "UNION", "EXACT", o
        dg = bpy.context.evaluated_depsgraph_get()
        me = bpy.data.meshes.new_from_object(base.evaluated_get(dg))
        for o in obs: bpy.data.objects.remove(o)
        # o boolean embaralha atributos inteiros: recupera a tag pelo vertice original mais proximo
        kd = KDTree(len(src[gname]))
        for i, (p, _) in enumerate(src[gname]): kd.insert(p, i)
        kd.balance()
        if "tag" in me.attributes: me.attributes.remove(me.attributes["tag"])
        at = me.attributes.new("tag", "INT", "POINT")
        for v in me.vertices: at.data[v.index].value = src[gname][kd.find(v.co)[1]][1]
        ob = bpy.data.objects.new("s", me)
        bpy.context.scene.collection.objects.link(ob)
        done.append(ob)
    bpy.ops.object.select_all(action="DESELECT")
    for o in done: o.select_set(True)
    bpy.context.view_layer.objects.active = done[0]
    if len(done) > 1: bpy.ops.object.join()
    ob = done[0]
    ob.name = ob.data.name = name
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    flat = bm.faces.layers.int.get("flat")
    if weld:  # tira as lascas que o boolean deixa nas emendas
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=weld)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.0008)
    soft = set()
    for x, y, reach, times in getattr(geo, "melts", ()):
        soft |= melt(bm, bm.verts.layers.int["tag"], (tags.index(x), tags.index(y)), reach, times)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    for f in bm.faces: f.smooth = True
    for e in bm.edges:
        if len(e.link_faces) == 2:
            lim = 20 if flat and all(f[flat] for f in e.link_faces) else sharp  # solidos "flat" ficam facetados
            e.smooth = e.calc_face_angle(0) < math.radians(lim) and mats[e.link_faces[0].material_index].split(".")[0] == mats[e.link_faces[1].material_index].split(".")[0]
            if e.verts[0] in soft and e.verts[1] in soft: e.smooth = True
    bm.to_mesh(me)
    bm.free()
    return ob, tags


_dirs = []
for _i in range(40):  # hemisferio para o AO
    _z = (_i + .5) / 40
    _r, _ph = math.sqrt(1 - _z * _z), _i * 2.39996
    _dirs.append(V((_r * math.cos(_ph), _r * math.sin(_ph), _z)))


def limb(tag): return tag in ("arm", "ombro", "hand.*")


def bvh_by_limb(ob, tag):
    """Duas arvores: o corpo sem os bracos e so os bracos. O braco se mexe: a sombra dele no tronco (e a do tronco nele) nao pode ficar
    gravada, senao aparece uma mancha na axila quando ele sobe. A de verdade vem da luz do jogo."""
    v = [q.co.copy() for q in ob.data.vertices]
    out = []
    for want in (False, True):
        f = [tuple(p.vertices) for p in ob.data.polygons if any(limb(tag[i]) for i in p.vertices) == want]
        out.append(BVHTree.FromPolygons(v, f) if f else None)
    return out


def bvh_of(ob):
    return BVHTree.FromPolygons([v.co.copy() for v in ob.data.vertices], [tuple(p.vertices) for p in ob.data.polygons])


LIMBS = {}  # corpo base separado em tronco e bracos (bvh_by_limb)
PRE = {}  # BVH de cada peca antes de warp(), para o AO das outras
SKIN = {}  # corpo base (vertices, faces, pesos): pecas "cling" copiam dele
MOLD = {}  # molde de camisa (com regra e pesos de cada vertice): alcas "roupa" se mexem junto com ele


def set_mold(solid):
    f = [(q[0], q[i], q[i + 1]) for q in solid["f"] for i in range(1, len(q) - 1)]
    MOLD.update(v=solid["v"], f=f, t=solid["tags"], w=[snug(weights(p, t), p, t) for p, t in zip(solid["v"], solid["tags"])], tree=BVHTree.FromPolygons(solid["v"], f))
    edges = {tuple(sorted((q[i], q[i - 1]))) for q in f for i in range(3)}
    raised.S["molde"] = ([warp(p, t) for p, t in zip(solid["v"], solid["tags"])], solid["tags"], [halve(w) for w in MOLD["w"]], sorted(edges), f)


def cling(p, src=None):
    """Triangulo da pele (ou do molde) mais proximo e as coordenadas baricentricas de p nele."""
    loc, _, fi, _ = (src["tree"] if src else PRE["base__corpo"]).find_nearest(p)
    src = src or SKIN
    ids = src["f"][fi]
    a, b, c = (src["v"][i] for i in ids)
    v0, v1, v2 = b - a, c - a, loc - a
    d00, d01, d11, d20, d21 = v0.dot(v0), v0.dot(v1), v1.dot(v1), v2.dot(v0), v2.dot(v1)
    den = (d00 * d11 - d01 * d01) or 1
    v, w = (d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den
    return list(zip(ids, (1 - v - w, v, w)))


def finish(geo, name, rig, region_fn=None, extra_bvh=None, shapes=SHAPES, hat_fn=None, sharp=48, grad=None, extra=()):
    """Aplica pesos, AO em cor de vertice, regioes (UV2) e shape keys."""
    ob, tags = realize(geo, name, sharp, getattr(geo, "weld", .006) if name == "base__corpo" else 0)
    me = ob.data
    tag = [tags[min(max(d.value, 0), len(tags) - 1)] for d in me.attributes["tag"].data]
    near = {v.index: cling(v.co) for v in me.vertices if tag[v.index] == "cling"}
    worn = {v.index: cling(v.co, MOLD) for v in me.vertices if tag[v.index] == "roupa"}
    def worn_weights(i):
        out = {}
        for j, f in worn[i]:
            for b, x in MOLD["w"][j].items(): out[b] = out.get(b, 0) + x * f
        return {b: x for b, x in out.items() if x > .004}
    def place(p, i):  # proporcao final; a alca se desloca igual a camisa embaixo dela
        if i not in worn: return warp(p, tag[i])
        return p + sum(((warp(MOLD["v"][j], MOLD["t"][j]) - MOLD["v"][j]) * f for j, f in worn[i]), V())
    def skin_weights(i):
        out = {}
        for j, f in near[i]:
            for b, x in SKIN["w"][j].items(): out[b] = out.get(b, 0) + x * f
        for b in list(out):  # tecido do tronco quase nao segue o braco, senao estica ao levanta-lo
            if b.startswith(("upperarm", "forearm", "hand")):
                move = out[b] * .85
                out[b] -= move
                out["chest"] = out.get("chest", 0) + move
        return {b: x for b, x in out.items() if x > .004}
    W = [skin_weights(v.index) if v.index in near else worn_weights(v.index) if v.index in worn else weights(v.co, tag[v.index]) for v in me.vertices]
    if name == "base__corpo":
        edges = [tuple(e.vertices) for e in me.edges]
        W = relax(relax_armpit(W, [v.co.copy() for v in me.vertices], tag, edges), tag, edges)
        SKIN.update(v=[v.co.copy() for v in me.vertices], f=[tuple(p.vertices) for p in me.polygons], w=W)
        remember_armpit(SKIN["v"], tag, SKIN["f"])
    elif extra_bvh:
        W = [snug(w, v.co, tag[v.index]) for w, v in zip(W, me.vertices)]
        W = ease_ring(W, [v.co for v in me.vertices], tag, [tuple(e.vertices) for e in me.edges])
    for b in BONES: ob.vertex_groups.new(name=b)
    for i, w in enumerate(map(halve, W)):
        t = sum(w.values()) or 1
        for b, x in w.items(): ob.vertex_groups[b].add([i], x / t, "REPLACE")
    PRE[name] = bvh_of(ob)
    own = bvh_by_limb(ob, tag)
    if name == "base__corpo": LIMBS["corpo"] = own
    under = LIMBS["corpo"] if extra_bvh and extra_bvh is PRE.get("base__corpo") else (extra_bvh, extra_bvh)
    around = [[t for t in (own[k], under[k]) if t] for k in (0, 1)]
    ao = []
    for v in me.vertices:
        q = v.normal.to_track_quat("Z", "Y")
        hit = 0
        trees = around[limb(tag[v.index])]
        for d in _dirs:
            for t in trees:
                h = t.ray_cast(v.co + v.normal * .006, q @ d, .22)
                if h[0] is not None and h[1].dot(q @ d) < 0:  # face de costas = pele coberta saindo da roupa, nao faz sombra
                    hit += 1 - h[3] / .30
                    break
        a = 1 - .75 * hit / len(_dirs)
        a *= .90 + .10 * (v.normal.z * .5 + .5) * 1.0
        if grad: a *= grad(v.co)
        ao.append(min(1, max(.25, a)))
    col = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    reg = me.uv_layers.new(name="Region")
    for p in me.polygons:
        r = region_fn(p.center, "orelha" if any(tag[i] == "orelha" for i in p.vertices) else tag[p.vertices[0]]) if region_fn else 0
        for l in p.loop_indices:
            a = ao[me.loops[l].vertex_index]
            col.data[l].color = (a, a, a, 1)
            reg.data[l].uv = (r + .5, .5)
    me.color_attributes.active_color = col
    me.color_attributes.render_color_index = 0
    for a in ("tag", "flat"):
        if a in me.attributes: me.attributes.remove(me.attributes[a])
    # tudo acima foi calculado no espaco base; daqui em diante vale a proporcao final
    src = [v.co.copy() for v in me.vertices]
    for i, v in enumerate(me.vertices): v.co = place(src[i], i)
    if shapes or hat_fn:
        ob.shape_key_add(name="Basis")
        for k in shapes:
            sk = ob.shape_key_add(name=k)
            for i, v in enumerate(me.vertices):
                if i in near:  # exatamente a mesma deformacao da pele embaixo
                    off = sum((shape_offset(SKIN["v"][j], SKIN["w"][j], k) * f for j, f in near[i]), V())
                elif i in worn:
                    off = sum((shape_offset(MOLD["v"][j], MOLD["w"][j], k) * f for j, f in worn[i]), V())
                else:
                    off = shape_offset(BUCKLE if tag[i] == "fivela" else src[i], {"pelvis": 1} if tag[i] == "skirt" else W[i], k)  # saia alarga com o quadril, nao com a coxa
                sk.data[i].co = place(src[i] + off, i)
        for k, fn in dict(extra).items():  # ajustes que o jogo liga conforme o resto da roupa
            sk = ob.shape_key_add(name=k)
            for i, v in enumerate(me.vertices): sk.data[i].co = place(src[i] + V(fn(src[i], tag[i])), i)
        if hat_fn:
            sk = ob.shape_key_add(name="sob_chapeu")
            for i, v in enumerate(me.vertices): sk.data[i].co = warp(hat_fn(src[i].copy(), tag[i]), tag[i])
    if name.split("__")[0] in ("base", "cima", "baixo", "costas", "pescoco"): 
        raised.add_keys(ob, tag, [halve(w) for w in W])
        arm = [(BONES[b + ".L"][0] - BONES["upperarm.L"][0]).length for b in ("forearm", "hand")]
        raised.longer(ob, tag, W, *arm)
    ob.parent = rig
    ob.modifiers.new("Armature", "ARMATURE").object = rig
    return ob
