"""Otto Brandt, o ferreiro: um telhado so, com a forja aberta na frente (pilares de pedra, mureta e a empena de tabua com a
bigorna) e a casa de pedra no fundo. O fogo e a fumaca sao shaders, postos pelo houses.gd.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""

FORGE = (-1.8, 1.82)     # meio da forja


def anvil(o, c, s=1.0, deep=1.0):
    """Bigorna ao longo de X, com o chifre para -X. c: embaixo dela."""
    q = lambda x, z: c + P(x * s, 0, z * s)
    d = .2 * s * deep
    o.beam([q(-.16, .04), q(.16, .04)], (d * 1.1, .08 * s), 2, up=Z)
    o.beam([q(0, .07), q(0, .13), q(0, .2)], [(.24 * s, d * .8), (.14 * s, d * .6), (.24 * s, d * .85)], 2, up=Y)
    o.beam([q(-.2, .25), q(.27, .25)], (d, .11 * s), 1, up=Z)
    o.beam([q(-.196, .262), q(-.3, .268), q(-.42, .285)], [(d * .8, .085 * s), (d * .55, .06 * s), (d * .1, .02 * s)], 1, up=Z)


def anchor(o, foot, up, side, s=1.0):
    """Ancora: foot e a ponta de baixo; up, ao longo da haste; side, para onde abrem os bracos."""
    q = lambda a, h: foot + side * a * s + up * h * s
    n = side.cross(up).normalized()
    o.tube([q(0, .02), q(0, 1.0)], [.05 * s, .036 * s], 2, n=8)
    o.tube([q(math.cos(a) * .09, 1.08 + math.sin(a) * .09) for a in [2 * math.pi * k / 10 for k in range(10)]], .02 * s, 2, n=5, closed=True)
    o.tube([q(0, .88) - n * .3 * s, q(0, .88) + n * .3 * s], .026 * s, 3, n=6)
    arc = [q(math.sin(a) * .46, .47 - math.cos(a) * .46) for a in [-1.25 + 2.5 * k / 10 for k in range(11)]]
    o.tube(arc, [.018 * s + .034 * s * (1 - abs(k - 5) / 5) for k in range(11)], 2, n=7)
    for e, t in ((arc[0], -1), (arc[-1], 1)):
        o.beam([e - side * t * .12 * s - up * .02 * s, e + side * t * .02 * s + up * .1 * s], [(.2 * s, .03 * s), (.02 * s, .02 * s)], 2, up=(side * -t + up * .6).normalized())


def horseshoe(o, c, u, v, r=.09, row=1):
    o.tube([c + u * math.cos(a) * r + v * math.sin(a) * r * 1.15 for a in [-1.1 + k * (math.pi + 2.2) / 9 for k in range(10)]], .016, row, n=5)


def otto_body(m, rnd):
    st, paint, g, o = m["pedra"], m["janela"], m["estrutura"], m["objetos"]
    d0, d1, dz = DOOR
    rows = (0, 2, 4)
    half = lambda z: min(W, (roof_z(0) - .03 - z) / SLOPE)
    lo, hi = lambda z: -half(z), lambda z: half(z)
    masonry(st, rnd, P(0, Y0, 0), X, -Y, lo, hi, 9, [(d0, d1, -1, dz)] + [(x - h, x + h, z0, z1) for x, h, z0, z1 in WIN_FRONT], rows)
    x, h, z0, z1 = WIN_BACK
    masonry(st, rnd, P(0, Y1, 0), X, Y, lo, hi, 9, [(x - h, x + h, z0, z1)], rows)
    window(paint, P(x, Y1, 0), -X, Y, h, z0, z1)
    top = roof_z(W) - .03
    y, h, z0, z1 = WIN_SIDE
    for sx in (-1, 1):
        masonry(st, rnd, P(sx * W, 0, 0), Y, X * sx, lambda z: Y0, lambda z: Y1, top, [(y - h, y + h, z0, z1)], rows)
        window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
        quoins(st, rnd, sx * W, Y0, sx, -1, top - .06)
        quoins(st, rnd, sx * W, Y1, sx, 1, top - .06)
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, EAVE)
    door(paint)
    # frente aberta: pilares de pedra nas quinas, esteios na entrada, vigas e a empena de tabua
    for sx in (-1, 1):
        c = P(sx * (W - .095), .168, 0)
        st.beam([c - Z * .058, c + Z * 2.27], (.4, .4), 2, up=Y)
        for k in range(10):
            a, b = (.5, .46) if k % 2 else (.46, .5)
            st.beam([c + Z * (-.058 + k * .232), c + Z * (.172 + k * .232)], (a, b), rnd.choice(rows), up=Y)
        g.beam([P(sx * 1.0, .1, -.04), P(sx * 1.0, .1, 2.33)], (.17, .17), 3, up=X)
        g.beam([P(sx * 1.0, .1, 1.82), P(sx * 1.5, .1, 2.31)], (.1, .1), 3, up=Y)
        g.beam([P(sx * (W - .1), .02, 2.4), P(sx * (W - .1), Y0 - .06, 2.4)], (.18, .2), 3, up=Z)
    g.beam([P(-W - .16, .1, 2.42), P(W + .16, .1, 2.42)], (.22, .24), 3, up=Z)
    boards(m["oitao"], rnd, P(0, .1, 0), X, -Y, lo, hi, 10, 9)
    g.beam([P(0, .14, 2.5), P(0, .14, roof_z(0) - .06)], (.14, .06), 3, up=Y)
    for sx in (-1, 1):       # caibros a vista
        for y in (.75, 1.4):
            g.beam([P(sx * (W - .05), y, roof_z(W - .05) - .15), P(sx * .02, y, roof_z(.02) - .15)], (.1, .09), 3, up=Y)
    # a placa: uma bigorna grande de ferro na empena
    anvil(o, P(.1, -.02, 2.86), 1.75, .4)


def forge(m, rnd):
    """Forja de pedra com a brasa, a coifa e a chamine que atravessa o telhado."""
    st, o = m["pedra"], m["objetos"]
    fx, fy = FORGE
    c = P(fx, fy, 0)
    for k in range(4):
        ring_course(st, rnd, c, .74, .62, k * .18, .18, k)
    st.beam([c + Z * .02, c + Z * .7], (1.2, .98), 2, up=Y)
    for k in range(4):       # beirada em volta da brasa
        u, v, a, b = ((X, Y, .74, .62), (Y, X, .62, .74))[k % 2]
        s = 1 if k < 2 else -1
        q = c + u * s * (a - .08) + Z * (.765 + .004 * (k % 2))
        st.beam([q - v * (b - .16 * (k % 2)), q + v * (b - .16 * (k % 2))], (.18, .09), (0, 4)[k % 2], up=Z)
    o.beam([c - X * .58 + Z * .73, c + X * .58 + Z * .73], (.94, .05), 2, up=Z)
    for k in range(26):      # carvao, com os do meio acesos
        a, r = k * 2.4, .5 * math.sqrt((k + .5) / 26)
        q = c + P(math.cos(a) * r * 1.05, math.sin(a) * r * .8, .75)
        s = rnd.uniform(.06, .085)
        o.tube([q, q + Z * s * .7, q + Z * s * 1.25], [s, s * .9, s * .35], (4, 3)[k % 2] if k < 11 else 2, n=5)
    for sx in (-1, 1):       # esteios de ferro da coifa e as costas de pedra
        o.beam([c + P(sx * .66, -.54, .8), c + P(sx * .66, -.54, 1.72)], (.06, .06), 2, up=X)
    for k in range(4):
        for i in range(3):
            q = c + P(-.74 + .4933 * (i + .5), .51, .81 + .225 * k)
            st.beam([q, q + Z * .217], (.48, .2 + .012 * ((i + k) % 2)), rnd.choice((0, 2, 4)), up=Y)
    z, k = 1.71, 0
    while z < RIDGE + .55:
        t = min(1, k / 4)
        hx, hy = .76 - .4 * t, .64 - .28 * t
        ring_course(st, rnd, c, hx, hy, z, .2, k)
        st.beam([c + Z * (z + .01), c + Z * (z + .19)], (2 * hx - .12, 2 * hy - .12), 2, up=Y)
        z += .2
        k += 1
    st.beam([c + Z * (z - .01), c + Z * (z + .08)], (.94, .94), 2, up=Y)
    st.tube([c + Z * (z + .07), c + Z * (z + .3)], [.17, .14], 2, n=10)


def otto_things(g, o, rnd):
    G = -.45
    # bigorna no cepo, com o martelo em cima
    c = P(-1.42, .72, 0)
    g.tube([c, c + Z * .44], [.24, .22], 3, n=10)
    o.tube([c + Z * .33, c + Z * .38], .238, 2, n=10)
    anvil(o, c + Z * .44, 1.15)
    q = c + P(.04, -.02, .44 + .31 * 1.15)
    g.tube([q + P(.0, -.02, .05), q + P(.2, -.3, .06)], .016, 1, n=6)
    o.beam([q + P(-.06, -.06, .045), q + P(.07, .03, .045)], (.075, .075), 2, up=Z)
    barrel(g, P(-2.32, .62, 0), .24, .62, full=o)
    # rebolo de afiar
    c = P(2.0, .85, 0)
    for s in (-1, 1):
        g.beam([c + P(s * .16, -.34, 0), c + P(s * .16, 0, .62)], (.07, .06), 3, up=X)
        g.beam([c + P(s * .16, .34, 0), c + P(s * .16, .012, .6)], (.07, .06), 3, up=X)
        g.beam([c + P(s * .16, -.4, .3), c + P(s * .16, .4, .3)], (.07, .05), 1, up=X)
    o.tube([c + P(-.07, 0, .6), c + P(.07, 0, .6)], .3, 1, n=16)
    o.tube([c + P(-.24, 0, .6), c + P(.28, 0, .6)], .022, 2, n=6)
    o.tube([c + P(.28, 0, .6), c + P(.28, .0, .42), c + P(.4, 0, .42)], .018, 2, n=5)
    # ferramentas penduradas ao lado da janela: martelo, tenaz e ferradura
    g.beam([P(1.92, Y0 - .075, 1.68), P(2.52, Y0 - .075, 1.68)], (.1, .05), 3, up=-Y)
    y = Y0 - .13
    g.tube([P(2.03, y, 1.66), P(2.03, y, 1.24)], .017, 1, n=6)
    o.beam([P(1.95, y, 1.62), P(2.11, y, 1.62)], (.08, .07), 2, up=Z)
    for s in (-1, 1):
        o.tube([P(2.22 + s * .05, y, 1.7), P(2.22 - s * .015, y, 1.38), P(2.22 + s * .045, y, 1.28), P(2.22, y, 1.2)], .013, 2, n=5)
    horseshoe(o, P(2.43, y, 1.55), X, -Z)
    # ancora pronta, encostada na mureta
    up = P(0, .36, 1.12).normalized()
    anchor(o, P(1.85, -.62, G - .02), up, X, 1.15)
    # caixa de carvao do lado esquerdo, longe do caminho; aberta para a parede
    x0, x1, y0, y1 = -W - .22, -W - 1.2, 4.35, 5.5
    for a, b, n in ((P(x1, y0, 0), P(x1, y1, 0), X), (P(x0, y0, 0), P(x1 + .03, y0, 0), Y), (P(x0, y1, 0), P(x1 + .03, y1, 0), Y)):
        for k in range(2):
            g.beam([a + Z * (G + .12 + k * .22), b + Z * (G + .12 + k * .22)], (.212, .05), (2, 4, 5)[k + (n == Y)], up=n)
    for x in (x1 - .035,):
        for y in (y0 + .046, y1 - .046):
            g.beam([P(x, y, G - .2), P(x, y, G + .5)], (.08, .07), 3, up=X)
    for k in range(34):
        a, r = k * 2.4, math.sqrt((k + .5) / 34)
        q = P((x0 + x1) / 2 + math.cos(a) * r * .36, (y0 + y1) / 2 + math.sin(a) * r * .44, G + .12 + .26 * (1 - r))
        s = rnd.uniform(.12, .16)
        o.tube([q - Z * .1, q + Z * s * .4, q + Z * s], [s, s * .95, s * .4], 2, n=6)


def otto_dress(o, rnd):
    x, h, z0, z1 = WIN_FRONT[0]
    flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)


def fish_hook(o, c, s, row=1):
    """Anzol pendurado na parede do fundo (chapado em X, Z). c: o olho dele."""
    pts = [c, c - Z * .3 * s] + [c + P(.09 * s - math.cos(a) * .09 * s, 0, -.3 * s - math.sin(a) * .09 * s) for a in (.6, 1.2, 1.9, 2.6, 3.14)] + [c + P(.18 * s, 0, -.22 * s)]
    o.tube(pts, [.016 * s + .004] * 7 + [.004], row, n=5)
    o.tube([c + P(math.cos(a) * .03 * s, 0, .03 * s + math.sin(a) * .03 * s) for a in [2 * math.pi * k / 8 for k in range(8)]], .009 * s + .003, row, n=4, closed=True)


def iron_stove(m, c):
    """Fogao de ferro que o Otto mesmo fez, com o cano ate o teto e a chaleira. A boca olha para +X."""
    cl, st = m["pano"], m["pedra"]
    st.beam([c + P(-.5, 0, .025), c + P(.55, 0, .025)], (1.25, .05), 2, up=Z)
    for a in (-.26, .26):
        for b in (-.32, .32):
            cl.tube([c + P(a, b, .05), c + P(a, b, .22)], [.03, .045], 2, n=6)
    cl.beam([c + P(0, 0, .2), c + P(0, 0, .78)], (.84, .64), 2, up=X)
    cl.beam([c + P(-.37, 0, .81), c + P(.37, 0, .81)], (.94, .06), 1, up=Z)
    cl.beam([c + P(.33, 0, .33), c + P(.33, 0, .66)], (.46, .03), 1, up=X)
    cl.beam([c + P(.348, 0, .4), c + P(.348, 0, .6)], (.34, .012), 4, up=X)
    for k in range(4):
        cl.beam([c + P(.358, -.12 + .08 * k, .39), c + P(.358, -.12 + .08 * k, .61)], (.022, .014), 2, up=X)
    cl.tube([c + P(-.18, .2, .83), c + P(-.18, .2, RH + .1)], .085, 2, n=10)
    for z in (1.4, 2.1):
        cl.tube([c + P(-.18, .2, z), c + P(-.18, .2, z + .04)], .1, 1, n=10)
    k = c + P(.08, -.2, .84)
    cl.tube([k, k + Z * .1, k + Z * .18, k + Z * .21], [.13, .15, .1, .03], 5, n=11)
    cl.tube([k + P(.11, 0, .08), k + P(.24, 0, .18)], [.03, .015], 5, n=6)
    cl.tube([k + P(0, -.1, .17), k + P(0, -.07, .29), k + P(0, .07, .29), k + P(0, .1, .17)], .012, 3, n=5)


def otto_inside(rnd):
    """Dentro do Otto: fogao de ferro, bancada com a morsa, quadro de anzois do menor ao maior, mesa e cama."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela", "pedra")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(.35, .38)], 1.35, 1.6)
    iron_stove(m, P(-RW + .55, 3.35, 0))
    logs(fu, rnd, P(-RW + .32, 4.5, 0), Y, X, 6, 4, .5, .078)
    # bancada embaixo da janela da esquerda: morsa, martelo e ferraduras
    x, y0, y1 = -RW + .36, .55, 2.35
    for y in (y0 + .08, y1 - .08):
        for s in (-.24, .24):
            fu.beam([P(x + s, y, 0), P(x + s, y, .76)], (.1, .1), 3, up=X)
    fu.beam([P(x, y0 + .1, .22), P(x, y1 - .1, .22)], (.5, .05), 2, up=Z)
    for k in range(3):
        fu.beam([P(x - .22 + .22 * k, y0, .8), P(x - .22 + .22 * k, y1, .8)], (.212, .08), (1, 4, 0)[k], up=Z)
    t = .84
    v = P(x + .2, .85, t)
    cl.tube([v, v + Z * .07], .08, 2, n=8)
    cl.beam([v + P(-.12, 0, .11), v + P(.08, 0, .11)], (.12, .09), 2, up=Z)
    for a in (-.05, .07):
        cl.beam([v + P(a, 0, .1), v + P(a, 0, .24)], (.17, .045), 1, up=X)
    cl.tube([v + P(.08, 0, .11), v + P(.22, 0, .11)], .02, 1, n=6)
    cl.tube([v + P(.21, -.09, .11), v + P(.21, .09, .11)], .01, 1, n=5)
    horseshoe(cl, P(x, 1.4, t + .018), X, Y, .1)
    horseshoe(cl, P(x - .02, 1.7, t + .018), Y, X, .1, 3)
    q = P(x + .05, 2.05, t + .04)
    fu.tube([q, q + P(.12, -.3, 0)], .016, 1, n=6)
    cl.beam([q + P(-.07, -.03, 0), q + P(.07, .03, 0)], (.075, .075), 2, up=Z)
    # quadro dos anzois na parede do fundo
    c = P(-1.45, RD, 1.55)
    fu.beam([c + P(-.78, -.02, 0), c + P(.78, -.02, 0)], (.86, .03), 3, up=Y)
    inner_flat(cl, P(c.x, RD, 0), X, -Y, .71, c.z - .36, c.z + .36, .042, 0)
    for k, s in enumerate((.42, .62, .85, 1.12, 1.45)):
        fish_hook(cl, c + P((-.6, -.42, -.19, .09, .4)[k], -.066, .26), s, (3, 2)[k % 2])
    # mesa e duas cadeiras no meio, com prato e caneca
    t = P(.5, 2.3, 0)
    fu.tube([t + Z * .7, t + Z * .76], .52, 1, n=14)
    fu.tube([t + Z * .06, t + Z * .7], [.09, .07], 3, n=8)
    for a in (0, math.pi / 2):
        d = P(math.cos(a + .78), math.sin(a + .78), 0)
        fu.beam([t - d * .34 + Z * (.045 + .004 * (a > 0)), t + d * .34 + Z * (.045 + .004 * (a > 0))], (.09, .09), 3, up=Z)
    fd = tex(m, "comidas")
    q = plate(fd, t + P(-.14, .05, .761), .16)
    burger(fd, q + P(-.03, .02, 0), .09)
    fries(fd, q + P(.08, -.05, 0), .6)
    cheese(fd, t + P(.1, .2, .761), .7, .16)
    cl.tube([t + P(.2, -.12, .762), t + P(.2, -.12, .87)], .05, 1, n=8)
    chair(fu, t + P(-.75, .1, 0), X)
    chair(fu, t + P(.76, -.05, 0), -X)
    # cama e bau no canto do fundo, a direita; tapete; a primeira ancora dele na parede
    bed(fu, cl, RW - 1.3, RW - .06, RD - 2.05, RD - .06, 0, tex(m, "colcha_otto"))
    ch = P(RW - .68, RD - 2.38, 0)
    fu.beam([ch, ch + Z * .4], (.84, .42), 3, up=Y)
    fu.beam([ch + Z * .4, ch + Z * .48], (.88, .46), 5, up=Y)
    for k, row in enumerate((4, 1, 4, 1, 4, 1)):
        cl.beam([P(1.05 + k * .16, 3.75, .006), P(1.05 + k * .16, 4.95, .006)], (.16, .012), row, up=Z)
    anchor(cl, P(RW - .07, 2.5, 1.12), Z, Y, .78)
    finish_room("otto", m)
