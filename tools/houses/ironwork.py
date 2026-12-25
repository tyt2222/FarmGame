"""Ferragens: o fogao de todas as casas, a chaleira e as coisas do ferreiro. Formas simples; o detalhe e pintado em fogao.png e
ferraria.png (make_surfaces.py), cada peca com o seu pedaco da folha. Pedaco de build_houses.py."""


def px(x, y, w, h):
    """Pedaco da folha de 128 pixels, a partir do canto de cima: a da esquerda para a direita, b de baixo para cima."""
    return lambda a, b: ((x + .5 + a * (w - 1)) / 128, 1 - (y + h - .5 - b * (h - 1)) / 128)


U_DOOR, U_SIDE, U_PLATE, U_PIPE, U_COLLAR = px(0, 0, 44, 34), px(64, 0, 56, 44), px(0, 44, 64, 56), px(98, 44, 30, 32), px(98, 76, 30, 6)
U_KETTLE, U_ENAMEL, U_GRIP, U_LEG, U_POTLID = px(0, 100, 64, 28), px(64, 100, 16, 16), px(80, 100, 16, 8), px(100, 84, 16, 16), px(64, 70, 28, 28)
U_ANVIL, U_WAIST, U_FACE, U_IRON, U_RUSTY = px(0, 0, 64, 16), px(0, 16, 32, 24), px(0, 40, 64, 18), px(32, 16, 32, 16), px(64, 0, 64, 32)
U_DISC, U_RIM, U_JAW, U_PAINTED = px(64, 32, 48, 48), px(0, 60, 64, 12), px(0, 76, 24, 20), px(96, 96, 32, 32)
U_STEEL, U_HOOK, U_GOLD, U_HANDLE = px(0, 96, 32, 16), px(32, 96, 32, 16), px(64, 80, 32, 16), px(96, 80, 32, 16)


def welded(g, draw):
    old = set(g.bm.verts)
    draw()
    bmesh.ops.remove_doubles(g.bm, verts=[v for v in g.bm.verts if v not in old], dist=1e-5)


def tubo(g, path, radii, ref, uv, n=8, wide=1.0, closed=False):
    """Tubo num plano so (ref: a normal dele), que nao torce. uv(em volta, ao longo). wide: mais largo para os lados de ref."""
    if uv not in (U_ENAMEL, U_LEG): uv = lambda a, b, lying=uv: lying(b, 1 - a)      # nas outras o brilho pintado corre deitado
    k, rings, along = len(path), [], [0.0]
    radii = radii if isinstance(radii, (list, tuple)) else [radii] * k
    for i, p in enumerate(path):
        a, b = (path[i - 1], path[(i + 1) % k]) if closed else (path[max(i - 1, 0)], path[min(i + 1, k - 1)])
        v = (b - a).normalized().cross(ref).normalized()
        rings.append([p + (ref * math.cos(2 * math.pi * (j + .5) / n) * wide + v * math.sin(2 * math.pi * (j + .5) / n)) * radii[i] for j in range(n)])
        if i: along.append(along[-1] + (p - path[i - 1]).length)
    if closed:
        rings.append(rings[0]); path = path + [path[0]]; along.append(along[-1] + (path[0] - path[-2]).length)
    def draw():
        for i in range(len(rings) - 1):
            b0, b1 = along[i] / along[-1], along[i + 1] / along[-1]
            for j in range(n):
                a0, a1 = 1 - abs(1 - 2 * j / n), 1 - abs(1 - 2 * (j + 1) / n)       # ida e volta: sem emenda
                faces(g, [rings[i][j], rings[i][(j + 1) % n], rings[i + 1][(j + 1) % n], rings[i + 1][j]], [(0, 1, 2, 3)], [[uv(a0, b0), uv(a1, b0), uv(a1, b1), uv(a0, b1)]], (path[i] + path[i + 1]) / 2)
        if not closed:
            for r, p, o, b in ((rings[0], path[0], path[1], .05), (rings[-1], path[-1], path[-2], .95)): faces(g, r, [tuple(range(n))], [[uv(.4 + .2 * (j % 2), b) for j in range(n)]], o)
    welded(g, draw)


def stack_(g, rings, sides, top, bottom=None):
    """Peca de secao retangular: aneis de 4 pontos de baixo para cima; sides: a pintura de cada andar."""
    def draw():
        for (r0, r1), uv in zip(zip(rings, rings[1:]), sides):
            mid = sum(r0 + r1, V()) / 8
            for i in range(4): faces(g, [r0[i], r0[(i + 1) % 4], r1[(i + 1) % 4], r1[i]], [(0, 1, 2, 3)], [[uv(0, 0), uv(1, 0), uv(1, 1), uv(0, 1)]], mid)
        mid = sum(rings[0] + rings[-1], V()) / 8
        for r, uv in ((rings[-1], top), (rings[0], bottom or sides[0])): faces(g, r, [(0, 1, 2, 3)], [[uv(0, 0), uv(1, 0), uv(1, 1), uv(0, 1)]], mid)
    welded(g, draw)


def cube_(g, q, a0, a1, b0, b1, z0, z1, side, top=None):
    rect = lambda z: [q(a0, b0, z), q(a1, b0, z), q(a1, b1, z), q(a0, b1, z)]
    stack_(g, [rect(z0), rect(z1)], [side], top or side)


def wheel_(g, c, ax, r, half, disc_uv, rim_uv, n=20, bevel=.02):
    """Roda de pe no eixo ax."""
    u = ax.cross(Z).normalized()
    at = lambda i, k, w: c + (u * math.cos(2 * math.pi * i / n) + Z * math.sin(2 * math.pi * i / n)) * k + ax * w
    prof = [(r - bevel, -half), (r, -half + bevel), (r, half - bevel), (r - bevel, half)]
    def draw():
        for j, ((k0, w0), (k1, w1)) in enumerate(zip(prof, prof[1:])):
            for i in range(n):
                a0, a1 = i % 5 / 5, (i % 5 + 1) / 5
                faces(g, [at(i, k0, w0), at(i + 1, k0, w0), at(i + 1, k1, w1), at(i, k1, w1)], [(0, 1, 2, 3)], [[rim_uv(a0, j / 3), rim_uv(a1, j / 3), rim_uv(a1, (j + 1) / 3), rim_uv(a0, (j + 1) / 3)]], c)
        for s in (-1, 1): faces(g, [at(i, r - bevel, s * half) for i in range(n)], [tuple(range(n))], [[disc_uv(.5 + .47 * math.cos(2 * math.pi * i / n), .5 + .47 * math.sin(2 * math.pi * i / n)) for i in range(n)]], c)
    welded(g, draw)


# ------------------------------------------------------------------ fogao e chaleira
def enamel_kettle(m, c, d, s=1.0):
    """Chaleira esmaltada: bojo baixo, bico curvo para d, alca em arco com pega de madeira."""
    g = tex(m, "fogao")
    n = Z.cross(d)
    torno(g, c, [(.105 * s, 0), (.138 * s, .022 * s), (.150 * s, .065 * s), (.135 * s, .112 * s), (.095 * s, .150 * s), (.066 * s, .162 * s)], U_KETTLE, 16)
    disc(g, c, [(.072 * s, .160 * s), (.066 * s, .172 * s), (.022 * s, .186 * s)], 0, 16)
    for f in g.bm.faces[-17:]:                          # a tampa usa o circulo pintado, visto de cima
        for l in f.loops:
            p = (l.vert.co - c) / (.15 * s)
            l[g.uv].uv = U_POTLID(.5 + p.x, .5 + p.y)
    torno(g, c, [(.012 * s, .184 * s), (.024 * s, .200 * s), (.022 * s, .216 * s), (.003 * s, .222 * s)], U_GRIP, 8)
    at = lambda a, z: c + d * a * s + Z * z * s
    tubo(g, [at(.115, .055), at(.165, .075), at(.195, .115), at(.215, .155), at(.238, .172)], [.034 * s, .028 * s, .021 * s, .017 * s, .016 * s], n, U_ENAMEL, 8)
    arc = [at(-.112 * math.cos(t), .125 + .165 * math.sin(t)) for t in (math.pi * k / 10 for k in range(11))]
    tubo(g, arc, .0095 * s, n, U_LEG, 6)
    tubo(g, arc[4:7], .019 * s, n, U_GRIP, 8)


def iron_stove(m, c, f=X, side=1, s=1.0):
    """Fogao de ferro de todas as casas (o Otto que fez): porta lisa fechada, cano no meio do fundo
    ate o teto e a chaleira. c: no chao; f: para onde olha a boca; side: a chaleira fica do outro lado, para quem olha de frente; s: tamanho."""
    g, q0 = tex(m, "fogao"), frame_(c, f)
    q = lambda a, b, z: q0(a * s, b * s, z * s)
    u = q0(1, 0, 0) - c
    m.setdefault("pedra", S.Mesh()).beam([q(0, -.5, .025), q(0, .55, .025)], (1.25 * s, .05 * s), 2, up=Z)
    for a in (-.33, .33):
        for b in (-.26, .26): torno(g, q(a, b, .045), [(.036 * s, 0), (.030 * s, .04 * s), (.050 * s, .17 * s)], U_LEG, 8)
    box(g, q(0, 0, .2), u * .42 * s, f * .32 * s, Z * .58 * s, U_SIDE, U_SIDE, U_LEG)
    box(g, q(0, 0, .776), u * .47 * s, f * .37 * s, Z * .065 * s, U_COLLAR, U_COLLAR, U_PLATE)
    box(g, q(0, .318, .275), u * .285 * s, f * .026 * s, Z * .44 * s, U_DOOR, U_COLLAR, U_COLLAR)                       # porta fechada: dobradicas a direita, puxador a esquerda
    for z in (.355, .615): tubo(g, [q(.293, .335, z - .035), q(.293, .335, z + .035)], .019 * s, f, U_LEG, 8)
    tubo(g, [q(-.215, b, .495) for b in (.336, .355, .368, .392, .412, .420)], [r * s for r in (.018, .018, .034, .042, .030, .012)], Z, U_GRIP, 10)
    p = q(0, -.25, .83)
    z, top = p.z, RH + .1
    k = max(1, round((top - z) / .45))
    for i in range(k): torno(g, P(p.x, p.y, 0), [(.085 * s, z + (top - z) * i / k), (.085 * s, z + (top - z) * (i + 1) / k)], U_PIPE, 12)
    for h in (z + .002, z + (top - z) / k, z + (top - z) * 2 / k)[:k + 1]: torno(g, P(p.x, p.y, 0), [(.086 * s, h), (.104 * s, h + .006), (.104 * s, h + .044), (.086 * s, h + .05)], U_COLLAR, 12)
    enamel_kettle(m, q(-side * .2, .06, .8415), (f - u * side).normalized(), s)


# ------------------------------------------------------------------ ferreiro
def anvil(m, c, along_, s=1.0, deep=1.0):
    """Bigorna com o chifre para along_. c: embaixo dela. Topo a .35 s."""
    g, t = tex(m, "ferraria"), Z.cross(along_)
    r = lambda z, x0, x1, w: [c + along_ * x * s + t * y * w * s * deep + Z * z * s for x, y in ((x0, -1), (x1, -1), (x1, 1), (x0, 1))]
    stack_(g, [r(0, -.17, .17, .120), r(.05, -.17, .17, .120), r(.085, -.115, .115, .080), r(.13, -.085, .085, .058), r(.175, -.10, .10, .064), r(.215, -.205, .155, .092)], [U_IRON, U_WAIST, U_WAIST, U_WAIST, U_WAIST], U_IRON)
    stack_(g, [r(.213, -.215, .16, .097), r(.35, -.215, .16, .097)], [U_ANVIL], U_FACE, U_IRON)
    stack_(g, [r(.235, .155, .215, .074), r(.322, .155, .215, .074)], [U_STEEL], U_STEEL)
    at = lambda x, z: c + along_ * x * s + Z * z * s
    tubo(g, [at(.20, .262), at(.27, .268), at(.34, .280), at(.41, .296), at(.47, .312)], [.062 * s, .058 * s, .046 * s, .029 * s, .008 * s], t, U_STEEL, 10, 1.15 * deep)


def anchor(m, foot, up, side, s=1.0):
    """Ancora de ferro: foot, a ponta de baixo; up, ao longo da haste; side, para onde abrem os bracos."""
    g = tex(m, "ferraria")
    q = lambda a, h: foot + side * a * s + up * h * s
    n = side.cross(up).normalized()
    tubo(g, [q(0, .03), q(0, .3), q(0, .7), q(0, 1.0)], [.058 * s, .050 * s, .042 * s, .044 * s], n, U_RUSTY, 8)
    tubo(g, [q(math.sin(a) * .1, 1.09 + math.cos(a) * .1) for a in [2 * math.pi * k / 14 for k in range(14)]], .022 * s, n, U_IRON, 7, closed=True)
    tubo(g, [q(-.29, .86), q(-.27, .86), q(0, .86), q(.27, .86), q(.29, .86)], [.022 * s, .032 * s, .042 * s, .032 * s, .022 * s], n, U_HANDLE, 8)      # cepo de madeira
    for e in (-1, 1): tubo(g, [q(e * .285, .86), q(e * .30, .86), q(e * .33, .86), q(e * .345, .86)], [.030 * s, .044 * s, .044 * s, .028 * s], n, U_IRON, 8)
    turn = [-1.22 + 2.44 * k / 14 for k in range(15)]
    at = lambda a: q(math.sin(a) * .47, .49 - math.cos(a) * .47)
    tubo(g, [at(a) for a in turn], [(.030 + .032 * (1 - abs(k - 7) / 7)) * s for k in range(15)], n, U_RUSTY, 8, .85)
    for e in (-1, 1):                                    # patas: ponta de flecha inteira, encaixada no fim do braco
        a = e * 1.22
        p, t = at(a), (side * math.cos(a) + up * math.sin(a) * e * e) * 1.0
        t = (side * math.cos(a) * e + up * abs(math.sin(a))).normalized()
        w = n.cross(t)
        vs = [p + t * .15 * s, p + w * .115 * s - t * .05 * s, p - t * .015 * s + n * .042 * s, p - w * .115 * s - t * .05 * s, p - t * .015 * s - n * .042 * s, p - t * .045 * s]
        for i, j, k in ((0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)):
            faces(g, [vs[i], vs[j], vs[k]], [(0, 1, 2)], [[U_RUSTY(.42, .9), U_RUSTY(.36, .5), U_RUSTY(.56, .5)]], p + t * .02 * s)


def horseshoe(m, c, u, v, r=.09, gold=False):
    pts = [c + u * math.cos(a) * r + v * math.sin(a) * r * 1.15 for a in [-1.1 + k * (math.pi + 2.2) / 12 for k in range(13)]]
    tubo(tex(m, "ferraria"), pts, [.016] + [.019] * 11 + [.016], u.cross(v), U_GOLD if gold else U_STEEL, 6, .6)


def hammer_head(m, c, d, s=1.0):
    """Cabeca de martelo ao longo de d, com a cara polida."""
    g, t = tex(m, "ferraria"), Z.cross(d).normalized()
    q = lambda a, b, z: c + d * a * s + t * b * s + (d.cross(t)) * z * s
    cube_(g, q, -.085, .055, -.034, .034, -.034, .034, U_IRON)
    cube_(g, q, .05, .09, -.042, .042, -.042, .042, U_STEEL)


def grindstone(m, wood, c, crank=-1):
    """Rebolo de afiar no cavalete, com manivela. O eixo e X; crank: o lado da manivela."""
    g, h, r = tex(m, "ferraria"), .60, .30
    for s in (-1, 1):
        for e in (-1, 1): wood.beam([c + P(s * .15 + e * .008, e * .34, 0), c + P(s * .15 + e * .008, e * .025, h + .02)], (.075, .055), 3, up=X)
        wood.beam([c + P(s * .15, -.31, .17), c + P(s * .15, .31, .17)], (.075, .045), 1, up=X)
        cube_(g, lambda a, b, z: c + P(a, b, z), s * .15 - .042, s * .15 + .042, -.05, .05, h - .035, h + .045, U_IRON)
    for e in (-1, 1): wood.beam([c + P(-.163, e * .245, .165), c + P(.163, e * .245, .165)], (.05, .06), 1, up=Z)
    wheel_(g, c + Z * h, X, r, .068, U_DISC, U_RIM)
    tubo(g, [c + P(-.23, 0, h), c + P(.23, 0, h)], .024, Z, U_STEEL, 8)
    x = crank * .235
    tubo(g, [c + P(x, 0, h + .03), c + P(x, 0, h - .17)], .020, X, U_IRON, 6)
    tubo(g, [c + P(x, 0, h - .155), c + P(x + crank * .13, 0, h - .155)], [.022, .026], Z, U_HANDLE, 8)


def oil_barrel(m, wood, c, r=.26, h=.64):
    """Barril de tempera aberto, com o oleo na malha "oleo" (oil.gdshader)."""
    g, grain = tex(m, "ferraria"), lambda a, b: (b * .42, tv(1, (a * 6) % 1.0001))
    torno(wood, c, [(r * .84, 0), (r * .97, h * .25), (r, h * .5), (r * .97, h * .75), (r * .86, h)], grain, 18)
    torno(wood, c, [(r * .80, h - .14), (r * .76, h)], grain, 18, True)
    torno(wood, c, [(r * .86, h), (r * .76, h + .0001)], fita(3), 18)
    for f, k in ((.10, .905), (.36, .99), (.64, .99), (.90, .915)): torno(g, c, [(r * k, h * f - .026), (r * k + .014, h * f - .024), (r * k + .014, h * f + .024), (r * k, h * f + .026)], U_IRON, 18)
    m.setdefault("oleo", S.Mesh()).solid([c + P(r * .79 * math.cos(2 * math.pi * k / 18), r * .79 * math.sin(2 * math.pi * k / 18), h - .055) for k in range(18)], [tuple(range(18))], [[(0, 0)] * 18])


def vise(m, c, f, s=1.0):
    """Morsa de bancada pintada de verde, com mordentes de aco, fuso e a barra de apertar."""
    g, q0 = tex(m, "ferraria"), frame_(c, f)
    q = lambda a, b, z: q0(a * s, b * s, z * s)
    torno(g, c, [(.092 * s, 0), (.092 * s, .022 * s), (.066 * s, .034 * s), (.062 * s, .060 * s)], U_IRON, 12)
    rect = lambda z, a, b0, b1: [q(-a, b0, z), q(a, b0, z), q(a, b1, z), q(-a, b1, z)]
    stack_(g, [rect(.056, .056, -.125, .035), rect(.125, .062, -.150, .035)], [U_PAINTED], U_STEEL, U_PAINTED)             # corpo, com a mesinha de bater atras
    stack_(g, [rect(.120, .058, -.072, -.004), rect(.170, .090, -.062, -.004), rect(.232, .090, -.050, -.004)], [U_PAINTED, U_PAINTED], U_PAINTED)
    stack_(g, [rect(.066, .045, .045, .125), rect(.120, .055, .045, .125), rect(.170, .090, .045, .105), rect(.232, .090, .045, .092)], [U_PAINTED] * 3, U_PAINTED)
    for b in (-.006, .032): cube_(g, q, -.094, .094, b, b + .015, .178, .240, U_JAW, U_STEEL)
    cube_(g, q, -.030, .030, .03, .05, .075, .115, U_STEEL)                                                              # guia
    n = q(1, 0, 0) - q(0, 0, 0)
    tubo(g, [q(0, .12, .098), q(0, .135, .098), q(0, .205, .098)], [.030 * s, .021 * s, .021 * s], Z, U_STEEL, 8)
    tubo(g, [q(0, .198, .098), q(0, .236, .098)], .032 * s, Z, U_IRON, 8)
    d = (n.normalized() * .82 + Z * .57)
    o = q(0, .217, .098)
    tubo(g, [o - d * .105 * s, o + d * .105 * s], .0105 * s, f, U_STEEL, 6)
    for e in (-1, 1): tubo(g, [o + d * e * k * s for k in (.098, .106, .122, .130)], [.012 * s, .020 * s, .020 * s, .010 * s], f, U_STEEL, 7)


def fish_hook(m, c, s, gold=False):
    """Anzol pendurado na parede do fundo (chapado em X, Z), com farpa. c: o olho dele."""
    g, uv, r = tex(m, "ferraria"), U_GOLD if gold else U_HOOK, .017 * s + .003
    at = lambda x, z: c + P(x * s, 0, z * s)
    pts = [at(0, 0), at(0, -.15), at(0, -.29)] + [at(.09 - .09 * math.cos(t), -.29 - .09 * math.sin(t)) for t in (math.pi * k / 10 for k in range(1, 11))] + [at(.183, -.235), at(.180, -.170)]
    tubo(g, pts, [r] * 12 + [r * .95, r * .80, .0015], Y, uv, 8)
    tubo(g, [at(.180, -.222), at(.150, -.250), at(.128, -.262)], [r * .75, r * .5, .0015], Y, uv, 6)             # farpa
    tubo(g, [at(.034 * math.sin(t), .034 + .034 * math.cos(t)) for t in (2 * math.pi * k / 12 for k in range(12))], .010 * s + .002, Y, uv, 6, closed=True)
