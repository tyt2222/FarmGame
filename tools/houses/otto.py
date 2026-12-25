"""Otto Brandt, o ferreiro: um telhado so, com a forja aberta na frente (pilares de pedra, mureta e a empena de tabua com a
bigorna) e a casa de pedra no fundo. O fogo e a fumaca sao shaders, postos pelo houses.gd.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""

FORGE = (-1.8, 1.82)     # meio da forja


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
    anvil(m, P(.1, -.02, 2.84), -X, 1.6, .4)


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
    # ferramentas penduradas ao lado da janela: martelo, tenaz e ferradura
    g.beam([P(1.92, Y0 - .075, 1.68), P(2.52, Y0 - .075, 1.68)], (.1, .05), 3, up=-Y)
    y = Y0 - .13
    g.tube([P(2.03, y, 1.66), P(2.03, y, 1.24)], .017, 1, n=6)
    for s in (-1, 1):
        o.tube([P(2.22 + s * .05, y, 1.7), P(2.22 - s * .015, y, 1.38), P(2.22 + s * .045, y, 1.28), P(2.22, y, 1.2)], .013, 2, n=5)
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


def otto_yard(m, rnd):
    """A oficina: a bigorna solta no lado direito, com lugar em volta; o rebolo no fundo dela; o barril de oleo perto do fogo."""
    g = m["estrutura"]
    c = P(1.5, 1.2, 0)
    g.tube([c, c + Z * .05, c + Z * .39, c + Z * .44], [.26, .245, .225, .215], 3, n=12)
    for z, r in ((.10, .243), (.345, .229)): torno(tex(m, "ferraria"), c, [(r, z - .024), (r + .012, z - .022), (r + .012, z + .022), (r, z + .024)], U_IRON, 12)
    anvil(m, c + Z * .44, -Y, 1.0)
    oil_barrel(m, g, P(-1.62, .76, 0))
    grindstone(m, g, P(2.08, 2.04, 0))
    y = Y0 - .13                                        # na parede: a cabeca do martelo e a ferradura
    hammer_head(m, P(2.03, y, 1.62), X)
    horseshoe(m, P(2.43, y, 1.55), X, -Z)
    anchor(m, P(1.85, -.62, -.45 + .03), P(0, .36, 1.12).normalized(), X, 1.12)      # pronta, encostada na mureta


def otto_dress(o, rnd):
    x, h, z0, z1 = WIN_FRONT[0]
    flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)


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
    vise(m, P(x + .06, .88, t), X, 1.2)
    horseshoe(m, P(x, 1.4, t + .013), X, Y, .1)
    horseshoe(m, P(x - .02, 1.7, t + .013), Y, X, .1, True)
    q = P(x + .05, 2.05, t + .04)
    fu.tube([q, q + P(.12, -.3, 0)], .016, 1, n=6)
    hammer_head(m, q, P(.92, .39, 0).normalized())
    # quadro dos anzois na parede do fundo
    c = P(-1.45, RD, 1.55)
    fu.beam([c + P(-.78, -.02, 0), c + P(.78, -.02, 0)], (.86, .03), 3, up=Y)
    inner_flat(cl, P(c.x, RD, 0), X, -Y, .71, c.z - .36, c.z + .36, .042, 0)
    for k, s in enumerate((.42, .62, .85, 1.12, 1.45)):
        fish_hook(m, c + P((-.6, -.42, -.19, .09, .4)[k], -.072, .25), s, k % 2 == 0)
    # mesa e duas cadeiras no meio, com prato e caneca
    t = P(.5, 2.3, 0)
    round_table(m, t, .52, .76)
    fd = tex(m, "comidas")
    q = plate(fd, t + P(-.14, .05, .761), .16)
    burger(fd, q + P(-.03, .02, 0), .09)
    fries(fd, q + P(.08, -.05, 0), .6)
    cheese(fd, t + P(.1, .2, .761), .7, .16)
    cup(m, t + P(.24, -.16, .761), OCHER, 1, X)
    chair(fu, t + P(-.75, .1, 0), X)
    chair(fu, t + P(.76, -.05, 0), -X)
    # cama e bau no canto do fundo, a direita; tapete; a primeira ancora dele na parede
    bed(fu, cl, RW - 1.3, RW - .06, RD - 2.05, RD - .06, 0, tex(m, "colcha_otto"))
    ch = P(RW - .68, RD - 2.38, 0)
    chest(m, ch, X, .84, .42)
    for k, row in enumerate((4, 1, 4, 1, 4, 1)):
        cl.beam([P(1.05 + k * .16, 3.75, .006), P(1.05 + k * .16, 4.95, .006)], (.16, .012), row, up=Z)
    anchor(m, P(RW - .09, 2.5, 1.12), Z, Y, .78)
    finish_room("otto", m)
