"""Father Ignatius: a capela, com a fachada que sobe em campanario, e atras dela a casinha de tijolo e a horta.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""

FRONT = 1.7            # costas da fachada (a frente fica em Y0)
BELL = (.42, 5.2, 6.17)  # vao do sino: meia largura, de z a z


def tex(m, name):
    return m.setdefault("t_" + name, S.Mesh())


def facade_half(z):
    """Meia largura da fachada: ombros inclinados, torre do sino e o bico."""
    if z < 3.3: return 2.426
    if z < 5.0: return 2.426 + (.8 - 2.426) * (z - 3.3) / 1.7
    if z < 6.4: return .8
    return max(.012, .8 * (1 - (z - 6.4) / .6))


def gold_cross(o, c, s=1.0, n=Y, row=4):
    u = n.cross(Z)
    o.beam([c, c + Z * .62 * s], (.075 * s, .06 * s), row, up=n)
    o.beam([c - u * .19 * s + Z * .4 * s, c + u * .19 * s + Z * .4 * s], (.075 * s, .05 * s), row, up=n)


def facade(m, rnd):
    wl, st, trim, mt = tex(m, "reboco"), m["pedra"], m["beiral"], tex(m, "metais")
    half, z0, z1 = BELL
    marks = heights(-.03, DOOR[2], 3.3, 5.0, z0, z1 - half) + [z1 - half + half * math.sin(math.pi * k / 16) for k in range(1, 9)]
    marks += heights(6.4, 7.0)
    lo, hi = lambda z: -facade_half(z), facade_half
    bell = arch_hole(0, half, z0, z1)
    y0 = Y0 - .012         # um pouco a frente do escuro de dentro
    skin(wl, P(0, y0, 0), X, -Y, lo, hi, marks, [door_hole(DOOR[0], DOOR[1], DOOR[2]), bell])
    skin(wl, P(0, FRONT, 0), X, Y, lo, hi, [z for z in marks if z > 2], [bell])
    for sx in (-1, 1):
        for x, a, b in ((2.426, -.03, 3.3), (.8, 5.0, 6.4)):
            skin(wl, P(sx * x, 0, 0), Y, X * sx, lambda z: y0, lambda z: FRONT, heights(a, b))
        # capas de pedra nos ombros e no bico
        ym = (Y0 + FRONT) / 2
        st.beam([P(sx * 2.6, ym, 3.17), P(sx * .74, ym, 5.12)], (.44, .1), 4, up=P(sx, 0, .95).normalized())
        st.beam([P(sx * .96, ym, 6.33), P(sx * -.03, ym, 7.075 + .004 * sx)], (.444 + .006 * sx, .1), 4, up=P(sx * .6, 0, .8).normalized())
    path = arch(P(0, y0, 0), X, half, z0, z1, 12)
    mid = P(0, Y0, 5.7)
    for a, b in zip(path, path[1:]):
        t = Y * (FRONT - y0)
        n = (mid - (a + b) / 2)
        n.y = 0
        quad(wl, [a, b, b + t, a + t], [(0, a.z / B.TILE), (0, b.z / B.TILE), (.2, b.z / B.TILE), (.2, a.z / B.TILE)], n)
    st.beam([P(-.56, (Y0 + FRONT) / 2, z0 - .02), P(.56, (Y0 + FRONT) / 2, z0 - .02)], (.42, .1), 4, up=Z)
    # sino de latao no cepo de madeira
    y = (Y0 + FRONT) / 2
    m["estrutura"].beam([P(-.42, y, 5.95), P(.42, y, 5.95)], (.12, .12), 3, up=Z)
    mt.tube([P(0, y, z) for z in (5.9, 5.86, 5.76, 5.6, 5.47, 5.42)], [.05, .13, .17, .19, .25, .28], 1, n=14)
    mt.tube([P(0, y, 5.44), P(0, y, 5.35)], [.03, .06], 0, n=8)
    gold_cross(mt, P(0, y, 7.08), 1.05)
    # rosacea com o aro de pedra
    c = P(0, Y0, 3.95)
    rosette(tex(m, "vitral"), c, X, -Y, .56, .02)
    ring = [c - Y * .03 + (X * math.cos(k * math.pi / 10) + Z * math.sin(k * math.pi / 10)) * .6 for k in range(20)]
    st.tube(ring, .075, 0, n=6, closed=True)


def porch_hood(m, rnd):
    """Telheiro pequeno em cima da porta, em duas maos-francesas."""
    g = m["estrutura"]
    slope, half, top = .62, .92, 2.92
    for s in (-1, 1):
        x = s * .74
        g.beam([P(x, Y0 - .05, 1.72), P(x, Y0 - .05, 2.385)], (.1, .08), 3, up=Y)
        g.beam([P(x, Y0 - .03, 2.44), P(x, .62, 2.44)], (.1, .1), 3, up=Z)
        g.beam([P(x, Y0 - .08, 1.86), P(x, .8, 2.4)], (.08, .08), 3, up=X)
        ridge = P(0, 0, top)
        eave = P(s * half, 0, top - slope * half)
        us = (ridge - eave).normalized()
        nrm = V((s * abs(us.z), 0, abs(us.x))).normalized()
        shingles(m["telhado"], rnd, eave, us, nrm, (ridge - eave).length, span=(.52, Y0 - .02), cross=s > 0)
        m["beiral"].beam([eave + nrm * .02 - us * .03 + Y * (.498 - .005 * (s > 0)), ridge + nrm * .02 + us * .02 + Y * (.498 - .005 * (s > 0))], (.16, .045), 0, up=Y)
        m["beiral"].beam([eave - us * .025 + nrm * .02 + Y * .5, eave - us * .025 + nrm * .02 + Y * (Y0 - .02)], (.05, .15), 0, up=nrm)
    m["telhado"].tube([P(0, .47, top + .07), P(0, Y0 - .02, top + .07)], .075, ROOF[0], n=8)


def nave(m, rnd):
    wl, br, st = tex(m, "reboco"), tex(m, "tijolo"), m["pedra"]
    top = lambda z: max(.012, min(W, (RIDGE + .1 - z) / SLOPE))
    for sx in (-1, 1):
        skin(wl, P(sx * W, 0, 0), Y, X * sx, lambda z: FRONT, lambda z: NAVE, heights(-.03, RIDGE + .1 - SLOPE * W))
        skin(br, P(sx * W, 0, 0), Y, X * sx, lambda z: NAVE, lambda z: Y1, heights(-.03, COT[0] + .09))
        for y in GLASS:       # vitrais em arco com aro de pedra
            c = P(sx * W, y, 0)
            glass_arch(tex(m, "vitral"), c, Y, X * sx, .33, 1.1, 2.42, .02)
            path = arch(c + X * sx * .035, Y, .37, 1.1, 2.46)
            for a, b in zip(path, path[1:]):
                st.beam([a, b], (.11, .07), 0, up=X)
            st.beam([c + P(sx * .05, -.5, 1.05), c + P(sx * .05, .5, 1.05)], (.16, .11), 4, up=Z)
        for y in (2.2, 3.98, 5.75):   # contrafortes
            lo, hi = sorted((sx * (W - .02), sx * (W + .34)))
            block(wl, P(lo, y - .2, -.44), P(hi, y + .2, 1.75), "-z" + ("-x" if sx > 0 else "+x"))
            st.beam([P(sx * (W + .42), y, 1.72), P(sx * (W - .02), y, 2.12)], (.48, .09), 4, up=P(sx * .7, 0, .72).normalized())
    skin(wl, P(0, NAVE, 0), X, Y, lambda z: -top(z), top, heights(2.0, RIDGE + .1 - SLOPE * W, RIDGE + .08))
    ct = lambda z: max(.012, min(W, (COT[1] + .1 - z) / ((COT[1] - COT[0]) / W)))
    x, h, z0, z1 = WIN_BACK
    skin(br, P(0, Y1, 0), X, Y, lambda z: -ct(z), ct, heights(-.03, z0, z1, COT[0] + .1, COT[1] + .08), [lambda z: (x - h, x + h) if z0 < z < z1 else None])
    globals()["PAINT"] = 5     # venezianas azuis; a porta usa a fileira 7 (mogno) das madeiras
    window(m["janela"], P(x, Y1, 0), -X, Y, h, z0, z1)
    globals()["PAINT"] = 7
    quoins(st, rnd, W, Y1, 1, 1, 2.1)
    quoins(st, rnd, -W, Y1, -1, 1, 2.1)
    dark_inside(m["janela"], Y0 + .07, Y1 - .07, W - .07, 2.2)


def cottage_roof(m, rnd):
    """O telhado de barro da casinha, mais baixo, encostado atras da nave; e a chamine de tijolo."""
    keep = {k: globals()[k] for k in ("EAVE", "RIDGE", "SLOPE", "ROOF_Y", "ROOF")}
    globals().update(EAVE=COT[0], RIDGE=COT[1], SLOPE=(COT[1] - COT[0]) / W, ROOF_Y=(NAVE + .06, Y1 + .4), ROOF=(2, 3, .2))
    roof(m, rnd)
    globals().update(keep)
    c = P(-1.35, 8.1, 0)
    block(tex(m, "tijolo"), c + P(-.27, -.27, 2.3), c + P(.27, .27, 4.15), "-z")
    m["pedra"].beam([c + P(0, -.35, 4.19), c + P(0, .35, 4.19)], (.7, .09), 4, up=Z)
    tex(m, "telhas").tube([c + Z * 4.22, c + Z * 4.5], [.12, .1], 2, n=9)


def cabbage(o, c, s):
    o.tube([c, c + Z * .08 * s, c + Z * .2 * s, c + Z * .27 * s], [.09 * s, .15 * s, .13 * s, .04 * s], 6, n=8)
    for k in range(6):
        a = k * math.pi / 3
        d = P(math.cos(a), math.sin(a), 0)
        o.beam([c + d * .08 * s + Z * .03, c + d * .19 * s + Z * .11 * s, c + d * .28 * s + Z * .1 * s], [(.1 * s, .02), (.2 * s, .02), (.07 * s, .015)], 6, up=Z)


def garden(m, rnd):
    """Horta do lado da casinha: tres canteiros de terra e a cerca branca."""
    G = -.45
    wd, so, paint, o = tex(m, "madeiras"), tex(m, "terra"), m["janela"], m["objetos"]
    x0, x1 = 3.55, 5.45
    for j, y in enumerate(BEDS):
        e = .43
        for s in (-1, 1):
            wd.beam([P(x0 - .04, y + s * e, G + .08), P(x1 + .04, y + s * e, G + .08)], (.3, .06), 3, up=Y)
            wd.beam([P((x0, x1)[s > 0], y - e + .03, G + .075), P((x0, x1)[s > 0], y + e - .03, G + .075)], (.29, .06), 3, up=X)
        floor(so, x0, x1, y - e, y + e, G + .17)
        for k in range(4):
            q = P(x0 + .28 + .45 * k, y, G + .17)
            if j == 0:
                cabbage(o, q + Y * (.12 if k % 2 else -.12), rnd.uniform(1.0, 1.2))
            elif j == 1:
                for s in (-1, 1): sprout(q + Y * .2 * s, "muda_%d" % (k % 2), 1.0)
            else:             # abobora
                if k % 2 == 0:
                    r = .17
                    o.tube([q, q + Z * .06, q + Z * .17, q + Z * .25], [r * .7, r * 1.1, r * 1.1, r * .6], 3, n=10)
                    o.tube([q + Z * .24, q + P(.02, 0, .33)], [.03, .02], 6, n=5)
                else:
                    sprout(q, "folhagem", .5)
    POSTS.clear()
    a, b, c, d = P(3.6, 2.2, G), P(5.95, 2.2, G), P(5.95, 7.0, G), P(2.6, 7.0, G)
    picket(paint, a, b)
    picket(paint, b, c)
    picket(paint, c, d)


def ignatius_things(g, o, rnd):
    pass


def ignatius_dress(m, rnd):
    o = m["objetos"]
    garden(m, rnd)
    pot(o, rnd, P(-1.25, -.35, -.45), .34)
    pot(o, rnd, P(1.25, -.35, -.45), .34)
    lantern(o, P(.0, .8, 2.86), .16)


# ------------------------------------------------------------------ por dentro
def wall_face(g, a, b, n, z0, z1):
    d = (b - a).normalized()
    size = (b - a).length
    skin(g, a, d, n, lambda z: 0, lambda z: size, heights(z0, z1, h=.6))


def wainscot(wd, a, b, n, rows=(2, 7, 2)):
    """Lambri de tabuas em pe ate a cintura, com a regua por cima."""
    size, d = (b - a).length, (b - a).normalized()
    k = max(1, round(size / .19))
    for i in range(k):
        p, q = a + d * size * i / k + n * (.006 + .004 * (i % 2)), a + d * size * (i + 1) / k + n * (.006 + .004 * (i % 2))
        row, u = rows[i % len(rows)], i * .23
        quad(wd, [p, q, q + Z * .86, p + Z * .86], [(u, tv(row, 1)), (u, tv(row, 0)), (u + .56, tv(row, 0)), (u + .56, tv(row, 1))], n)
    mid = (a + b) / 2
    inner_flat(wd, mid, d, n, size / 2, .84, .93, .03, 1)
    inner_flat(wd, mid, d, n, size / 2, 0, .1, .024, 1)


def pew(wd, x0, x1, y):
    for x in (x0 + .04, x1 - .04):
        wd.beam([P(x, y + .16, 0), P(x, y + .16, .46)], (.07, .34), 1, up=Y)
        wd.beam([P(x, y - .05, 0), P(x, y - .1, .92)], (.08, .09), 1, up=Y)
    wd.beam([P(x0, y + .16, .47), P(x1, y + .16, .47)], (.38, .05), 2, up=Z)
    for z in (.66, .85):
        wd.beam([P(x0 + .02, y - .055 - (z - .66) * .15, z), P(x1 - .02, y - .055 - (z - .66) * .15, z)], (.17, .04), 2, up=Y)


def flame(m, q, h=.1):
    """So marca o pavio (altura h da chama): quem desenha o fogo e o jogo (LampFlame.candles e burn)."""
    m.setdefault("chama", S.Mesh()).tube([q, q + Z * h], .008, 3, n=4)


def candle(m, c, h=.3, s=1.0):
    mt = tex(m, "metais")
    mt.tube([c + Z * z * s for z in (0, .02, .03, .09, .1)], [r * s for r in (.055, .05, .015, .015, .04)], 4, n=8)
    m["pano"].tube([c + Z * .1 * s, c + Z * (.1 * s + h)], .024 * s, 0, n=7)
    m["pano"].tube([c + Z * (.1 * s + h - .004), c + Z * (.1 * s + h + .018)], .004, 2, n=4)      # pavio
    flame(m, c + Z * (.1 * s + h + .006), .12 * s)


def ignatius_inside(rnd):
    """A nave com bancos, tapete e altar; passando o biombo, o quarto do padre com cozinha."""
    m = {k: S.Mesh() for k in ("moveis", "pano", "janela", "pedra")}
    fu, cl, li, st = m["moveis"], m["pano"], m["janela"], m["pedra"]
    wl, wd, pp, cloth, mt = (tex(m, k) for k in ("reboco", "madeiras", "papel_flor", "tecidos", "metais"))
    vt = tex(m, "vitral")
    s = SCREEN
    # paredes: reboco e lambri na nave, papel de flor no quarto
    for a, b, n in ((P(-RW, 0, 0), P(-.57, 0, 0), Y), (P(.57, 0, 0), P(RW, 0, 0), Y), (P(-RW, 0, 0), P(-RW, s, 0), X), (P(RW, 0, 0), P(RW, s, 0), -X)):
        wall_face(wl, a, b, n, .8, RH)
        wainscot(wd, a, b, n)
    wall_face(wl, P(-.57, 0, 0), P(.57, 0, 0), Y, 1.96, RH)
    for a, b, n in ((P(-RW, s, 0), P(-RW, RD, 0), X), (P(RW, s, 0), P(RW, RD, 0), -X), (P(-RW, RD, 0), P(RW, RD, 0), -Y)):
        wall_face(pp, a, b, n, .8, RH)
        wainscot(wd, a, b, n, (4, 4, 5))
    m["porta"] = S.Mesh()
    door_inside(cl, m["porta"])
    for sx in (-1, 1):
        for y in (1.7, 3.9):
            c = P(sx * RW, y, 0)
            frame = arch(c - X * sx * .008, Y, .47, 1.05, 2.62)
            flat(cl, frame, [((q - c).dot(Y) / B.TILE, tv(0, .5 + .3 * math.sin(q.z * 9))) for q in frame], -X * sx)
            glass_arch(vt, c, Y, -X * sx, .39, 1.12, 2.55, .016)
            inner_flat(wd, c, Y, -X * sx, .56, .97, 1.07, .04, 0)
        inner_window(cl, li, P(sx * RW, 7.35, 0), Y, -X * sx, .38, 1.15, 1.85)
    # pisos: ladrilho na nave, laje no altar, taco no quarto
    floor(tex(m, "xadrez"), -RW - .05, RW + .05, -.05, 4.25, 0)
    floor(tex(m, "lajota"), -RW - .05, RW + .05, 4.25, s, 0)
    floor(tex(m, "taco"), -RW - .05, RW + .05, s, RD + .05, 0)
    st.beam([P(-RW, 4.25, 0), P(RW, 4.25, 0)], (.1, .02), 0, up=Z)
    wd.beam([P(1.75, s, 0), P(3.05, s, 0)], (.12, .024), 1, up=Z)
    # passadeira de veludo com barra dourada
    for k in range(4):
        x = -.33 + .22 * k
        cloth.beam([P(x, .75, .008), P(x, 4.19, .008)], (.218, .014), 6, up=Z)
    for sx in (-1, 1):
        cl.beam([P(sx * .475, .75, .01), P(sx * .475, 4.19, .01)], (.07, .014), 3, up=Z)
    for y in PEWS:
        for x0, x1 in ((-2.65, -.75), (.75, 2.65)):
            pew(wd, x0, x1, y)
    # altar de pedra com toalha de renda
    block(wl, P(-.75, 4.72, 0), P(.75, 5.16, .84), "-z+z")
    wd.beam([P(-.9, 4.94, .87), P(.9, 4.94, .87)], (.6, .07), 0, up=Z)
    for k in range(3):
        cloth.beam([P(-.6, 4.74 + .2 * k, .912), P(.6, 4.74 + .2 * k, .912)], (.198, .012), 7, up=Z)
    for z, d in ((.82, .634), (.63, .63)):
        cloth.beam([P(-.6, 5.262 - d, z), P(.6, 5.262 - d, z)], (.188, .012), 7, up=Y)
    for x in (-.72, .72): candle(m, P(x, 4.98, .905))
    gold_cross(mt, P(0, 5.02, .93), .8)
    mt.tube([P(0, 5.02, .918), P(0, 5.02, .94)], [.12, .09], 4, n=10)
    for sx in (-1, 1):    # livro aberto
        cl.beam([P(-.3 + sx * .085, 4.76, .94 + .003 * sx), P(-.3 + sx * .085, 5.0, .94 + .003 * sx)], (.165, .024), 0, up=(Z - X * .12 * sx).normalized())
    # retabulo com o vitral, e o biombo baixo com passagem a direita
    for k in range(9):
        x = -.96 + .24 * k
        wd.beam([P(x, s - .02, 0), P(x, s - .02, 2.12 + .22 * math.cos(x * 1.5))], (.236, .08 + .008 * (k % 2)), 7, up=Y)
    front = P(0, s - .075, 0)
    path = arch(front, X, .47, .98, 2.02)
    glass_arch(vt, front, X, -Y, .47, .98, 2.02, .004)
    for a, b in zip(path, path[1:]):
        mt.beam([a, b], (.07, .05), 4, up=Y)
    mt.beam([P(-.52, s - .08, .97), P(.52, s - .08, .97)], (.07, .07), 4, up=Y)
    for x0, x1 in ((-RW + .01, -1.09), (1.09, 1.75), (3.05, RW - .01)):
        k = max(1, round((x1 - x0) / .22))
        w = (x1 - x0) / k
        for i in range(k):
            wd.beam([P(x0 + w * (i + .5), s, 0), P(x0 + w * (i + .5), s, 1.12)], (w - .008, .05), 1, up=Y)
        wd.beam([P(x0, s, 1.15), P(x1, s, 1.15)], (.14, .08), 7, up=Z)
    # barco de promessa pendurado no meio da nave, e a corda do sino
    c = P(0, 2.4, 2.3)
    toy_boat(cl, c, Y, 2.0, 5)
    for y in (-.22, .2): cl.tube([c + P(0, y, .06), c + P(0, y * .5, RH - 2.3)], .008, 7, n=4)
    c = P(-1.35, .3, 0)
    cl.tube([c + Z * .85, c + Z * RH], .02, 7, n=6)
    cl.tube([c + Z * .72, c + Z * .8, c + Z * 1.02, c + Z * 1.06], [.03, .045, .04, .02], 4, n=8)
    # pia de agua benta perto da porta
    c = P(1.35, .35, 0)
    st.tube([c, c + Z * .06, c + Z * .12, c + Z * .7, c + Z * .8, c + Z * .92], [.19, .19, .09, .08, .2, .24], 0, n=12)
    cl.tube([c + Z * .915, c + Z * .925], .19, 5, n=12)
    # cozinha: bancada com azulejo e fogao de ferro
    az = tex(m, "azulejo")
    skin(az, P(-RW + .035, 0, 0), Y, X, lambda z: 5.75, lambda z: 6.95, heights(.8, 1.5))
    block(tex(m, "tijolo"), P(-RW + .02, 5.75, 0), P(-RW + .62, 6.9, .8), "-z-x+z")
    wd.beam([P(-RW + .34, 5.71, .84), P(-RW + .34, 6.94, .84)], (.68, .07), 0, up=Z)
    c = P(-RW + .34, 6.05, .876)
    mt.tube([c, c + Z * .1, c + Z * .14], [.13, .15, .13], 2, n=11)
    c = P(-RW + .34, 6.6, .876)
    pa = tex(m, "palhinha")
    pa.tube([c, c + Z * .06, c + Z * .13], [.13, .17, .19], 3, n=11)
    for k, row in enumerate((4, 6, 4)):
        a = k * 2.1
        cl.tube([c + P(.08 * math.cos(a), .08 * math.sin(a), h) for h in (.1, .15, .2)], [.03, .06, .02], row, n=7)
    iron_stove(m, P(-2.1, 8.15, 0))
    # escrivaninha, estante, cama com colcha de retalhos e tapete de palha
    t = P(.1, RD - .36, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            wd.beam([t + P(sx * .5, sy * .2, 0), t + P(sx * .5, sy * .2, .71)], (.07, .07), 2, up=X)
    wd.beam([t + P(-.6, 0, .74), t + P(.6, 0, .74)], (.54, .06), 7, up=Z)
    candle(m, t + P(.45, .08, .772), .18)
    books(cl, rnd, t + P(-.52, .1, 0), t + P(-.15, .1, 0), .772, .2, -Y)
    cl.beam([t + P(.12, -.14, .778), t + P(.12, .1, .778)], (.22, .012), 0, up=Z)
    chair(fu, t + P(.05, -.6, 0), Y)
    c = P(.1, RD - .03, 1.75)
    gold_cross(mt, c - Z * .1, .75)
    bed(fu, cl, RW - 1.2, RW - .06, 6.75, 8.65, 0, (0,) * 3)
    for k in range(5):
        y = 6.88 + .24 * k
        cloth.beam([P(RW - 1.15, y, .57 + .003 * (k % 2)), P(RW - .11, y, .57 + .003 * (k % 2))], (.238, .03), 5, up=Z)
    floor(pa, -.75, 1.05, 6.35, 7.45, .006)
    finish_room("ignatius", m)
