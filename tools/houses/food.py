"""Comidas das mesas: formas simples de poucos lados com a textura pintada (comidas.png, feita em make_surfaces.py).
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta.
g: a malha tex(m, "comidas"); c: o ponto na mesa. Sao um pouco maiores que o natural, para ler de longe."""

BUN, SIDES, LETTUCE, LOAF, PIE, WARE, STEW, TACO, FILLING, CHEESE, FISH, SLICES, PLATE, ROLL, STEAMED, CRUMB = range(16)


def spot(k, u, v):
    """Ponto (0..1, v para baixo) do quadro k da folha de 4 x 4."""
    return ((k % 4 * 32 + .5 + u * 31) / 128, 1 - (k // 4 * 32 + .5 + v * 31) / 128)


def strip(k, s, u, v):
    """Ponto da tira s (0 a 3, de 8 pixels) do quadro k."""
    return ((k % 4 * 32 + .5 + u * 31) / 128, 1 - (k // 4 * 32 + s * 8 + .5 + v * 7) / 128)


def faces(g, verts, fs, uvs, ref):
    """Faces soltas, todas viradas para longe de ref."""
    vs = [g.bm.verts.new(p) for p in verts]
    for f, u in zip(fs, uvs):
        q = g.bm.faces.new([vs[i] for i in f])
        for l, uv in zip(q.loops, u): l[g.uv].uv = uv
        q.normal_update()
        if q.normal.dot(q.calc_center_median() - ref) < 0: q.normal_flip()


def disc(g, c, prof, k, n=9, sx=1, sy=1, a=0, wave=0, ref=None):
    """Cupula, prato ou caldo: aneis (raio, altura) de fora para o meio, pintados como vistos de cima. O ultimo anel vira tampa."""
    d, e = P(math.cos(a), math.sin(a), 0), P(-math.sin(a), math.cos(a), 0)
    along = [0]
    for (r0, z0), (r1, z1) in zip(prof, prof[1:]): along.append(along[-1] + math.hypot(r1 - r0, z1 - z0))
    full = along[-1] + prof[-1][0]
    vs, st = [], []
    for (r, z), s in zip(prof, along):
        for i in range(n):
            t = 2 * math.pi * (i + .5) / n
            b = wave * (1 if i % 2 else -1) * r / prof[0][0]
            vs.append(c + d * (r + b * .6) * math.cos(t) * sx + e * (r + b * .6) * math.sin(t) * sy + Z * (z + b))
            f = .5 * (1 - s / full)
            st.append(spot(k, .5 + f * math.cos(t), .5 - f * math.sin(t)))
    fs = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(prof) - 1) for i in range(n)]
    fs.append(tuple((len(prof) - 1) * n + i for i in range(n)))
    faces(g, vs, fs, [[st[i] for i in f] for f in fs], ref or c - Z * .5)


def band(g, c, prof, k, s, n=9, inside=False, sx=1, sy=1):
    """Lado redondo: aneis (raio, altura) de baixo para cima, com a tira s em volta."""
    vs = [c + P(r * math.cos(2 * math.pi * (i + .5) / n) * sx, r * math.sin(2 * math.pi * (i + .5) / n) * sy, z) for r, z in prof for i in range(n)]
    m = len(prof) - 1
    for j in range(m):
        for i in range(n):
            q = [vs[j * n + i], vs[j * n + (i + 1) % n], vs[(j + 1) * n + (i + 1) % n], vs[(j + 1) * n + i]]
            u0, u1, v0, v1 = i % 4 / 4, (i % 4 + 1) / 4, 1 - j / m, 1 - (j + 1) / m
            mid = sum(q, V()) / 4
            axis = P(c.x, c.y, mid.z)
            faces(g, q, [(0, 1, 2, 3)], [[strip(k, s, u0, v0), strip(k, s, u1, v0), strip(k, s, u1, v1), strip(k, s, u0, v1)]], axis if not inside else mid + (mid - axis) * 2)


def plate(g, c, r=.15):
    band(g, c, [(r * .6, 0), (r, .02)], WARE, 1, 12)
    disc(g, c, [(r, .021), (r * .68, .010), (r * .3, .010)], PLATE, 12)
    return c + Z * .011


def bread_slice(g, c, a, r=.055):
    """Fatia de pao deitada, meio apoiada."""
    band(g, c, [(r, 0), (r, .022)], SIDES, 0, 8, sy=.8)
    disc(g, c, [(r, .022), (r * .5, .023)], CRUMB, 8, sy=.8)


def burger(g, c, r=.1):
    band(g, c, [(r * .86, 0), (r, .012), (r, .040)], SIDES, 0)
    band(g, c, [(r * .96, .036), (r * 1.09, .050), (r * 1.09, .068), (r, .078)], SIDES, 1)
    # queijo: quadrado com as pontas caidas
    ring = []
    for i in range(8):
        t = math.pi / 4 * i + .3
        ring.append(c + P(math.cos(t), math.sin(t), 0) * r * (1.38 if i % 2 == 0 else 1.04) + Z * (.052 if i % 2 == 0 else .081))
    top = c + Z * .083
    faces(g, ring + [top], [(i, (i + 1) % 8, 8) for i in range(8)], [[strip(SIDES, 3, .1, .9), strip(SIDES, 3, .6, .9), strip(SIDES, 3, .35, .2)]] * 8, c - Z)
    band(g, c, [(r * 1.0, .080), (r * 1.03, .087), (r * 1.0, .096)], SIDES, 2)
    disc(g, c, [(r * 1.24, .094), (r * .9, .104), (r * .4, .105)], LETTUCE, 14, wave=.008)
    disc(g, c, [(r * .98, .100), (r * 1.06, .118), (r * 1.0, .146), (r * .76, .176), (r * .36, .192)], BUN, 9)


def fries(g, c, a=0, n=7):
    """Montinho de batata frita."""
    for i in range(n):
        t = a + (i * 2.4) % 1.5 - .7
        d = P(math.cos(t), math.sin(t), 0)
        q = c + P(((i * 7) % 5 - 2) * .012, ((i * 3) % 5 - 2) * .015, .012 + .014 * (i // 3))
        sd = d.cross(Z) * .0095
        up = Z * .0095
        A, D = q - d * .045, q + d * .045 + Z * .008 * (i % 2)
        vs = [A - sd - up, A + sd - up, A + sd + up, A - sd + up, D - sd - up, D + sd - up, D + sd + up, D - sd + up]
        side = [strip(SLICES, 0, .1, 0), strip(SLICES, 0, .1, 1), strip(SLICES, 0, .6, 1), strip(SLICES, 0, .6, 0)]
        fs = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        faces(g, vs, fs, [side] * 6, (A + D) / 2)


def loaf(g, c, a=0, r=.15):
    disc(g, c, [(r * .92, 0), (r, .035), (r * .9, .075), (r * .62, .105), (r * .28, .115)], LOAF, 10, 1, .68, a)


def pie(g, c, r=.16):
    band(g, c, [(r * .74, 0), (r * .92, .045)], WARE, 2, 12)
    band(g, c, [(r * .92, .040), (r * 1.06, .050), (r * 1.04, .068)], WARE, 0, 12)
    disc(g, c, [(r * 1.04, .068), (r * .84, .064), (r * .5, .082), (r * .2, .086)], PIE, 12)


def stew(g, c, r=.13):
    band(g, c, [(r * .5, 0), (r * .86, .035), (r, .085)], WARE, 2, 10)
    band(g, c, [(r * .90, .066), (r * .95, .086)], WARE, 2, 10, inside=True)
    faces(g, [c + P(q * math.cos(2 * math.pi * (i + .5) / 10), q * math.sin(2 * math.pi * (i + .5) / 10), .086) for q in (r, r * .94) for i in range(10)],
          [(i, (i + 1) % 10, 10 + (i + 1) % 10, 10 + i) for i in range(10)], [[strip(WARE, 2, .1, .1), strip(WARE, 2, .3, .1), strip(WARE, 2, .3, .3), strip(WARE, 2, .1, .3)]] * 10, c - Z)
    disc(g, c, [(r * .93, .070), (r * .5, .076), (r * .2, .078)], STEW, 10)
    for i, s in ((0, 2), (1, 2), (2, 0)):      # pedacos que passam do caldo
        t = 1.1 + i * 2.2
        band(g, c + P(.05 * math.cos(t), .05 * math.sin(t), .07), [(.024, 0), (.022, .016), (.004, .02)], SLICES, s, 6)


def taco(g, c, a=0, L=.125, lean=.95):
    """Meia-lua dobrada, deitada de lado (lean), com o recheio saindo pela borda."""
    d, s = P(math.cos(a), math.sin(a), 0), P(-math.sin(a), math.cos(a), 0)
    s, up = s * math.cos(lean) + Z * math.sin(lean), Z * math.cos(lean) - s * math.sin(lean)
    c = c + Z * .022
    n, h = 8, .135
    arc = [(-math.cos(math.pi * i / n), math.sin(math.pi * i / n)) for i in range(n + 1)]
    open_ = lambda z: .016 + .030 * z
    at_ = lambda x, z, y: c + d * x * L + up * (z * h + .004) + s * y
    for q in (-1, 1):
        faces(g, [at_(x, z, q * open_(z)) for x, z in arc], [tuple(range(n + 1))], [[spot(TACO, .5 + .48 * x, .97 - .93 * z) for x, z in arc]], at_(0, .4, -q))
    vs, st = [], []
    for i, (x, z) in enumerate(arc):
        w = open_(z)
        lift = .030 * math.sin(math.pi * i / n) + (.010 if i % 2 else 0)
        nx, nz = x / L, z / h
        k = math.hypot(nx, nz)
        for y, o in ((-w * .98, -.004), (-w * 1.15, lift * .6), (0, lift), (w * 1.15, lift * .6), (w * .98, -.004)):
            vs.append(at_(x, z, y) + (d * nx + up * nz) / k * o)
            st.append(spot(FILLING, i / n, .5 + y / .28))
    fs = [(i * 5 + j, i * 5 + j + 1, (i + 1) * 5 + j + 1, (i + 1) * 5 + j) for i in range(n) for j in range(4)]
    faces(g, vs, fs, [[st[i] for i in f] for f in fs], at_(0, .2, 0))


def cheese(g, c, a=0, r=.17):
    """Fatia de queijo com a casca vermelha."""
    e = [P(0, 0, 0), P(r * math.cos(a - .45), r * math.sin(a - .45), 0), P(r * math.cos(a), r * math.sin(a), 0) * 1.06, P(r * math.cos(a + .45), r * math.sin(a + .45), 0)]
    h = .085
    vs = [c + p for p in e] + [c + p + Z * h for p in e]
    cut = [spot(CHEESE, 0, .78), spot(CHEESE, 1, .78), spot(CHEESE, 1, .1), spot(CHEESE, 0, .1)]
    rind = [spot(CHEESE, 0, 1), spot(CHEESE, .5, 1), spot(CHEESE, .5, .84), spot(CHEESE, 0, .84)]
    faces(g, vs, [(0, 1, 5, 4), (0, 3, 7, 4), (1, 2, 6, 5), (2, 3, 7, 6), (4, 5, 6, 7)],
          [cut, cut, rind, rind, [spot(CHEESE, .5, .75), spot(CHEESE, 0, .1), spot(CHEESE, .5, 0), spot(CHEESE, 1, .1)]], c + (e[2] * .6) + Z * h / 2)


def baked_fish(g, c, a=0, L=.13):
    """Peixe assado deitado no prato, com rodela de limao."""
    disc(g, c, [(L, 0), (L * .96, .016), (L * .6, .036), (L * .25, .042)], FISH, 10, 1, .42, a)
    d, s = P(math.cos(a), math.sin(a), 0), P(-math.sin(a), math.cos(a), 0)
    q = c - d * L * .9 + Z * .012
    faces(g, [q + s * .012, q - s * .012, q - d * .055 - s * .045 + Z * .006, q - d * .035 + Z * .004, q - d * .055 + s * .045 + Z * .006], [(0, 1, 2, 3, 4)],
          [[spot(FISH, .1, .45), spot(FISH, .1, .55), spot(FISH, 0, .8), spot(FISH, .04, .5), spot(FISH, 0, .2)]], q - Z)
    lemon = c + d * .02 + s * .085
    band(g, lemon, [(.026, 0), (.026, .014), (.004, .015)], SLICES, 1, 8)


def rolls(g, c, r=.062, spots=((-.055, -.035), (.062, -.03), (.0, .066))):
    """Roscas de canela."""
    for x, y in spots:
        q = c + P(x, y, 0)
        band(g, q, [(r * .92, 0), (r, .03), (r * .94, .045)], SIDES, 0, 8)
        disc(g, q, [(r * .94, .045), (r * .7, .056), (r * .3, .056)], ROLL, 8)


def bun_basket(g, c, r=.2):
    """Cesto de bambu com paezinhos no vapor."""
    band(g, c, [(r * .94, 0), (r, .045), (r * .99, .09)], WARE, 3, 8)
    band(g, c, [(r * .90, .03), (r * .92, .09)], WARE, 3, 8, inside=True)
    for i in range(8):
        t = [2 * math.pi * (i + j + .5) / 8 for j in (0, 1)]
        q = [c + P(k * math.cos(b), k * math.sin(b), .09) for k, b in ((r * .99, t[0]), (r * .99, t[1]), (r * .92, t[1]), (r * .92, t[0]))]
        faces(g, q, [(0, 1, 2, 3)], [[strip(WARE, 3, 0, .1), strip(WARE, 3, .5, .1), strip(WARE, 3, .5, .3), strip(WARE, 3, 0, .3)]], c - Z)
    disc(g, c, [(r * .91, .045), (r * .4, .045)], CRUMB, 8)
    for i in range(3):
        t = i * 2.094 + .4
        q = c + P(.088 * math.cos(t), .088 * math.sin(t), .044)
        disc(g, q, [(.074, 0), (.086, .028), (.072, .062), (.036, .084), (.012, .088)], STEAMED, 9, a=i * 1.3)
