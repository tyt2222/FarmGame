"""Corpo, cabeca e mechas do personagem, usados por build_characters.py. Mesmo esqueleto, alturas e folgas da malha de referencia:
ela serve de molde, e por cima dela vao aneis limpos com joelho, panturrilha, cotovelo, pes com dedos e rosto com planos.
"""
import math
from mathutils.bvhtree import BVHTree
import reference as ref
from rig import V, SHOULDER, ARM_DIR, LEG_X, SPLAY, HEAD, TILE, lerp_profile, smooth

PI = math.pi
UP = V((-ARM_DIR.z, 0, ARM_DIR.x))
bump = lambda x, c, w: math.exp(-((x - c) / w) ** 2)


def loft(rings, cap=(.0, .0)):
    """Aneis de mesmo tamanho costurados em quadrados, com tampa em leque: (vertices, faces)."""
    n, m = len(rings[0]), len(rings)
    vs = [V(p) for r in rings for p in r]
    fs = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(m - 1) for i in range(n)]
    for j, d in ((0, cap[0]), (m - 1, cap[1])):
        o = 1 if j == 0 else m - 2
        c, q = (sum((V(p) for p in rings[k]), V()) / n for k in (j, o))
        vs.append(c + (c - q).normalized() * d)
        fs += [(j * n + i, j * n + (i + 1) % n, len(vs) - 1) for i in range(n)]
    return vs, fs


def molds(*parts):
    vs, fs = [], []
    for v, f in parts:
        n = len(vs)
        vs += v
        fs += [tuple(i + n for i in q) for q in f]
    return BVHTree.FromPolygons(vs, fs)


def outer(tree, c, d):
    """Ultima pele atravessada saindo de c na direcao d."""
    far, o, k = None, V(c), 0
    while k < 8:
        hit = tree.ray_cast(o, d, .5)[0]
        if hit is None: break
        far, o, k = hit, hit + d * .0005, k + 1
    return far


# ---------------------------------------------------------------- tronco
NECK = [(1.055, .054, .056, -.002), (1.082, .056, .062, -.010), (1.112, .061, .068, -.019), (1.145, .052, .056, -.024)]   # z, raio x, raio y, centro: entra no cranio
TRUNK_Z = [.485, .515, .55, .585, .64, .69, .74, .78, .82, .865, .905, .945, .970, .990, 1.006, 1.020, 1.036]


def trunk_relief(a, z):
    """a em graus, 0 = frente. Planos largos: clavicula, peito, cintura, espadua, coluna e quadril."""
    m, back = abs(a), 180 - abs(a)
    o = .0045 * bump(m, 38, 24) * bump(z, .982, .016) - .005 * bump(a, 0, 12) * bump(z, 1.004, .016)
    o += .003 * bump(m, 34, 22) * bump(z, .895, .040) - .003 * bump(a, 0, 9) * bump(z, .86, .10)
    o -= .003 * bump(m, 90, 34) * bump(z, .725, .055)
    o += .005 * bump(back, 34, 18) * bump(z, .900, .045) - .007 * bump(back, 0, 13) * bump(z, .80, .14)
    o += .006 * bump(back, 38, 24) * bump(z, .535, .040)
    return o


def trunk(old, neck, n=20):
    tree, rs = molds(old, neck), []
    for z in TRUNK_Z:
        r = []
        for i in range(n):
            a = 360 * i / n - 180
            d = V((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0))
            p = outer(tree, V((0, -.004, z)), d)
            r.append(p + d * trunk_relief(a, z))
        rs.append(r)
    for z, rx, ry, cy in NECK: rs.append([V((rx * math.sin(2 * PI * i / n - PI), cy - ry * math.cos(2 * PI * i / n - PI), z)) for i in range(n)])
    return loft(rs)


# ---------------------------------------------------------------- membros
# t ao longo do braco: raio de cima/baixo, raio da frente, raio de tras
ARM = [(-.055, .026, .035, .035), (-.025, .046, .049, .049), (.005, .059, .062, .061), (.035, .062, .064, .063), (.070, .062, .065, .063), (.115, .056, .058, .057), (.150, .052, .054, .054),
       (.170, .052, .051, .058), (.190, .053, .051, .060), (.210, .056, .054, .055), (.245, .059, .057, .055), (.280, .055, .053, .051), (.300, .050, .048, .047), (.322, .046, .045, .045)]


# altura no espaco base: raio dos lados, da frente, de tras (medidas finais)
LEG = [(.560, .084, .082, .090), (.500, .092, .088, .095), (.430, .091, .090, .092), (.395, .089, .089, .086), (.350, .081, .082, .075), (.325, .078, .089, .068),
       (.300, .078, .093, .065), (.280, .077, .088, .071), (.240, .077, .073, .087), (.200, .079, .069, .094), (.170, .071, .063, .083), (.152, .066, .061, .076), (.138, .064, .066, .071), (.110, .063, .069, .069)]


def leg(n=12):
    from rig import warp
    rs = []
    for z, w, f, b in LEG:
        zf = warp(V((LEG_X, 0, z)), "leg").z
        cx, r = LEG_X + SPLAY * (1 - smooth(.08, .48, z)), []
        for i in range(n):
            a = 2 * PI * (i + .5) / n
            s, c = math.sin(a), math.cos(a)
            side = w + (.004 * bump(z, .215, .035) if s > 0 else -.002)   # a panturrilha cresce mais para fora
            p = V((max(.004, cx + s * side), -c * (f if c > 0 else b), zf))
            r.append(ref.unwarp(p, "leg"))
        rs.append(r)
    return loft(rs)


# do calcanhar ao comeco dos dedos: y, lado de dentro, lado de fora, altura (em volta do centro do pe)
SOLE = [(.100, .040, .040, .050), (.074, .058, .058, .112), (.045, .065, .069, .150), (.000, .068, .073, .150), (-.045, .072, .077, .136), (-.090, .075, .080, .115), (-.130, .073, .078, .094), (-.160, .068, .072, .079)]
TOES = [(-.068, -.196, .064), (-.057, -.205, .073), (-.022, -.207, .072), (.004, -.203, .069), (.029, -.195, .066), (.052, -.185, .062), (.066, -.175, .057), (.072, -.166, .049)]   # contorno da ponta: x, y, altura
BAND = [(.105, .042, .062), (.053, .080, .158), (.000, .080, .155), (-.093, .083, .117), (-.175, .075, .072), (-.231, .040, .050)]   # o pe que as tiras da sandalia abracam


DOME = [(-1, .36), (-.93, .66), (-.62, .90), (-.16, 1), (.26, .98), (.64, .85), (.93, .61), (1, .34)]   # o mesmo contorno la atras: x, altura


def foot():
    """Pe inteirico, liso como a perna, que desce ate um bloco de dedos de frente reta; as quatro divisoes sao pintadas (p_pe)."""
    put = lambda x, y, z: ref.unwarp(V((LEG_X + SPLAY + x, y, z)), "foot")
    back = lambda x: .026 * max(0, (x + .035) / .10) ** 2   # a frente recua do dedao para o mindinho
    tall, m, rs = max(h for _, _, h in TOES), len(TOES), []
    for y, i, o, h in SOLE:
        k, r = smooth(-.02, -.16, y), []
        for (u, z), (x1, _, h1) in zip(DOME, TOES):
            x = u * (i if u < 0 else o)
            x += (x1 - x) * k
            r.append((x, y + back(x) * k, h * (z + (h1 / tall - z) * k)))
        rs.append(r)
    rs.append([(x, y, h * .80) for x, y, h in TOES])
    n, last = 2 * m, (len(rs) - 1) * 2 * m
    vs, fs = loft([[put(x * (.95 if j < 5 else 1), y, .001) for x, y, z in r] + [put(*p) for p in r[::-1]] for j, r in enumerate(rs)])
    tip = len(vs) - 1
    fs = [f for f in fs if tip not in f] + [(last + k, last + k + 1, last + n - 2 - k, last + n - 1 - k) for k in range(m - 1)]   # frente em faixa, nao em leque
    del vs[tip]
    def uv(i):   # x: de um lado ao outro; y: pele lisa (1), comeco dos dedos (.8), ponta (.4), chao (0)
        j, k = divmod(i, n)
        if i == tip - 1: return (.5, 1)
        x = TOES[k if k < m else n - 1 - k][0]
        v = 1 if j < len(rs) - 2 else (1 if k < m else .8) if j == len(rs) - 2 else 0 if k < m else .4
        return ((x - TOES[0][0]) / (TOES[-1][0] - TOES[0][0]), v)
    return vs, fs, [tuple(uv(i) for i in f) for f in fs]


# ---------------------------------------------------------------- mao
# do pulso a ponta: t ao longo do braco, u para as costas da mao, quanto dobra para a palma (graus), meia largura, meia espessura
PALM = [(.352, .001, 0, .048, .046), (.378, .003, 2, .058, .048), (.406, .004, 8, .068, .050), (.436, .000, 20, .071, .048),
        (.462, -.012, 38, .068, .045), (.481, -.031, 56, .064, .040), (.490, -.051, 72, .058, .034)]
THUMB = [(.366, -.008, -.032, .026), (.388, -.022, -.064, .029), (.412, -.038, -.081, .028), (.434, -.052, -.083, .025), (.450, -.062, -.077, .015)]   # t, u, y, raio

# a mesma mao fechada em volta de um cabo atravessado na palma, com o centro em HOLLOW (t, u): os dedos dao a volta e o polegar fecha por baixo
HOLLOW = (.412, -.060)
FIST = [(.352, .001, 0, .048, .046), (.378, .001, 2, .058, .050), (.408, -.002, 6, .068, .046), (.446, -.016, 38, .070, .040),
        (.464, -.056, 88, .068, .036), (.440, -.100, 142, .064, .034), (.398, -.106, 188, .058, .030)]
FIST_THUMB = [(.366, -.010, -.032, .028), (.366, -.044, -.056, .032), (.374, -.082, -.062, .031), (.396, -.112, -.058, .029), (.424, -.128, -.046, .021)]


def arm(palm=PALM):
    """Braco e mao numa malha so, do ombro a ponta dos dedos: (vertices, faces, regra de cada vertice, material e uv de cada face).
    A mao e relaxada: palma e quatro dedos num bloco dobrado; a largura corre em Y, com o polegar para a frente."""
    put = lambda t, u, y: SHOULDER + ARM_DIR * t + UP * u + V((0, y, 0))
    side = [(-1, .34), (-.88, .74), (-.52, .96), (0, 1), (.52, .96), (.88, .74), (1, .34)]
    ys, m = [(y, -z) for y, z in side] + side[::-1], len(side)
    n, rs = 2 * m, []
    for t, u, f, b in ARM:
        r = []
        for k in range(n):
            a = 2 * PI * (k + .5) / n - PI
            c, s = math.cos(a), math.sin(a)
            r.append(put(t, s * u, SHOULDER.y * 0 + c * (f if c < 0 else b)))
        rs.append(r)
    for j, (t, u, bend, w, h) in enumerate(palm):
        a, r = math.radians(bend), []
        for y, z in ys:
            short = .016 * max(0, j - 2) / 4 * max(0, y) ** 2   # o mindinho termina antes
            r.append(put(t + z * h * math.sin(a) - short * math.cos(a), u + z * h * math.cos(a) + short * math.sin(a), .003 * min(1, j) + y * w))
        rs.append(r)
    last = (len(rs) - 1) * n
    vs, fs = loft(rs)
    tip = len(vs) - 1
    fs = [f for f in fs if tip not in f] + [(last + k, last + k + 1, last + n - 2 - k, last + n - 1 - k) for k in range(m - 1)]   # ponta em faixa, nao em leque
    del vs[tip]
    first = len(ARM) * n
    tags = ["arm" if i < first or i == tip - 1 else "hand.*" for i in range(len(vs))]
    down = [1] * len(ARM) + [.9, .8, .62, .46, .30, .16, .05]   # os riscos dos dedos comecam em .44 na tela p_mao
    ang = lambda p: math.atan2((p - SHOULDER).dot(UP), -(p.y - SHOULDER.y)) / (2 * PI) + .5
    skin = ref.wrap_uv(vs, fs, ang, lambda p: (p - SHOULDER).dot(ARM_DIR), lambda a, t: ((80 + 32 * min(.999, max(.001, a))) / 128, 1 - min(40, max(0, t) * 80) / 96))
    own = [any(first <= i < tip - 1 for i in f) for f in fs]
    uvs = [tuple((.5 * (.5 + .48 * ys[i % n][0]), down[i // n]) for i in f) if o else q for f, o, q in zip(fs, own, skin)]
    return vs, fs, tags, ["skin.p_mao" if o else "skin.p_pele" for o in own], uvs


def thumb(path=THUMB):
    put, out = lambda t, u, y: SHOULDER + ARM_DIR * t + UP * u + V((0, y, 0)), []
    P, rs = [put(*p[:3]) for p in path], []
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        x = d.cross(V((0, 1, 0))).normalized()
        y = x.cross(d)
        rs.append([p + (x * math.cos(PI * (k + .5) / 4) * 1.05 + y * math.sin(PI * (k + .5) / 4) * .92) * path[i][3] for k in range(8)])
    vs, fs = loft(rs, (0, .006))
    return out + [(vs, fs, [((.75, .7),) * len(f) for f in fs])]


def closing(mirror):
    """Quanto cada ponto da mao anda ao fechar: {lado: funcao(ponto, regra)}, para as chaves de forma do corpo."""
    from mathutils.kdtree import KDTree
    out = {}
    for name, s in (("L", 1), ("R", -1)):
        ends = [(mirror(p, s), mirror(q, s)) for p, q in zip(arm()[0] + thumb()[0][0], arm(FIST)[0] + thumb(FIST_THUMB)[0][0])]
        tree = KDTree(len(ends))
        for i, (p, _) in enumerate(ends): tree.insert(p, i)
        tree.balance()
        def move(p, tag, tree=tree, ends=ends, s=s):
            if p.x * s <= 0: return V()
            near = [(i, max(d, 1e-5) ** -2) for _, i, d in tree.find_n(p, 4) if d < .02]   # na emenda do polegar, entre um e outro: sem dobras
            return sum(((ends[i][1] - ends[i][0]) * w for i, w in near), V()) / sum(w for _, w in near) if near else V()
        out[name] = move
    return out


# ---------------------------------------------------------------- cabelo
def lock(P, ups, w, th, cuts=3):
    """Mecha com crista no meio e bordas finas, em curva: aneis de seis pontos. P: caminho, ups: para fora da cabeca."""
    def curve(q):
        q = [2 * q[0] - q[1]] + list(q) + [2 * q[-1] - q[-2]]
        out = []
        for a, b, c, d in zip(q, q[1:], q[2:], q[3:]):
            out += [.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3) for t in (k / cuts for k in range(cuts))]
        return out + [q[-2]]
    path, up, wide = curve(P), curve(ups), [max(.002, x) for x in curve(w)]
    rs = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        x = t.cross(up[i]).normalized()
        y = x.cross(t).normalized()
        rs.append([p + x * wide[i] * a + y * wide[i] * th * b for a, b in ((-1, -.35), (-.55, .62), (0, 1.12), (.55, .62), (1, -.35), (0, -.8))])
    return rs


def hair_tone(p):
    """Raiz e pontas mais escuras e um brilho largo no alto: degrade, sem listras."""
    return .74 + .17 * smooth(.98, 1.34, p.z) + .11 * bump(p.z, 1.405, .055)


# ---------------------------------------------------------------- cabeca
HEAD_A = [0, 7.5, 20, 34, 50, 68, 88, 110, 134, 158]
HEAD_Z = [1.054, 1.072, 1.092, 1.114, 1.138, 1.158, 1.170, 1.186, 1.212, 1.245, 1.285, 1.335, 1.385, 1.428, 1.460]


def head_relief(a, z):
    m = abs(a)
    o = -.008 * bump(z, 1.163, .030) * (1 - smooth(45, 75, m))              # o focinho largo da malha antiga sai...
    o += {0: .030, 7.5: .013}.get(m, 0) * (bump(z, 1.170, .010) if z < 1.170 else bump(z, 1.170, .024))   # ...e entra um nariz pequeno
    o += .008 * bump(m, 40, 16) * bump(z, 1.150, .024)                       # macas do rosto
    o -= .006 * bump(m, 58, 16) * bump(z, 1.104, .018)                       # abaixo delas
    o -= .005 * bump(m, 26, 14) * bump(z, 1.216, .018)                       # orbitas
    o += .005 * bump(m, 26, 22) * bump(z, 1.262, .020)                       # sobrancelha
    o -= .006 * bump(m, 74, 16) * bump(z, 1.275, .035)                       # tempora
    o += .007 * bump(m, 84, 18) * bump(z, 1.118, .022)                       # canto do queixo
    o += .007 * bump(m, 0, 16) * bump(z, 1.074, .018) - .004 * bump(m, 0, 18) * bump(z, 1.112, .012)   # queixo e o vinco sob a boca
    return o


def head(old, female):
    tree, grid = molds(old), []
    angs = HEAD_A + [180] + [-a for a in reversed(HEAD_A[1:])]
    way = lambda a: V((math.sin(math.radians(a)), -math.cos(math.radians(a)), 0))
    for z in HEAD_Z:
        c = V((0, lerp_profile(HEAD, z)[2], z))
        near = lambda a: (lambda h: (h - c).length if h else .02)(outer(tree, c, way(a)))
        grid.append([c + way(a) * (near(a - 9) + near(a) + near(a + 9)) / 3 * 1.02 for a in angs])   # media dos vizinhos: sem o vinco no meio da testa
    for _ in range(4):   # alisa o degrau que a malha antiga tem embaixo do nariz
        was = [[p.copy() for p in r] for r in grid]
        for j, z in enumerate(HEAD_Z):
            for i, a in enumerate(angs):
                if 1.09 < z < 1.24 and abs(a) < 80:
                    lo, hi = was[j - 1][i], was[j + 1][i]
                    mid = lo.lerp(hi, (z - lo.z) / (hi.z - lo.z))
                    grid[j][i] = was[j][i].lerp(mid, .6)
    soft = lambda a, z: .55 if female and abs(a) > 45 and z < 1.2 else .8 if female else 1   # rosto feminino: queixo e nariz mais suaves
    vs, fs = loft([[p + way(a) * head_relief(a, z) * soft(a, z) for a, p in zip(angs, r)] for z, r in zip(HEAD_Z, grid)])
    vs[-1].z = max(p.z for p in old[0])
    vs[-2].z = min(p.z for p in old[0])
    return vs, fs


def ear(quad, s):
    """Concha com borda grossa no lugar da antiga placa; quad = os quatro cantos dela, em volta."""
    c = sum(quad, V()) / 4
    n = (quad[1] - quad[0]).cross(quad[2] - quad[0]).normalized()
    if n.y > 0: n = -n
    zs, xs = sorted(quad, key=lambda p: p.z), None
    inn = [p for p in quad if abs(p.x) < abs(c.x)]
    out = [p for p in quad if abs(p.x) >= abs(c.x)]
    i0, i1 = sorted(inn, key=lambda p: p.z)
    o0, o1 = sorted(out, key=lambda p: p.z)
    at = lambda u, v: i0.lerp(o0, u).lerp(i1.lerp(o1, u), v)
    rim = [(-.25, .06), (.40, -.02), (.82, .16), (1.0, .48), (1.02, .80), (.74, 1.02), (.30, 1.04), (-.25, .90)]
    edge = [at(u, v) for u, v in rim]
    hole = [at(.32 + (u - .32) * .58, .52 + (v - .52) * .60) for u, v in rim]
    vs = [p - n * .016 for p in edge] + [p + n * .004 for p in edge] + [p + n * .004 for p in (e.lerp(h, .55) for e, h in zip(edge, hole))] + [p - n * .006 for p in hole]
    k = len(rim)
    fs = [tuple(range(k)), tuple(range(3 * k, 4 * k))]
    for j in range(3): fs += [(j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i) for i in range(k)]
    return vs, fs
