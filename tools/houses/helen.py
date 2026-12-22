"""Dra. Helen Moss, medica e biologa marinha: casa verde-agua de dois andares com telhado de quatro aguas, sacada em cima da
varanda e, do lado, o laboratorio de vidro com os aquarios. A agua e os peixes sao postos pelo jogo (Aquarium, chave tanks).
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""

LAB = (5.1, 1.75, 5.0, 2.6, 2.12)     # ate que x, de y a y, altura do vidro na casa e na ponta


def hip_roof(m, rnd, over=.45):
    """Telhado de quatro aguas: telhas em fileiras cortadas nos espigoes, rolos por cima deles e na cumeeira."""
    rf, trim = m["telhado"], m["beiral"]
    yc, hx, hy = (Y0 + Y1) / 2, W + over, (Y1 - Y0) / 2 + over
    slope = (RIDGE - EAVE) / hy
    ang = math.atan(slope)
    c = math.cos(ang)
    rect = lambda a, b, z: [P(-a, yc - b, z), P(a, yc - b, z), P(a, yc + b, z), P(-a, yc + b, z)]
    rf.loft([rect(hx - .03, hy - .03, EAVE - .01), rect(hx - hy + .02, .03, RIDGE - .03)], LINING)
    trim.loft([rect(hx - .02, hy - .02, EAVE - .05), rect(hx - .02, hy - .02, EAVE - .015)], 0)     # forro do beiral
    size = hy / c
    rows = math.ceil((size - .24) / .235) + 1
    step = (size - .24) / (rows - 1)
    for j, (out, along_, far, side) in enumerate(((-Y, X, hy, hx), (Y, -X, hy, hx), (X, Y, hx, hy), (-X, -Y, hx, hy))):
        up_slope = (Z * math.sin(ang) - out * c).normalized()
        nrm = (Z * c + out * math.sin(ang)).normalized()
        tilt = (nrm - up_slope * .2).normalized()
        eave = P(0, yc, EAVE) + out * far
        for k in range(rows):
            s = .14 + k * step
            half = side - s * c - .015
            p = eave + up_slope * s + nrm * (.028 + .004 * (k % 2))
            u = -half - (.15 if k % 2 else 0)
            while u < half - .01:
                w = rnd.uniform(.26, .34)
                u0, u1 = max(u, -half), min(u + w, half)
                if u1 - u0 > .05:
                    dz = nrm * rnd.uniform(-.004, .004)
                    rf.beam([p + dz + along_ * (u0 + .007), p + dz + along_ * (u1 - .007)], (.32, .05), ROOF[1] if rnd.random() < ROOF[2] else ROOF[0], up=tilt)
                u += w
        e = .005 * (j > 1)
        trim.beam([eave - Z * (.01 + e) + out * .012 - along_ * (side + .03), eave - Z * (.01 + e) + out * .012 + along_ * (side + .03)], (.17, .05), 0, up=out)
    for sx in (-1, 1):
        top = P(sx * (hx - hy), yc, RIDGE + .03)
        for sy in (-1, 1):
            foot = P(sx * (hx + .015), yc + sy * (hy + .015), EAVE + .035)
            rf.tube([foot, top], [.115, .125], ROOF[0], n=8)
    rf.tube([P(-(hx - hy) - .1, yc, RIDGE + .045), P(hx - hy + .1, yc, RIDGE + .045)], .135, ROOF[0], n=8)


def helen_body(m, rnd):
    wl, paint, g = m["paredes"], m["janela"], m["estrutura"]
    d0, d1, dz = DOOR
    keep = ROWS
    globals()["ROWS"] = (0,)
    hole = lambda w: (w[0] - w[1], w[0] + w[1], w[2], w[3])
    top = EAVE - .02
    boards(wl, rnd, P(0, Y0, 0), X, -Y, lambda z: -W, lambda z: W, 0, top, [(d0, d1, -1, dz)] + [hole(w) for w in WIN_FRONT + WIN_UP])
    boards(wl, rnd, P(0, Y1, 0), X, Y, lambda z: -W, lambda z: W, 0, top, [hole(w) for w in WIN_BACK])
    for sx, wins in ((-1, WIN_LEFT), (1, WIN_RIGHT)):
        boards(wl, rnd, P(sx * W, 0, 0), Y, X * sx, lambda z: Y0, lambda z: Y1, 0, top, [hole(w) for w in wins])
        for y, h, z0, z1 in wins:
            window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
        for yc, ny in ((Y0, -1), (Y1, 1)):    # quinas brancas
            paint.beam([P(sx * (W + .07), yc + ny * .0075, -.02), P(sx * (W + .07), yc + ny * .0075, EAVE - .055)], (.155, .03), 0, up=X)
            paint.beam([P(sx * (W - .0075), yc + ny * .07, -.02), P(sx * (W - .0075), yc + ny * .07, EAVE - .055)], (.125, .03), 0, up=Y)
        paint.beam([P(sx * (W + .067), Y0 + .08, 2.52), P(sx * (W + .067), Y1 - .08, 2.52)], (.16, .05), 0, up=X)    # faixa entre os andares
    globals()["ROWS"] = keep
    paint.beam([P(-W + .07, Y1 + .067, 2.52), P(W - .07, Y1 + .067, 2.52)], (.16, .05), 0, up=Y)
    for x, h, z0, z1 in WIN_FRONT + WIN_UP:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    for x, h, z0, z1 in WIN_BACK:
        window(paint, P(x, Y1, 0), -X, Y, h, z0, z1)
    dark_inside(paint, Y0 + .09, Y1 - .09, W - .1, EAVE - .06)
    door(paint)


def helen_porch(m, rnd):
    """Varanda de colunas brancas com a sacada em cima."""
    paint, fl = m["janela"], m["piso"]
    e = W - .08
    for x in (-e, -.95, .95, e):
        paint.beam([P(x, .1, 0), P(x, .1, 2.36)], (.14, .14), 0, up=X)
        paint.beam([P(x, .1, 0), P(x, .1, .16)], (.2, .2), 0, up=X)
        paint.beam([P(x, .1, 2.2), P(x, .1, 2.34)], (.2, .2), 0, up=X)
        for s in (-1, 1):
            if abs(x + s * .3) < W:
                paint.beam([P(x, .1 + .008 * s, 2.0), P(x + s * .3, .1 + .008 * s, 2.33)], (.06, .06), 0, up=Y)
    paint.beam([P(-W - .06, .1, 2.42), P(W + .06, .1, 2.42)], (.18, .2), 0, up=Y)
    for sx in (-1, 1):
        paint.beam([P(sx * e, .2, 2.426), P(sx * e, Y0 - .02, 2.426)], (.17, .16), 0, up=X)
    paint.beam([P(0, -.06, 2.54), P(0, Y0 - .02, 2.54)], (2 * W + .3, .08), 0, up=Z)
    for k in range(6):
        y = -.03 + (Y0 - .02) * (k + .5) / 6
        fl.beam([P(-W - .1, y, 2.6), P(W + .1, y, 2.6)], ((Y0 - .02) / 6 - .012, .05), rnd.choice((0, 1, 2, 4)), up=Z)
    up = Z * 2.62
    f = .03
    balusters(paint, P(-e, f, 0) + up, P(e, f, 0) + up, Y)
    for sx in (-1, 1):
        balusters(paint, P(sx * e, f, 0) + up, P(sx * e, Y0 - .1, 0) + up, X, .006)
        balusters(paint, P(sx * e, .1, 0), P(sx * .95, .1, 0), Y)
        balusters(paint, P(sx * e, .1, 0), P(sx * e, Y0 - .1, 0), X, .006)
        for x, y, z in ((e, f, 2.62), (.9, f, 2.62), (e, Y0 - .12, 2.62), (e, Y0 - .12, 0)):
            q = P(sx * x, y, z)
            paint.beam([q, q + Z * .97], (.1, .1), 0, up=X)
            paint.beam([q + Z * .97, q + Z * 1.0], (.14, .14), 0, up=X)


def coral(o, c, s, row, rnd):
    """Coral de galhos: cada um se abre em dois."""
    n = rnd.randrange(3, 5)
    for k in range(n):
        a = 2 * math.pi * k / n + rnd.uniform(-.4, .4)
        d = P(math.cos(a) * .4, math.sin(a) * .4, 1).normalized()
        q = c + d * s * .55
        o.tube([c, q], [.022 * s / .2, .018 * s / .2], row, n=5)
        for t in (-1, 1):
            e = (d + P(-math.sin(a), math.cos(a), 0) * .55 * t).normalized()
            o.tube([q, q + e * s * .3, q + e * s * .46], [.017 * s / .2, .015 * s / .2, .006 * s / .2], row, n=5)


def tank(o, c, u, w, d, h, rnd):
    """Aquario: base, cantoneiras escuras, areia, pedra, corais e algas. c: embaixo, no meio; u: lado comprido."""
    v = Z.cross(u)
    o.beam([c - u * w / 2 + Z * .02, c + u * w / 2 + Z * .02], (d, .04), 2, up=Z)
    for a in (-1, 1):
        for b in (-1, 1):
            q = c + u * a * (w / 2 - .012) + v * b * (d / 2 - .012)
            o.beam([q + Z * .04, q + Z * (h - .02)], (.024, .024), 2, up=u)
        o.beam([c + v * a * (d / 2 - .014) - u * w / 2 + Z * (h - .01), c + v * a * (d / 2 - .014) + u * w / 2 + Z * (h - .01)], (.034, .04), 2, up=Z)
        o.beam([c + u * a * (w / 2 - .014) - v * (d / 2 - .034) + Z * (h - .014), c + u * a * (w / 2 - .014) + v * (d / 2 - .034) + Z * (h - .014)], (.034, .04), 2, up=Z)
    o.beam([c - u * (w / 2 - .035) + Z * .07, c + u * (w / 2 - .035) + Z * .07], (d - .07, .06), 3, up=Z)
    s = min(.26, h * .42)
    for k, (a, row) in enumerate(((-.3, 4), (.08, 3), (.33, 4))):
        coral(o, c + u * a * w + v * d * (.16, -.14, .12)[k] + Z * .1, s * (1, .7, .85)[k], row, rnd)
    q = c + u * w * -.08 + v * d * .1 + Z * .09
    o.tube([q, q + Z * s * .25, q + Z * s * .45], [s * .42, s * .34, s * .12], 1, n=7)
    for k in range(5):
        q = c + u * w * (.2 + .035 * k) + v * d * (.2 - .1 * (k % 3)) + Z * .09
        t = h * (.3 + .09 * (k % 3))
        o.beam([q, q + Z * t * .5 + u * .02, q + Z * t - u * .015], [(.03, .008), (.04, .008), (.008, .008)], 6, up=v)


def lab(m, rnd):
    """Laboratorio envidracado: mureta de tabua, caixilhos brancos, teto de vidro e os aquarios la dentro."""
    st, fl, paint, wl, g, o = m["pedra"], m["piso"], m["janela"], m["paredes"], m["estrutura"], m["objetos"]
    vd = m["vidro"] = S.Mesh()
    lx, ya, yb, za, zb = LAB
    zt = lambda x: za + (zb - za) * (x - W) / (lx - W)
    stones(st, rnd, P(W + .21, ya, 0), P(lx + .2, ya, 0), -Y)
    stones(st, rnd, P(lx + .04, ya - .16, 0), P(lx + .04, yb + .2, 0), X)
    stones(st, rnd, P(lx + .2, yb + .04, 0), P(W + .21, yb + .04, 0), Y)
    y = ya + .02
    while y < yb:
        w = min(rnd.uniform(.2, .26), yb + .01 - y)
        fl.beam([P(W + .1, y + w / 2, -.035), P(lx - .02, y + w / 2, -.035)], (w - .012, .07), rnd.choice((0, 1, 2, 4)))
        y += w
    runs = ((P(W + .1, ya, 0), P(lx, ya, 0), -Y, 4), (P(lx, ya, 0), P(lx, yb, 0), X, 5), (P(W + .1, yb, 0), P(lx, yb, 0), Y, 4))
    for j, (a, b, out, n) in enumerate(runs):
        e = .006 * (j == 1)
        for k in range(3):
            wl.beam([a + Z * (.1 + k * .2 - e), b + Z * (.1 + k * .2 - e)], (.195, .05 + .004 * (k % 2)), 0, up=out)
        paint.beam([a + out * .01 + Z * (.63 - e), b + out * .01 + Z * (.63 - e)], (.16, .06), 0, up=Z)
        mid = Z * (1.36 - e)
        paint.beam([a + mid, b + mid], (.05, .045), 0, up=out)
        for k in range(n + 1):
            q = a.lerp(b, k / n)
            if j == 1 and k in (0, n): continue
            t = (.05, .05) if 0 < k < n else (.11, .11)
            paint.beam([q + Z * .6, q + Z * (zt(q.x) - .05)], t, 0, up=X)
        d = (b - a).normalized()
        ha, hb = zt(a.x) - .06, zt(b.x) - .06
        vd.solid([a + Z * .66 + d * .03, b + Z * .66 - d * .03, b + Z * hb - d * .03, a + Z * ha + d * .03], [(0, 1, 2, 3)], [[(0, 0)] * 4])
    for j, (y, w) in enumerate(((ya, .1), (ya + (yb - ya) / 4, .05), ((ya + yb) / 2, .05), (yb - (yb - ya) / 4, .05), (yb, .1))):   # caibros
        paint.beam([P(W + .06, y, za - .01), P(lx + .12, y, zt(lx + .12) - .01)], (w, .07), 0, up=Z)
    paint.beam([P(lx, ya - .06, zb - .03), P(lx, yb + .06, zb - .03)], (.1, .1), 0, up=Z)
    paint.beam([P(W + .1, ya - .06, za + .01), P(W + .1, yb + .06, za + .01)], (.12, .1), 0, up=Z)
    x = (W + lx) / 2
    paint.beam([P(x, ya, zt(x) - .004), P(x, yb, zt(x) - .004)], (.05, .05), 0, up=Z)
    vd.solid([P(W + .1, ya, za + .012), P(lx + .1, ya, zt(lx + .1) + .012), P(lx + .1, yb, zt(lx + .1) + .012), P(W + .1, yb, za + .012)], [(0, 1, 2, 3)], [[(0, 0)] * 4])
    # mesa junto do vidro da frente, com dois aquarios, e o grande no fundo
    for x in (W + .4, lx - .3):
        for y in (ya + .22, ya + .72):
            g.beam([P(x, y, 0), P(x, y, .62)], (.09, .09), 3, up=X)
    g.beam([P(W + .24, ya + .47, .65), P(lx - .16, ya + .47, .65)], (.72, .06), 1, up=Z)
    tank(o, P(3.45, ya + .47, .68), X, 1.0, .5, .62, rnd)
    tank(o, P(4.5, ya + .47, .68), X, .74, .46, .5, rnd)
    for x in (3.15, 4.55):
        g.beam([P(x, yb - .74, .15), P(x, yb - .18, .15)], (.1, .3), 3, up=Z)
    g.beam([P(2.95, yb - .46, .33), P(4.75, yb - .46, .33)], (.7, .06), 1, up=Z)
    tank(o, P(3.85, yb - .46, .36), X, 1.7, .62, 1.0, rnd)


def cross_sign(o, c, n, s=1.0):
    """Placa branca com a cruz vermelha."""
    u = Z.cross(n)
    o.beam([c - u * .2 * s, c + u * .2 * s], (.4 * s, .03), 0, up=n)
    for a, b in ((u, Z), (Z, u)):
        o.beam([c + n * (.02 + .004 * (a is Z)) - a * .13 * s, c + n * (.02 + .004 * (a is Z)) + a * .13 * s], (.09 * s, .012), 4, up=n)


def shell(o, c, s, row, d=X):
    """Concha de caracol deitada."""
    for k in range(5):
        r = s * (.5 - .085 * k)
        o.tube([c + d * s * (-.3 + .2 * k) + Z * r, c + d * s * (-.1 + .2 * k) + Z * r * .82], [r, r * .8], row if k % 2 else 0, n=9)


def starfish(o, c, n, s, row):
    u = n.cross(X if abs(n.x) < .8 else Y).normalized()
    v = n.cross(u)
    for k in range(5):
        a = 2 * math.pi * k / 5 + .3
        d = u * math.cos(a) + v * math.sin(a)
        o.beam([c, c + d * s * .5, c + d * s], [(.5 * s, .22 * s), (.36 * s, .16 * s), (.08 * s, .05 * s)], row, up=n)


def helen_things(g, o, rnd):
    G = -.45
    c = P(0, -.02, 2.02)       # placa de medica pendurada na entrada
    for s in (-1, 1):
        o.tube([c + X * s * .15 + Z * .2, c + X * s * .15 + Z * .32], .009, 2, n=4)
    cross_sign(o, c, -Y)
    # cata-vento de peixe na cumeeira
    yc = (Y0 + Y1) / 2
    q = P(0, yc, RIDGE + .1)
    o.tube([q, q + Z * .95], [.03, .018], 2, n=6)
    for d in (X, Y):
        o.beam([q + Z * .5 - d * .22, q + Z * .5 + d * .22], (.028, .028), 2, up=Z)
    fish(o, q + Z * .98, (X - Y * .35).normalized(), (-Y - X * .35).normalized(), .85, 3, 3, .05)
    # conchas, estrela-do-mar e balde da mare baixa
    b = P(-1.6, -.62, G)
    o.tube([b, b + Z * .3], [.15, .2], 1, n=12)
    o.tube([b + Z * .27, b + Z * .285], .175, 5, n=12)
    o.tube([b + P(.2, 0, .28), b + P(.17, 0, .46), b + P(-.17, 0, .46), b + P(-.2, 0, .28)], .01, 2, n=4)
    starfish(o, b + P(.36, .02, .03), Z, .14, 4)
    shell(o, P(-1.05, -.7, G + .01), .28, 3)
    lantern(o, P(-.72, .75, 2.5), .1)


def helen_dress(o, rnd):
    for x, h, z0, z1 in WIN_FRONT:
        flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)
    pot(o, rnd, P(W - .42, .42, 2.63), .3, "folhagem")
    pot(o, rnd, P(-W + .42, .42, 2.63), .28)
    pot(o, rnd, P(LAB[0] - .4, 3.55, 0), .34, "folhagem")
    pot(o, rnd, P(1.25, -.35, -.45), .34)
    pot(o, rnd, P(-1.25, -.3, -.45), .3, "folhagem")


def bones(o, c, d, n, s, row=0):
    """Esqueleto de peixe chapado na parede: d para a cabeca, n para quem olha."""
    side = n.cross(d).normalized()
    q = lambda a, b: c + d * a * s + side * b * s
    o.tube([q(-.62, 0), q(.4, 0)], .016 * s, row, n=5)
    for k in range(9):
        a = -.4 + .085 * k
        r = .24 * math.sin(math.pi * (k + 1.2) / 10.5)
        for t in (-1, 1):
            o.tube([q(a, 0), q(a - .05, t * r * .6), q(a - .13, t * r)], [.011 * s, .009 * s, .004 * s], row, n=4)
    o.beam([q(.36, 0), q(.5, 0), q(.68, .0), q(.74, 0)], [(.2 * s, .03), (.3 * s, .04), (.14 * s, .035), (.03 * s, .02)], row, up=n)
    o.tube([q(.52, .05) + n * .02, q(.52, .05) + n * .026], .04 * s, 2, n=8)
    for t in (-1, 1):
        o.beam([q(-.6, 0), q(-.76, t * .18)], [(.04 * s, .015), (.03 * s, .012)], row, up=n)


def microscope(o, c, f):
    s = Z.cross(f)
    o.beam([c - f * .09 + Z * .015, c + f * .1 + Z * .015], (.15, .03), 2, up=Z)
    o.beam([c - f * .07 + Z * .03, c - f * .09 + Z * .17, c - f * .02 + Z * .27], [(.04, .04), (.045, .04), (.04, .04)], 2, up=s)
    o.beam([c - f * .03 + Z * .11, c + f * .09 + Z * .11], (.12, .016), 1, up=Z)
    o.tube([c + f * .045 + Z * .14, c + f * .03 + Z * .2, c - f * .02 + Z * .36], [.014, .025, .025], 3, n=8)
    o.tube([c - f * .02 + Z * .36, c - f * .032 + Z * .39], .032, 2, n=8)


def books(o, rnd, a, b, z, depth, up, rows=(4, 5, 6, 3, 0)):
    """Livros em pe de a ate b numa prateleira; up: para onde olham as lombadas."""
    d = (b - a).normalized()
    t, size = 0.0, (b - a).length
    while t < size - .05:
        w, h = rnd.uniform(.045, .08), rnd.uniform(.22, .32)
        q = a + d * (t + w / 2) + Z * z
        o.beam([q, q + Z * h], (w - .006, depth), rnd.choice(rows), up=up)
        t += w


def helen_inside(rnd):
    """O consultorio de um lado (mesa, maca, armario de remedios) e o laboratorio do outro (bancada, microscopio, aquario)."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(2.5, .36)], 2.95, 1.5)
    stair_up(m, rnd)
    # bancada do laboratorio na parede da direita
    x, y0, y1 = RW - .37, .45, 2.45
    for y in (y0 + .06, (y0 + y1) / 2, y1 - .06):
        for s in (-.26, .26):
            fu.beam([P(x + s, y, 0), P(x + s, y, .8)], (.08, .08), 3, up=X)
    fu.beam([P(x, y0 + .06, .25), P(x, y1 - .06, .25)], (.54, .04), 2, up=Z)
    cl.beam([P(x, y0 - .03, .83), P(x, y1 + .03, .83)], (.68, .06), 0, up=Z)
    t = .86
    microscope(cl, P(x - .05, 1.5, t), -X)
    cl.beam([P(x - .12, 1.95, t + .012), P(x - .12, 2.27, t + .012)], (.24, .02), 0, up=Z)       # caderno e lapis
    cl.tube([P(x - .1, 2.0, t + .03), P(x - .18, 2.2, t + .03)], .008, 3, n=5)
    for k, (row, h) in enumerate(((6, .15), (4, .2), (5, .12), (3, .17))):                          # frascos
        q = P(x + .1 - .1 * (k % 2), .58 + .15 * k, t)
        cl.tube([q, q + Z * h * .55, q + Z * h * .8, q + Z * h], [.055, .05, .02, .02], row, n=8)
        cl.tube([q + Z * h, q + Z * (h + .03)], .024, 3, n=6)
    q = P(x + .17, 2.2, t)       # luminaria
    cl.tube([q, q + Z * .02], .07, 2, n=9)
    cl.tube([q + Z * .02, q + Z * .3, q + P(-.12, 0, .4)], .012, 2, n=5)
    cl.tube([q + P(-.12, 0, .41), q + P(-.17, 0, .33)], [.03, .08], 3, n=9)
    for k, y in enumerate((.75, 1.15, 1.75, 2.15)):   # caixotes de amostras embaixo
        if k % 2 == 0: crate(fu, P(x, y + .2, .275), .42, .5, .26)
    stool(fu, P(x - .72, 1.5, 0))
    # aquario grande no movel, e em cima a prateleira de conchas
    x, y0, y1 = RW - .4, 2.95, 4.65
    fu.beam([P(x, y0, .28), P(x, y1, .28)], (.62, .5), 4, up=Z)
    fu.beam([P(x, y0 - .04, .56), P(x, y1 + .04, .56)], (.7, .06), 1, up=Z)
    for k in range(3):
        y = y0 + (y1 - y0) * (k + .5) / 3
        fu.beam([P(x - .32, y, .07), P(x - .32, y, .49)], (.5, .03), 3, up=X)
        cl.tube([P(x - .335, y + .17, .3), P(x - .37, y + .17, .3)], [.018, .026], 3, n=6)
    tank(cl, P(x, (y0 + y1) / 2, .59), Y, 1.6, .6, .8, rnd)
    fu.beam([P(RW - .13, y0, 1.72), P(RW - .13, y1, 1.72)], (.24, .04), 3, up=Z)
    for k, row in enumerate((3, 4, 3, 5)):
        shell(cl, P(RW - .14, y0 + .2 + .42 * k, 1.74), .24, row, Y)
    # mesa do consultorio, de frente para a porta, com a cadeira dela atras
    t = P(-1.75, 1.25, 0)
    for s in (-1, 1):
        fu.beam([t + P(s * .42, 0, 0), t + P(s * .42, 0, .73)], (.36, .5), 4, up=Y)
    fu.beam([t + P(-.68, 0, .76), t + P(.68, 0, .76)], (.62, .06), 1, up=Z)
    cl.beam([t + P(-.12, -.05, .797), t + P(.14, -.05, .797)], (.32, .014), 0, up=Z)
    cl.tube([t + P(.42, .1, .79), t + P(.42, .1, .9)], [.045, .055], 5, n=8)
    for k in range(3):
        cl.tube([t + P(.42, .1, .85), t + P(.4 + .03 * k, .06 + .04 * k, 1.02)], .008, (3, 4, 2)[k], n=4)
    books(cl, rnd, t + P(-.6, .12, 0), t + P(-.28, .12, 0), .79, .2, Y)
    chair(fu, t + P(0, -.62, 0), Y)
    stool(fu, t + P(.1, .72, 0))
    # maca com lencol e travesseiro, e a tabela de letras na parede
    x = -RW + .5
    y0, y1 = 2.55, 4.45
    for yy in (y0 + .1, y1 - .1):
        for s in (-.32, .32):
            fu.beam([P(x + s, yy, 0), P(x + s, yy, .5)], (.08, .08), 3, up=X)
    fu.beam([P(x, y0, .53), P(x, y1, .53)], (.78, .08), 1, up=Z)
    cl.beam([P(x, y0 + .03, .63), P(x, y1 - .03, .63)], (.72, .12), 0, up=Z)
    cl.beam([P(x, y0 + .15, .70), P(x, y0 + 1.1, .70)], (.76, .03), 6, up=Z)
    cl.beam([P(x - .24, y1 - .25, .73), P(x + .24, y1 - .25, .73)], (.28, .1), 0, up=Z)
    c = P(-RW + .02, 4.15, 1.55)
    cl.beam([c - Y * .3, c + Y * .3], (.84, .02), 0, up=X)
    for k, (n, w) in enumerate(((1, .15), (2, .1), (3, .075), (5, .045))):
        for i in range(n):
            q = c + X * .014 + Y * (i - (n - 1) / 2) * w * 1.45 + Z * (.27 - .19 * k)
            cl.beam([q - Z * w / 2, q + Z * w / 2], (w * .28, .008), 2, up=X)
            cl.beam([q + Z * w * .5 * (1 if (i + k) % 2 else -1) - Y * w * .4, q + Z * w * .5 * (1 if (i + k) % 2 else -1) + Y * w * .4], (w * .28, .0095), 2, up=X)
    # armario branco de remedios com a cruz, na parede da frente
    c = P(-RW + .36, .24, 0)
    cl.beam([c + Z * .05, c + Z * 1.7], (.66, .4), 0, up=Y)
    for s in (-1, 1):
        cl.beam([c + P(s * .162, .206, .12), c + P(s * .162, .206, 1.62)], (.31, .02), 1, up=Y)
        cl.tube([c + P(s * .04, .216, .85), c + P(s * .04, .25, .85)], [.014, .02], 3, n=6)
    cross_sign(cl, c + P(0, .232, 1.3), Y, .75)
    # esqueleto de peixe emoldurado, a direita da porta
    c = P(1.75, .02, 1.5)
    fu.beam([c - X * .72, c + X * .72], (.74, .03), 3, up=Y)
    cl.beam([c - X * .66 + Y * .02, c + X * .66 + Y * .02], (.62, .012), 5, up=Y)
    bones(cl, c + Y * .04 + X * .02, X, Y, .8)
    for r, row, h in ((.9, 6, .006), (.7, 0, .012), (.5, 6, .018)):
        cl.tube([P(.55, 3.2, 0), P(.55, 3.2, h)], r, row, n=20)
    finish_room("helen", m)


def helen_upstairs(rnd):
    """O quarto dela: estante, mapa dos recifes, escrivaninha, um aquario pequeno na comoda e a cama."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    wl, fu, cl, li = m["parede"], m["moveis"], m["pano"], m["janela"]
    keep = RW, RD, RH
    w, dep = 3.0, 5.4
    globals().update(RW=w, RD=dep, RH=2.585)
    fr = (-1.35, 1.35)
    inner_wall(wl, rnd, P(-w, 0, 0), P(w, 0, 0), Y, [((w + x - .42) / (2 * w), (w + x + .42) / (2 * w), 1.02, 1.80) for x in fr])
    for x in fr:
        inner_window(cl, li, P(x, 0, 0), X, Y, .42, 1.02, 1.80)
    room_windows(wl, cl, li, rnd, [(1.75, .36)], .95, 1.7, (1.02, 1.80))
    stair_hole(m, rnd, w, dep)
    # escrivaninha com o diario aberto, conchas e luminaria
    t = P(1.35, .38, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .55, sy * .2, 0), t + P(sx * .55, sy * .2, .71)], (.07, .07), 3, up=X)
    fu.beam([t + P(-.64, 0, .74), t + P(.64, 0, .74)], (.54, .06), 1, up=Z)
    for s in (-1, 1):
        cl.beam([t + P(s * .1, -.1, .785 + .003 * s), t + P(s * .1, .16, .785 + .003 * s)], (.19, .024), 0, up=(Z + X * .12 * -s).normalized())
    shell(cl, t + P(-.42, .05, .77), .17, 3)
    starfish(cl, t + P(.42, .02, .785), Z, .09, 4)
    chair(fu, t + P(0, .62, 0), -Y)
    # comoda com o aquario pequeno embaixo da outra janela
    t = P(-1.35, .3, 0)
    fu.beam([t, t + Z * .62], (1.1, .46), 4, up=Y)
    fu.beam([t + P(-.6, .01, .65), t + P(.6, .01, .65)], (.52, .06), 1, up=Z)
    for z in (.16, .45):
        for s in (-1, 1):
            fu.beam([t + P(s * .265 - .24, .24, z), t + P(s * .265 + .24, .24, z)], (.25, .03), 3, up=Y)
            cl.tube([t + P(s * .265, .25, z), t + P(s * .265, .29, z)], [.018, .026], 3, n=6)
    tank(cl, t + P(0, .02, .68), X, .8, .4, .44, rnd)
    # estante de livros na parede da esquerda
    s = P(-w + .17, 2.35, 0)
    for d in (-.75, .75):
        fu.beam([s + Y * d, s + Y * d + Z * 1.9], (.05, .32), 3, up=X)
    for z in (.1, .58, 1.06, 1.54, 1.88):
        fu.beam([s + P(0, -.725, z), s + P(0, .725, z)], (.3, .04), 3, up=Z)
    for j, z in enumerate((.12, .6, 1.08, 1.56)):
        a, b = ((-.7, .3), (-.2, .7), (-.7, .1), (-.7, .7))[j]
        books(cl, rnd, s + P(.02, a, 0), s + P(.02, b, 0), z, .22, X)
    shell(cl, s + P(0, .52, .12), .22, 4, Y)
    shell(cl, s + P(0, -.48, .6), .22, 3, Y)
    coral(cl, s + P(0, .42, 1.08), .3, 0, rnd)
    # mapa da ilha com os recifes marcados, no fundo
    c = P(-.35, dep - .02, 1.6)
    fu.beam([c - X * .85, c + X * .85], (1.1, .03), 3, up=Y)
    cl.beam([c - X * .79 - Y * .02, c + X * .79 - Y * .02], (.98, .012), 5, up=Y)
    for k, (r, row) in enumerate(((.36, 3), (.27, 6))):
        cl.tube([c + P(-.08, -.026 - .006 * k, 0), c + P(-.08, -.032 - .006 * k, 0)], r, row, n=11)
    cl.tube([c + P(.42, -.026, -.22), c + P(.42, -.032, -.22)], .13, 3, n=9)
    for x, z in ((-.62, .25), (-.55, -.3), (.2, .38), (.62, .1), (.1, -.4), (.66, -.36)):
        cl.tube([c + P(x, -.026, z), c + P(x, -.034, z)], .035, 4, n=6)
    # cama, bau e tapete
    bed(fu, cl, w - 1.35, w - .06, 3.0, 5.2, 0, (6, 0, 6, 0, 6, 0), 2)
    c = P(w - .7, 2.68, 0)
    fu.beam([c, c + Z * .4], (.9, .42), 3, up=Y)
    fu.beam([c + Z * .4, c + Z * .48], (.94, .46), 6, up=Y)
    c = P(.1, 1.95, 0)
    for r, row, h in ((.95, 6, .006), (.75, 0, .012), (.55, 5, .018)):
        cl.tube([c, c + Z * h], r, row, n=20)
    finish_room("helen_sotao", m)
    globals().update(RW=keep[0], RD=keep[1], RH=keep[2])
