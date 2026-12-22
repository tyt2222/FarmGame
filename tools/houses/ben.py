"""Ben Hale, o construtor naval: casa estreita com a proa de um barco em cima da porta e, do lado, a oficina aberta (o L).
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""

G0 = -.45   # chao em volta da casa (base, em houses.gd)
WB = -.36   # onde comecam as tabuas da oficina, em cima da pedra


def wz(y):
    """Altura do telhado da oficina: cumeeira de lado (ao longo de X), encostada no corpo da casa."""
    _, y0, y1, eave, ridge = WING
    return ridge + .13 - (ridge - eave) / ((y1 - y0) / 2) * abs(y - (y0 + y1) / 2)


def bow(g, o):
    """Metade da frente de um barco saindo da parede em cima da porta: tabuas do casco, borda branca e a roda de proa,
    apoiada num suporte de madeira preso na parede."""
    reach = 1.42
    def at_(t, f, sx, out=0.0):   # t: da parede (0) a ponta (1); f: da quilha (0) a borda (1)
        w = .96 * (1 - t ** 2.1) + .03
        low, top = 2.28 + .55 * t ** 2.4, 3.1 + .36 * t * t
        return P(sx * (w * math.sin(f * math.pi / 2) ** .8 + out), Y0 - .02 - reach * t, low + (top - low) * f ** 1.25 - out * (1 - f) * .8)
    ts = [0, .2, .4, .6, .78, .92, 1]
    n = 5
    for sx in (-1, 1):
        for k in range(n):
            f0, f1 = k / n, (k + 1) / n + (.05 if k < n - 1 else 0)
            lift = .012 * (n - k)   # cada tabua um degrau para fora da de cima, como casco trincado
            ends = ts[:-1] + [1 - .012 * k - (.005 if sx > 0 else 0)]   # as pontas acabam dentro da roda de proa, cada uma num plano
            rings = [[at_(t, f0, sx, lift + .03), at_(t, f1, sx, lift + .03), at_(t, f1, sx, lift - .015), at_(t, f0, sx, lift - .015)] for t in ends]
            o.loft(rings, (4, 4, 0, 0, 5)[k])   # fundo vermelho, casco branco e faixa azul
        o.beam([at_(t, 1, sx, .02) + Z * .02 for t in ts], (.1, .06), 0, up=Z)
    for t0, t1 in zip(ts[:-2], ts[1:-1]):   # conves, um pouco abaixo da borda
        a, b = at_(t0, .84, 1), at_(t1, .84, 1)
        g.loft([[P(-a.x, a.y, a.z - .03), P(a.x, a.y, a.z - .03), P(a.x, a.y, a.z), P(-a.x, a.y, a.z)],
                [P(-b.x, b.y + .004, b.z - .03), P(b.x, b.y + .004, b.z - .03), P(b.x, b.y + .004, b.z), P(-b.x, b.y + .004, b.z)]], 1)
    g.beam([at_(t, 0, 0) - Z * .05 for t in ts[:-1]] + [P(0, Y0 - .02 - reach, 3.05), P(0, Y0 - .1 - reach, 3.62)], (.13, .13), 3, up=X)
    # suporte: em cada lado da porta uma tabua na parede, um braco deitado e a escora; a travessa segura o casco
    yc, zc = Y0 - .72, 2.24
    g.beam([P(-.86, yc, zc), P(.86, yc, zc)], (.13, .13), 3, up=Y)
    for sx in (-1, 1):
        x = sx * .72
        g.beam([P(x, Y0 - .085, 1.42), P(x, Y0 - .085, 2.42)], (.15, .07), 3, up=Y)
        g.beam([P(x, Y0 - .07, zc - .006), P(x, yc - .02, zc - .006)], (.1, .1), 3, up=Z)
        g.beam([P(x, Y0 - .09, 1.6), P(x, yc + .02, zc - .03)], (.085, .085), 3, up=X)


def rails(g):
    """Guarda-corpo de tabuas largas entre esteios, aberto na escada."""
    e = W - .06
    for x, y in ((-e, .06), (-.92, .06), (.92, .06), (e, .06), (-e, Y0 - .12), (e, Y0 - .12)):
        g.beam([P(x, y, 0), P(x, y, .97)], (.11, .11), 3, up=X)
        g.beam([P(x, y, .97), P(x, y, 1.01)], (.15, .15), 1, up=X)
    for j, (a, b, up) in enumerate(((P(-e, .06, 0), P(-.92, .06, 0), Y), (P(.92, .06, 0), P(e, .06, 0), Y),
                                    (P(-e, .06, 0), P(-e, Y0 - .12, 0), X), (P(e, .06, 0), P(e, Y0 - .12, 0), X))):
        for k, z in enumerate((.2, .45, .7)):
            z -= .006 * (j > 1)
            g.beam([a + Z * z, b + Z * z], (.19, .045), (2, 4, 5)[(k + j) % 3], up=up)


def workshop(m, rnd):
    """Oficina: telhado proprio mais baixo, parede no fundo e na ponta, frente aberta com esteios."""
    g, rf, trim, st = m["estrutura"], m["telhado"], m["beiral"], m["pedra"]
    x2, y0, y1, eave_, ridge_ = WING
    yc, slope = (y0 + y1) / 2, (ridge_ - eave_) / ((y1 - y0) / 2)
    stones(st, rnd, P(x2 + .16, y1, 0), P(W + .02, y1, 0), Y, z1=WB - .004)
    stones(st, rnd, P(x2, y0 - .06, 0), P(x2, y1 + .16, 0), X, z1=WB - .004)
    T.wall(m["paredes"], rnd, P(x2, y1, WB), P(W, y1, WB), Y, lambda _: wz(y1) - WB - .02)
    half = lambda z: (ridge_ + .13 - z - WB) / slope
    boards(m["oitao"], rnd, P(x2, 0, WB), Y, X, lambda z: max(y0, yc - half(z)), lambda z: min(y1, yc + half(z)), 0, 9)
    g.beam([P(x2 + .07, y1 + .0075, WB - .02), P(x2 + .07, y1 + .0075, wz(y1) - .16)], (.155, .03), 3, up=X)   # mata-juntas da quina
    g.beam([P(x2 - .0075, y1 + .07, WB - .02), P(x2 - .0075, y1 + .07, wz(y1) - .16)], (.125, .03), 3, up=Y)
    top = wz(y0) - .13
    for x in (W + .13, x2 - .03):
        g.beam([P(x, y0, G0 - .4), P(x, y0, top - .1)], (.16, .16), 3, up=X)
    g.beam([P(W + .13, y0, top - .55), P(W + .6, y0, top - .12)], (.08, .08), 3, up=Y)   # maos-francesas da viga
    g.beam([P(x2 - .03, y0, top - .55), P(x2 - .5, y0, top - .12)], (.08, .08), 3, up=Y)
    g.beam([P(W + .05, y0, top - .05), P(x2 + .1, y0, top - .05)], (.17, .17), 3, up=Y)
    for i in range(4):   # caibros
        x = W + .3 + (x2 - W - .45) * i / 3
        g.beam([P(x, y0 - .22, wz(y0 - .22) - .13), P(x, yc, wz(yc) - .13), P(x, y1 - .03, wz(y1 - .03) - .13)], (.09, .07), 3, up=X)
    # a beirada fica na altura da beirada da casa: os dois telhados se encontram em duas linhas retas (os rincoes)
    hit = lambda z: (RIDGE + .14 - z) / SLOPE   # x onde o telhado da casa chega a altura z
    ridge = P(0, yc, ridge_ + .14)
    x0, x1 = hit(ridge.z) - .1, x2 + .35
    ends = []
    for s in (-1, 1):
        e = yc + s * ((y1 - y0) / 2 + .3)
        eave = P(0, e, wz(e) + .01)
        up_slope = (ridge - eave).normalized()
        nrm = V((0, s * abs(up_slope.z), abs(up_slope.y))).normalized()
        shingles(rf, rnd, eave, up_slope, nrm, (ridge - eave).length, axis=X, span=(x0, x1), cross=s > 0)
        trim.beam([eave - up_slope * .025 + nrm * .07 + X * (hit(eave.z) + .062), eave - up_slope * .025 + nrm * .07 + X * x1], (.05, .22), 0, up=nrm)
        rf.tube([P(hit(ridge.z), yc, ridge.z + .09), P(hit(eave.z) - .02, e + s * .02, eave.z + .08)], .065, ROOF[0], n=8)   # rincao
        ends.append((eave + nrm * .07 - up_slope * .058, abs(nrm.z)))
    (a, cos), (b, _) = ends
    xx = X * (x1 + .022)
    trim.beam([a + xx, ridge + Z * (.07 / cos) + xx, b + xx], [(.22, .05), (.22 / cos, .05), (.22, .05)], 0, up=X)
    rf.tube([ridge + Z * .09 + X * (x0 + .02), ridge + Z * .09 + X * (x1 + .03)], .095, ROOF[0], n=8)


def skiff(g, c, size=1.0, planks=2):
    """Barquinho por acabar, com a proa para a frente da oficina (-Y): quilha, cavernas a mostra e so as primeiras tabuas."""
    L = .95 * size
    def at_(t, f, sx):
        w = .36 * size * (1 - abs(t) ** 2.4 * (1 if t > 0 else .45))
        low = .16 * size * max(0, t) ** 3
        return c + P(sx * w * math.sin(f * math.pi / 2), -t * L, low + (.36 + .1 * t * t) * size * f ** 1.6)
    ts = [-.9, -.6, -.3, 0, .3, .6, .82, .97]
    g.beam([at_(t, 0, 0) - Z * .03 * size for t in ts] + [c + P(0, -L * 1.06, .5 * size)], (.07 * size, .06 * size), 3, up=X)
    for t in ts[:-1]:
        for sx in (-1, 1):
            g.beam([at_(t, f, sx) for f in (.04, .35, .7, 1)], (.045 * size, .035 * size), 1, up=Y)
    for sx in (-1, 1):
        for k in range(planks):
            f0, f1 = .08 + k * .24, .08 + (k + 1) * .24 - .015
            out = P(sx * .03 * size, 0, -.012 * size)
            g.loft([[at_(t, f0, sx) + out, at_(t, f1, sx) + out, at_(t, f1, sx) + out * .3, at_(t, f0, sx) + out * .3] for t in ts], (4, 2)[k % 2])
        g.beam([at_(t, 1, sx) for t in ts], (.05 * size, .04 * size), 4, up=Z)


def paddle(o, a, d, side, n, length=2.1, row=5):
    """Remo: cabo de madeira e pa pintada na ponta. a: ponta do cabo; d: direcao; n: para onde a pa olha."""
    o.tube([a, a + d * (length - .4)], .026, 3, n=6)
    k = a + d * (length - .5)
    o.beam([k, k + d * .12, k + d * .5], [(.05, .034), (.16, .03), (.14, .02)], row, up=n)


def ben_things(g, o, rnd):
    x2, y0, y1, _, _ = WING
    # bancada no fundo da oficina
    bx0, bx1, by, top = W + .3, x2 - .2, y1 - .38, G0 + .86
    for x in (bx0 + .08, bx1 - .08):
        for dy in (-.22, .22):
            g.beam([P(x, by + dy, G0 - .05), P(x, by + dy, top - .04)], (.09, .09), 3, up=X)
    g.beam([P(bx0 + .1, by, G0 + .25), P(bx1 - .1, by, G0 + .25)], (.4, .04), 2, up=Z)
    for k in range(3):
        g.beam([P(bx0, by - .2 + k * .2, top), P(bx1, by - .2 + k * .2, top)], (.192, .07), (1, 4, 5)[k], up=Z)
    t = top + .035
    q = P(bx0 + .25, by - .05, t)    # plaina
    o.beam([q, q + X * .3], (.09, .08), 3, up=Z)
    o.beam([q + P(.1, 0, .07), q + P(.05, 0, .17)], (.05, .03), 2, up=X)
    q = P(bx1 - .3, by - .1, t)      # latas de tinta
    for dx, row in ((0, 5), (.17, 0)):
        o.tube([q + X * dx - Z * .03, q + X * dx + Z * .13], .065, 1, n=10)
        o.tube([q + X * dx + Z * .13, q + X * dx + Z * .136], .054, row, n=10)
    q = P(bx0 + .85, by - .33, top - .02)   # morsa na beira
    o.beam([q + P(-.08, 0, 0), q + P(.08, 0, 0)], (.16, .05), 2, up=Y)
    o.tube([q - Y * .02, q - Y * .14], .016, 1, n=6)
    o.tube([q + P(-.09, -.13, 0), q + P(.09, -.13, 0)], .012, 1, n=5)
    # ferramentas na parede do fundo: serrote, martelo e esquadro num sarrafo
    wall = y1 - .02
    g.beam([P(bx0 + .1, wall, 1.18), P(bx1 - .1, wall, 1.18)], (.08, .05), 3, up=Y)
    f = wall - .045
    o.beam([P(bx0 + .3, f, 1.12), P(bx0 + .72, f, .98)], [(.17, .012), (.07, .012)], 1, up=Y)
    o.beam([P(bx0 + .2, f, 1.15), P(bx0 + .31, f, 1.115)], (.15, .035), 4, up=Y)
    o.beam([P(bx0 + 1.02, f, .85), P(bx0 + 1.02, f, 1.2)], (.035, .03), 3, up=Y)
    o.beam([P(bx0 + .93, f, 1.17), P(bx0 + 1.12, f, 1.17)], (.07, .06), 2, up=Y)
    o.beam([P(bx0 + 1.35, f, .86), P(bx0 + 1.35, f, 1.2)], (.045, .014), 1, up=Y)
    o.beam([P(bx0 + 1.33, f - .004, .88), P(bx0 + 1.6, f - .004, .88)], (.045, .014), 1, up=Y)
    # o barquinho nos cavaletes, na frente da bancada
    c = P((W + x2) / 2 + .05, y0 + 1.2, G0)
    for s in (-1, 1):
        y = c.y + s * .5
        g.beam([P(c.x - .36, y, G0 + .42), P(c.x + .36, y, G0 + .42)], (.09, .08), 3, up=Z)
        for a in (-1, 1):
            g.beam([P(c.x + a * .27, y - .13, G0 - .04), P(c.x + a * .25, y, G0 + .41)], (.05, .05), 3, up=X)
            g.beam([P(c.x + a * .27, y + .13, G0 - .04), P(c.x + a * .25, y + .008, G0 + .404)], (.05, .05), 3, up=X)
    skiff(g, c + Z * .52)
    for k in range(6):   # cavacos enrolados embaixo do barco
        a = P(c.x - .3 + .6 * rnd.random(), c.y - .75 + k * .27, G0 + .035)
        d = P(math.cos(k * 1.9), math.sin(k * 1.9), 0)
        side = d.cross(Z)
        o.beam([a + side * (r * math.cos(u)) + Z * (r * math.sin(u)) for u, r in ((j * .9, .04 - .003 * j) for j in range(8))], (.05, .006), 3, up=d)
    # parede da ponta, virada para o pier: dois remos cruzados e a boia
    x, cy, cz_ = x2 + .1, (y0 + y1) / 2, 1.1
    for s in (-1, 1):
        d = P(0, s * .74, .67).normalized()
        paddle(o, P(x + (.045 if s > 0 else 0), cy, cz_) - d * 1.12, d, None, X, 2.2, 5 if s > 0 else 4)
    ring = [P(x + .1, cy + .27 * math.cos(k * math.pi / 8), cz_ + .27 * math.sin(k * math.pi / 8)) for k in range(16)]
    o.tube(ring, .07, 0, n=8, closed=True)
    for k in range(4):
        i = 2 + 4 * k
        a = ring[i]
        d = (ring[(i + 1) % 16] - ring[i - 1]).normalized()
        o.tube([a - d * .06, a + d * .06], .079, 4, n=8)
    # madeira empilhada do outro lado da casa
    sx = -W - .5
    for y in (2.2, 4.2):
        g.beam([P(sx - .32, y, G0 + .04), P(sx + .3, y, G0 + .04)], (.12, .12), 3, up=Z)
    for k in range(4):
        for i in range(3 if k < 3 else 2):
            e = rnd.uniform(-.12, .12)
            p = P(sx - .2 + i * .2 + (.1 if k == 3 else 0), 0, G0 + .14 + k * .085)
            g.beam([p + Y * (1.85 + e), p + Y * (4.6 + e)], (.185, .075), rnd.choice((1, 4, 5, 2)), up=Z)
    # varanda: ancora encostada na parede e um rolo de corda
    a = P(-1.15, Y0 - .16, .04)
    o.tube([a + Z * .08, a + P(0, .06, .8)], .028, 2, n=7)
    o.tube([a + P(-.17, .05, .68), a + P(.17, .05, .68)], .022, 2, n=6)
    o.tube([a + P(-.27, .01, .24), a + P(-.18, .005, .1), a + P(0, 0, .04), a + P(.18, .005, .1), a + P(.27, .01, .24)], [.012, .03, .038, .03, .012], 2, n=7)
    o.tube([a + P(.06 * math.cos(k * math.pi / 4), .065, .86 + .06 * math.sin(k * math.pi / 4)) for k in range(8)], .014, 2, n=5, closed=True)
    o.coil(P(1.35, .55, .1), Z, .17, .028, 4, .05, n=10)


def ben_dress(o, rnd):
    x2, y0, _, _, _ = WING
    climb(o, rnd, P(x2 - .03, y0, G0 + .02), P(x2 - .03, y0, wz(y0) - .4), r=.11, turns=2.0)
    pot(o, rnd, P(-1.5, .35, 0), plant="folhas")
    lantern(o, P(0, Y0 - 1.4, 2.76), .08)


def plan(cl, c, along_, n, w=.36, h=.27):
    """Desenho de barco preso na parede: papel azul com o casco em branco."""
    inner_flat(cl, c, along_, n, w + .03, -h - .03, h + .03, .008, 0)
    inner_flat(cl, c, along_, n, w, -h, h, .014, 5)
    at_ = lambda a, b: c + n * .02 + along_ * a * w + Z * b * h
    for path in ([(-.75, .1), (-.6, -.45), (0, -.6), (.5, -.5), (.82, .25)], [(-.75, .1), (0, .0), (.82, .25)], [(0, 0), (0, .8)], [(.04, .75), (.5, .15)]):
        cl.tube([at_(*p) for p in path], .008, 0, n=4)


def chair(fu, c, f):
    side = f.cross(Z)
    for a in (-1, 1):
        for b in (-1, 1):
            fu.beam([c + side * a * .17 + f * b * .17, c + side * a * .17 + f * b * .17 + Z * .43], (.05, .05), 3, up=X)
        fu.beam([c - f * .2 + side * a * .17 + Z * .45, c - f * .2 + side * a * .17 + Z * .72], (.034, .034), 3, up=X)
    fu.beam([c - side * .22 + Z * .445, c + side * .22 + Z * .445], (.44, .05), 1, up=Z)
    fu.beam([c - f * .2 - side * .2 + Z * .8, c - f * .2 + side * .2 + Z * .8], (.18, .04), 3, up=f)


def ben_inside(rnd):
    """Dentro do Ben: a bancada com o barco em miniatura e os desenhos na esquerda, mesa no meio, cama e fogareiro no fundo."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(-.2, .38)], 4.6, 1.5)
    # bancada na parede da esquerda
    bx, b0, b1 = -RW + .4, .8, 2.9
    for y in (b0 + .1, b1 - .1):
        for dx in (-.24, .24):
            fu.beam([P(bx + dx, y, 0), P(bx + dx, y, .8)], (.09, .09), 3, up=X)
    fu.beam([P(bx, b0 + .1, .25), P(bx, b1 - .1, .25)], (.5, .04), 2, up=Z)
    for k in range(3):
        fu.beam([P(bx - .23 + k * .23, b0, .84), P(bx - .23 + k * .23, b1, .84)], (.222, .07), (1, 4, 5)[k], up=Z)
    # miniatura no berco: casco azul, conves, mastro e velas
    c = P(bx, 1.95, 1.02)
    for s in (-1, 1):
        fu.beam([c + P(-.12, s * .2, -.12), c + P(.12, s * .2, -.12)], (.1, .05), 3, up=Y)
    ts = (-1, -.75, -.35, .1, .5, .8, 1)
    wide = lambda t: .13 * (1 - max(0, t) ** 2.2 - .3 * max(0, -t) ** 2) + .008
    cl.loft([[c + P(0, t * .48, -.1 + .07 * max(0, t) ** 3), c + P(wide(t) * .8, t * .48, -.03), c + P(wide(t), t * .48, .07 + .05 * t * t),
              c + P(-wide(t), t * .48, .07 + .05 * t * t), c + P(-wide(t) * .8, t * .48, -.03)] for t in ts], 5)
    for s in (-1, 1):
        cl.beam([c + P(s * wide(t), t * .48, .08 + .05 * t * t) for t in ts], (.03, .024), 0, up=Z)
    cl.tube([c + P(0, .05, .06), c + P(0, .05, .72)], .012, 3, n=6)
    cl.tube([c + P(0, .02, .18), c + P(0, -.4, .2)], .009, 3, n=5)
    for path in ([(0, .69), (-.36, .22)], [(.1, .64), (.42, .16)]):   # vela grande e bujarrona: triangulos finos
        (y0, z0), (y1, z1) = path
        cl.loft([[c + P(-.006, y0, z0), c + P(.006, y0, z0), c + P(.006, y0 + .012, z0), c + P(-.006, y0 + .012, z0)],
                 [c + P(-.006, y1, z1), c + P(.006, y1, z1), c + P(.006, .02 if y1 < 0 else .1, z1 + .01), c + P(-.006, .02 if y1 < 0 else .1, z1 + .01)]], 0)
    q = P(bx + .05, 1.15, .875)     # caneca com lapis e um rolo de papel
    cl.tube([q, q + Z * .11], .05, 4, n=9)
    for k in range(3):
        cl.tube([q + P(.015 * (k - 1), 0, .05), q + P(.04 * (k - 1), .02, .2)], .008, 3, n=4)
    cl.tube([P(bx - .12, 2.62, .915), P(bx + .22, 2.8, .915)], .038, 0, n=8)
    for y, z in ((1.35, 1.7), (2.55, 1.76)):
        plan(cl, P(-RW, y, z), Y, X)
    # banquinho da bancada
    s = P(bx + .72, 1.9, 0)
    for a in range(3):
        d = P(math.cos(a * 2.094), math.sin(a * 2.094), 0)
        fu.beam([s + d * .19, s + d * .1 + Z * .46], (.045, .045), 3, up=d.cross(Z))
    fu.tube([s + Z * .45, s + Z * .5], .19, 1, n=10)
    # mesa com um desenho aberto e duas cadeiras
    t = P(1.45, 2.55, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .34, sy * .5, 0), t + P(sx * .34, sy * .5, .72)], (.08, .08), 3, up=X)
    for k in range(4):
        fu.beam([t + P(-.345 + k * .23, -.62, .745), t + P(-.345 + k * .23, .62, .745)], (.222, .05), (0, 4, 1, 5)[k], up=Z)
    cl.beam([t + P(-.05, -.12, .777), t + P(-.05, .48, .777)], (.44, .008), 5, up=Z)
    hull = [(-.24, 0), (-.16, .09), (.05, .13), (.24, .0), (.05, -.13), (-.16, -.09)]
    cl.tube([t + P(-.05 + b, .18 + a, .784) for a, b in hull], .006, 0, n=4, closed=True)
    cl.tube([t + P(.2, -.4, .77), t + P(.2, -.4, .87)], .05, 0, n=9)
    chair(fu, t + P(-.72, 0, 0), X)
    chair(fu, t + P(.72, 0, 0), -X)
    # cama no canto do fundo, com tapete ao lado
    bed(fu, cl, -RW + .06, -RW + 1.25, RD - 2.05, RD - .06, 0, tex(m, "colcha_ben"))
    ch = P(-RW + .62, RD - 2.36, 0)      # bau no pe da cama
    fu.beam([ch, ch + Z * .4], (.8, .4), 3, up=Y)
    fu.beam([ch + Z * .4, ch + Z * .48], (.84, .44), 4, up=Y)
    for k, row in enumerate((5, 0, 5, 0, 5)):
        cl.beam([P(-.75 + k * .27, 3.65, .006), P(-.75 + k * .27, 4.75, .006)], (.27, .012), row, up=Z)
    # fogareiro no canto da direita
    st = P(RW - .55, RD - .5, 0)
    for a in (-1, 1):
        for b in (-1, 1):
            cl.beam([st + P(a * .22, b * .2, 0), st + P(a * .22, b * .2, .14)], (.05, .05), 2, up=X)
    cl.beam([st + Z * .13, st + Z * .66], (.6, .54), 2, up=Y)
    cl.beam([st + Z * .66, st + Z * .71], (.68, .62), 1, up=Y)
    cl.beam([st - Y * .275 + Z * .25, st - Y * .275 + Z * .5], (.32, .014), 4, up=Y)
    cl.tube([st + P(.05, .1, .7), st + P(.05, .1, RH + .2)], .075, 2, n=8)
    cl.tube([st + P(-.16, -.08, .71), st + P(-.16, -.08, .8), st + P(-.16, -.08, .88)], [.1, .11, .05], 5, n=10)   # chaleira
    # lenha ao lado
    for k in range(5):
        y = RD - .28
        x = RW - 1.35 + .17 * (k % 3) + .085 * (k // 3)
        fu.tube([P(x, y - .22, .08 + .145 * (k // 3)), P(x, y + .22, .08 + .145 * (k // 3))], .078, (3, 1)[k % 2], n=7)
    # meio casco na parede do fundo: maquete de estaleiro numa tabua
    h = P(1.25, RD, 1.62)
    fu.beam([h + P(-.55, -.02, 0), h + P(.55, -.02, 0)], (.36, .03), 3, up=Y)
    ts = (-1, -.7, -.3, .2, .6, .85, 1)
    deep = lambda t: .12 * (1 - max(0, t) ** 2.2 - .3 * max(0, -t) ** 2) + .006
    for k, row in enumerate((4, 0)):
        lo, hi = (-.1, .02) if k == 0 else (.02, .09)
        f0, f1 = (.35, .92) if k == 0 else (.92, 1)
        cl.loft([[h + P(t * .44, -.036, lo + (.06 * max(0, t) ** 3 if k == 0 else 0)), h + P(t * .44, -.036 - deep(t) * f0, lo + (.06 * max(0, t) ** 3 if k == 0 else 0)),
                  h + P(t * .44, -.036 - deep(t) * f1, hi), h + P(t * .44, -.036, hi)] for t in ts], row)
    # parede da direita: roda de leme e, embaixo, a estante de projetos enrolados
    w = P(RW - .05, 3.75, 1.75)
    ring = [w + P(0, math.cos(k * math.pi / 8), math.sin(k * math.pi / 8)) * .27 for k in range(16)]
    cl.tube(ring, .03, 3, n=6, closed=True)
    cl.tube([w + X * .03, w - X * .05], .07, 3, n=10)
    for k in range(4):
        d = P(0, math.cos(k * math.pi / 4), math.sin(k * math.pi / 4))
        cl.tube([w - d * .4, w + d * .4], .016, 3, n=6)
    r0, r1 = 3.2, 4.3
    for y in (r0, (r0 + r1) / 2, r1):
        fu.beam([P(RW - .24, y, 0), P(RW - .24, y, .98)], (.4, .04), 3, up=Y)
    for z in (.06, .5, .98):
        fu.beam([P(RW - .24, r0 - .04, z), P(RW - .24, r1 + .04, z)], (.42, .045), 1, up=Z)
    for i, y in enumerate((r0 + .27, r1 - .28)):
        for z in (.09, .53):
            for k in range(5):
                q = P(RW - .42, y - .15 + .15 * (k % 3) + .075 * (k // 3), z + .06 + .11 * (k // 3))
                cl.tube([q, q + X * .32], .056, (0, 5, 0, 0, 4)[(k + i) % 5], n=8)
    toy_boat(cl, P(RW - .24, 3.5, 1.05), Y, 1.6, 4)
    finish_room("ben", m)
