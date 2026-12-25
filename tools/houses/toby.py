"""Toby Wren, o faroleiro: chale de pedra caiada ao lado do farol, com empenas de pedra passando do telhado e terraco de
mureta. masonry() e quoins() servem para as outras casas de pedra.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def masonry(g, rnd, base, along_, n, lo, hi, top, holes=(), rows=(0,), course=.235):
    """Parede de blocos de pedra em fiadas: lo(z) e hi(z) dizem de onde ate onde ela vai na altura z; atras das juntas ha um
    fundo cinza. holes: (t0, t1, z0, z1) ao longo de along_."""
    p = lambda t, h, d: base + along_ * t + n * d + Z * h
    k = 0
    while k * course < top - .04:
        zb, zt = k * course, min((k + 1) * course, top)
        zc = (zb + zt) / 2
        k += 1
        lb, lt, hb, ht = lo(zb), lo(zt), hi(zb), hi(zt)
        if hb - lb < .12: break
        if ht - lt < .04: lt = ht = (lt + ht) / 2
        cuts = [(lb, hb)]
        for t0, t1, z0, z1 in holes:
            if z0 - .1 < zc < z1 + .1:
                cuts = [c for q in cuts for c in ((q[0], min(q[1], t0 - .009)), (max(q[0], t1 + .009), q[1])) if c[1] - c[0] > .04]   # a moldura cobre a beirada
        for c0, c1 in cuts:
            a0 = max(c0, lt) if c0 == lb else c0
            b0 = min(c1, ht) if c1 == hb else c1
            if b0 - a0 > .05:
                g.beam([p(a0 + .01, zc, -.02), p(b0 - .01, zc, -.02)], (zt - zb, .05), 1, up=n)
            t = c0
            while t < c1 - .01:
                e = t + rnd.uniform(.3, .58)
                if c1 - e < .2: e = c1
                a, b = t + (.005 if t > c0 else 0), e - (.005 if e < c1 else 0)
                a1 = min(max(lt, a), b - .02) if t == c0 and c0 == lb else a
                b1 = max(min(ht, b), a + .02) if e == c1 and c1 == hb else b
                d = .03 + rnd.uniform(0, .018)
                T.panel(g, (p(a1, zt - .005, d), p(a, zb + .005, d)), (p(b1, zt - .005, d), p(b, zb + .005, d)), n, .05, rnd.choice(rows))
                t = e


def quoins(st, rnd, x, y, sx, sy, top, course=.235, rows=(0, 2, 4)):
    """Pedras de quina, com o lado comprido trocando a cada fiada. x, y: a quina; sx, sy: para fora."""
    k = 0
    while k * course < top - .04:
        zb, zt = k * course, min((k + 1) * course, top)
        a, b = (.44, .26) if k % 2 else (.26, .44)
        st.beam([P(x + sx * (.085 - a / 2), y + sy * (.085 - b / 2), zb + .01), P(x + sx * (.085 - a / 2), y + sy * (.085 - b / 2), zt - .001)],
                (a, b), rnd.choice(rows), up=Y)
        k += 1


def toby_roof_z(y):
    yc = (Y0 + Y1) / 2
    return RIDGE + .13 - (RIDGE - EAVE) / ((Y1 - Y0) / 2) * abs(y - yc)


def toby_body(m, rnd):
    wl, paint, st, rf, trim = m["paredes"], m["janela"], m["pedra"], m["telhado"], m["beiral"]
    d0, d1, dz = DOOR
    yc, slope, up = (Y0 + Y1) / 2, (RIDGE - EAVE) / ((Y1 - Y0) / 2), .2
    pz = lambda y: toby_roof_z(y) + up     # alto da empena
    flat = lambda z: -W, lambda z: W
    masonry(wl, rnd, P(0, Y0, 0), X, -Y, *flat, toby_roof_z(Y0) - .04, [(d0, d1, -1, dz)] + [(x - h, x + h, z0, z1) for x, h, z0, z1 in WIN_FRONT])
    x, h, z0, z1 = WIN_BACK
    masonry(wl, rnd, P(0, Y1, 0), X, Y, *flat, toby_roof_z(Y1) - .04, [(x - h, x + h, z0, z1)])
    window(paint, P(x, Y1, 0), -X, Y, h, z0, z1)
    lo = lambda z: max(Y0, yc - (pz(yc) - z) / slope)
    hi = lambda z: min(Y1, yc + (pz(yc) - z) / slope)
    for sx, (y, h, z0, z1) in ((1, WIN_RIGHT), (-1, WIN_LEFT)):
        masonry(wl, rnd, P(sx * W, 0, 0), Y, X * sx, lo, hi, 9, [(y - h, y + h, z0, z1)])
        window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
        # miolo da empena acima da parede: passa do telhado e fecha a ponta do beiral
        e = .37
        prof = [(Y0 - .02, 1.98), (Y0 - e, 2.14), (Y0 - e, pz(Y0 - e)), (yc, pz(yc)), (Y1 + e, pz(Y1 + e)), (Y1 + e, 2.14), (Y1 + .02, 1.98)]
        st.loft([[P(sx * q, a, b) for a, b in prof] for q in (W - .24, W - .004)], 2)
        c = math.cos(math.atan(slope))
        st.beam([P(sx * (W - .07), Y0 - e - .06, pz(Y0 - e - .06) + .04), P(sx * (W - .07), yc, pz(yc) + .04), P(sx * (W - .07), Y1 + e + .06, pz(Y1 + e + .06) + .04)],
                [(.1, .38), (.1 / c, .38), (.1, .38)], 0, up=X)
    quoins(st, rnd, W, Y0, 1, -1, 2.1)
    quoins(st, rnd, -W, Y0, -1, -1, 2.1)
    quoins(st, rnd, W, Y1, 1, 1, 2.1)
    quoins(st, rnd, -W, Y1, -1, 1, 2.1)
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, 2.2)
    door(paint)
    ridge = P(0, yc, RIDGE + .14)
    x0, x1 = -W + .22, W - .22
    for s in (-1, 1):
        y = (Y0 if s < 0 else Y1) + s * .3
        eave = P(0, y, toby_roof_z(y) + .01)
        us = (ridge - eave).normalized()
        nrm = V((0, s * abs(us.z), abs(us.y))).normalized()
        shingles(rf, rnd, eave, us, nrm, (ridge - eave).length, axis=X, span=(x0, x1), cross=s > 0)
        trim.beam([eave - us * .025 + nrm * .06 + X * x0, eave - us * .025 + nrm * .06 + X * x1], (.05, .18), 0, up=nrm)
    rf.tube([ridge + Z * .07 + X * x0, ridge + Z * .07 + X * x1], .085, 2, n=8)


def toby_wall(m, rnd):
    """Mureta de pedra do terraco, com laje por cima, aberta na escada."""
    st = m["pedra"]
    for a, b, out in ((P(-W - .14, .06, 0), P(-.8, .06, 0), -Y), (P(.8, .06, 0), P(W + .14, .06, 0), -Y), (P(W + .02, .2, 0), P(W + .02, Y0 - .1, 0), X),
                      (P(-W - .02, Y0 - .1, 0), P(-W - .02, .2, 0), -X)):
        stones(st, rnd, a, b, out, z0=-.06, z1=.78, course=.21)
        d = (b - a).normalized()
        lift = Z * (.83 + (.005 if out.y == 0 else 0))
        e = .05 if out.y == 0 else .056     # a ponta passa 6 mm da laje do lado
        st.beam([a - d * e + lift, b + d * e + lift], (.34, .09), 0, up=Z)


def spyglass(g, o, c, d, legs=1.05, size=1.0):
    """Luneta de latao num tripe. c: no chao; d: para onde aponta."""
    top = c + Z * legs
    for k in range(3):
        a = math.atan2(d.y, d.x) + math.pi / 3 + k * 2 * math.pi / 3
        g.beam([c + P(math.cos(a), math.sin(a), 0) * .34 * size, top], (.05, .04), 3, up=P(-math.sin(a), math.cos(a), 0))
    o.tube([top - Z * .06, top + Z * .1], [.055, .045], 2, n=8)
    q = top + Z * .14
    at_ = lambda t: q + d * t * size
    o.tube([at_(-.42), at_(-.12)], .05 * size, 3, n=10)
    o.tube([at_(-.14), at_(.28)], .068 * size, 4, n=10)
    o.tube([at_(.26), at_(.62)], .085 * size, 3, n=10)
    for t, r in ((-.44, .062), (-.13, .076), (.27, .094), (.62, .1)):
        o.tube([at_(t - .02), at_(t + .02)], r * size, 1 if t > .5 else 3, n=10)
    o.tube([at_(.63), at_(.645)], .08 * size, 5, n=10)


def toby_things(g, o, rnd):
    spyglass(g, o, P(1.45, .68, 0), P(.12, -.95, .16).normalized())
    b = P(1.4, Y0 - .22, 0)     # banco embaixo da janela
    for sx in (-1, 1):
        g.beam([b + P(sx * .4, 0, 0), b + P(sx * .4, 0, .4)], (.07, .24), 3, up=Y)
    g.beam([b + P(-.54, 0, .425), b + P(.54, 0, .425)], (.3, .05), 1, up=Z)
    # sino do lado da porta
    q = P(.76, Y0 - .06, 1.92)
    g.beam([q, q - Y * .34], (.06, .06), 3, up=Z)
    g.beam([q - Z * .28 + Y * .0, q - Y * .26 - Z * .02], (.045, .045), 3, up=X)
    s = q - Y * .27
    o.tube([s - Z * .03, s - Z * .08, s - Z * .12, s - Z * .2, s - Z * .25], [.02, .04, .075, .09, .125], 3, n=10)
    o.tube([s - Z * .2, s - Z * .31], [.012, .03], 2, n=6)
    # cata-vento de peixe no alto da empena da esquerda
    h = P(-W + .07, (Y0 + Y1) / 2, RIDGE + .42)
    o.tube([h - Z * .05, h + Z * .06], [.07, .04], 3, n=8)
    o.tube([h, h + Z * .72], .018, 2, n=5)
    h += Z * .6
    d = P(.8, .6, 0)
    o.beam([h - d * .3, h - d * .16, h + d * .02, h + d * .2, h + d * .3], [(.03, .02), (.15, .03), (.19, .03), (.05, .02), (.2, .02)], 3, up=d.cross(Z))
    # boia na empena que olha para a torre
    x, y, z = W + .11, 4.35, 1.3
    ring = [P(x, y + .25 * math.cos(k * math.pi / 8), z + .25 * math.sin(k * math.pi / 8)) for k in range(16)]
    o.tube(ring, .06, 0, n=8, closed=True)
    for k in range(4):
        i = 2 + 4 * k
        d = (ring[(i + 1) % 16] - ring[i - 1]).normalized()
        o.tube([ring[i] - d * .055, ring[i] + d * .055], .068, 4, n=8)


def toby_dress(o, rnd):
    pot(o, rnd, P(-1.98, .42, 0))
    for x, h, z0, z1 in WIN_FRONT:
        flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)


def fireplace(m, fy):
    """Lareira de pedra na parede da esquerda, com o fogo aceso. fy: o meio dela."""
    st, fu, cl = m["pedra"], m["moveis"], m["pano"]
    x0 = -RW
    for s in (-1, 1):
        for k in range(3):
            e = .02 * (k % 2)
            st.beam([P(x0 + .25 + e / 2, fy + s * .4, .17 + k * .335), P(x0 + .25 + e / 2, fy + s * (.73 + e), .17 + k * .335)], (.5 + e, .325), (0, 4, 2)[(k + (s > 0)) % 3], up=Z)
    cl.beam([P(x0 + .02, fy, .5), P(x0 + .06, fy, .5)], (.9, 1.0), 2, up=Z)
    cl.beam([P(x0 + .24, fy - .4, .02), P(x0 + .24, fy + .4, .02)], (.46, .06), 2, up=Z)
    st.beam([P(x0 + .74, fy - .75, .0285), P(x0 + .74, fy + .75, .0285)], (.44, .045), 2, up=Z)
    fu.beam([P(x0 + .3, fy - .9, 1.09), P(x0 + .3, fy + .9, 1.09)], (.62, .14), 3, up=Z)
    for k in range(4):
        h, e = (RH - 1.17) / 4, .02 * (k % 2)
        for a, b in (((-.6, .1), (.1, .6)) if k % 2 else ((-.6, .6),)):
            st.beam([P(x0 + .19 + e / 2, fy + a + .006, 1.17 + h * (k + .5)), P(x0 + .19 + e / 2, fy + b - .006, 1.17 + h * (k + .5))], (.38 + e, h - .012), (0, 4, 2, 6)[(k + (a > 0)) % 4], up=Z)
    cl.beam([P(x0 + .18, fy, 1.17), P(x0 + .18, fy, RH - .01)], (1.1, .3), 2, up=X)
    for s in (-1, 1):
        fu.tube([P(x0 + .24, fy + s * .24, .09), P(x0 + .3, fy - s * .2, .13 + .03 * s)], .05, 3, n=6)
    flame(m, P(x0 + .27, fy, .1), .55)


def toy_lighthouse(o, c, s=1.0):
    r = lambda z: (.085 - .1 * z) * s
    for k in range(5):
        a, b = k * .08, (k + 1) * .08
        o.tube([c + Z * a * s, c + Z * b * s], [r(a), r(b)], (0, 4)[k % 2], n=10)
    o.tube([c + Z * .4 * s, c + Z * .42 * s], .07 * s, 2, n=10)
    o.tube([c + Z * .42 * s, c + Z * .49 * s], .035 * s, 3, n=8)
    o.tube([c + Z * .49 * s, c + Z * .57 * s], [.055 * s, .008], 4, n=10)


def old_lens(m, q):
    """A lanterna velha da torre, aposentada: redoma de vidro entre aros e barras de latao, alca em cima e uma vela grossa acesa,
    sobre um caixote de tabuas."""
    fu, gl, mt = m["moveis"], m.setdefault("copo", S.Mesh()), tex(m, "metais")
    for k in range(3):
        fu.beam([q + P(-.29, -.195 + .195 * k, .21), q + P(.29, -.195 + .195 * k, .21)], (.4, .19), (1, 4, 1)[k], up=Y)
    for s in (-1, 1):
        fu.beam([q + P(s * .3, -.31, .21), q + P(s * .3, .31, .21)], (.44, .04), 3, up=X)
    fu.beam([q + P(-.35, 0, .45), q + P(.35, 0, .45)], (.7, .06), 3, up=Z)
    shape = ((.20, .60), (.30, .74), (.345, .95), (.345, 1.10), (.30, 1.31), (.20, 1.45))     # raio, altura do vidro
    mt.tube([q + Z * z for z in (.48, .52, .55, .60)], [.31, .31, .24, .22], 1, n=14)        # pe
    gl.tube([q + Z * z for r, z in shape], [r for r, z in shape], 0, n=14)
    for r, z in ((.31, .74), (.31, 1.31)):                                                       # aros, vazados
        mt.tube([q + Z * z + P(math.cos(a), math.sin(a), 0) * r for a in (2 * math.pi * k / 14 for k in range(14))], .026, 1, n=6, closed=True)
    for k in range(4):                                                                            # barras
        a = k * math.pi / 2 + .5
        d = P(math.cos(a), math.sin(a), 0)
        mt.tube([q + d * (r + .006) + Z * z for r, z in shape], .015, 1, n=5)
    mt.tube([q + Z * z for z in (1.45, 1.50, 1.58, 1.64)], [.225, .24, .13, .05], 1, n=14)      # tampa
    mt.tube([q + Z * 1.72 + (X * math.cos(a) + Z * math.sin(a)) * .10 for a in (2 * math.pi * k / 12 for k in range(12))], .018, 1, n=6, closed=True)   # alca
    m["pano"].tube([q + Z * .58, q + Z * .88], .10, 0, n=10)
    flame(m, q + Z * .885, .27)


def toby_inside(rnd):
    """Dentro do Toby: lareira com cadeira de balanco, a lente velha do farol, escrivaninha com o diario, carta nautica e cama."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela", "pedra")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(-.1, .38)], .85, 1.55)
    fireplace(m, 2.5)
    toy_lighthouse(cl, P(-RW + .3, 1.75, 1.16), 1.0)       # dos lados da chamine, que ocupa o meio da prateleira
    toby_shelf = P(-RW + .3, 3.25, 1.16)
    for k, row in enumerate((4, 5, 3)):
        lying_book(m, toby_shelf + P(.05, .02 * (k % 2) - .014, .004 + .062 * k), Y, .28 - .02 * k, .2 - .01 * k, .06, (0, 1, 3)[k])
    c = P(-1.2, 2.5, 0)                 # o tapete comeca depois da pedra da lareira
    for r, row, h in ((.95, 4, .006), (.76, 0, .01), (.56, 4, .014), (.34, 0, .018)):
        cl.tube([c, c + Z * h], r, row, n=20)
    rocker(fu, cl, P(-1.2, 2.4, .018), (-X + Y * .1).normalized(), 5)
    # lente velha do farol num pedestal, no canto do fundo
    q = P(-RW + .75, RD - .7, 0)
    old_lens(m, q)
    # escrivaninha embaixo da janela da direita: diario, tinteiro, lampiao e luneta de mao
    dx, y0, y1 = RW - .36, .85, 2.3
    for y in (y0 + .07, y1 - .07):
        for s in (-.22, .22):
            fu.beam([P(dx + s, y, 0), P(dx + s, y, .72)], (.07, .07), 3, up=X)
    for k in range(3):
        fu.beam([P(dx - .2 + k * .2, y0, .75), P(dx - .2 + k * .2, y1, .75)], (.192, .055), (1, 4, 0)[k], up=Z)
    b = P(dx - .06, 1.55, .78)
    open_book(m, b - Z * .003, -Y, X, .46, .32)
    lathe(tex(m, "objetos"), P(dx + .08, 1.98, .776), [(.056, 0), (.056, .045), (.026, .062), (.026, .078)], tira(GLAZE, FLORAL), 8)
    fu.tube([P(dx + .08, 1.98, .82), P(dx + .02, 2.05, 1.04)], .008, 0, n=4)
    cl.tube([P(dx - .08, 1.05, .82), P(dx + .1, 1.2, .82)], .036, 3, n=8)
    cl.tube([P(dx + .1, 1.2, .82), P(dx + .22, 1.3, .82)], .046, 4, n=8)
    h = P(dx + .08, 2.16, .776)
    oil_lamp(m, h, 1.08)
    stool(fu, P(dx - .62, 1.55, 0))
    # cama no canto do fundo, a direita, e a carta nautica em cima dela
    bed(fu, cl, RW - 1.3, RW - .06, RD - 2.05, RD - .06, 0, tex(m, "colcha_toby"))
    ch = P(RW - .68, RD - 2.38, 0)
    chest(m, ch, X, .84, .42)
    c = P(1.85, RD, 1.72)
    fu.beam([c + P(-.8, -.016, 0), c + P(.8, -.016, 0)], (1.06, .024), 3, up=Y)
    poster(m, c - Y * .034, -Y, Z, 1.48, .95, "carta")
    # barometro e boia na parede da porta
    q = P(1.35, .02, 1.62)
    fu.tube([q, q + Y * .04], .2, 3, n=12)
    dial(m, q + Y * .04, Y, Z, .17)
    k = P(-1.5, .08, 1.6)
    ring = [k + P(.26 * math.cos(i * math.pi / 8), 0, .26 * math.sin(i * math.pi / 8)) for i in range(16)]
    cl.tube(ring, .06, 0, n=8, closed=True)
    for j in range(4):
        i = 2 + 4 * j
        d = (ring[(i + 1) % 16] - ring[i - 1]).normalized()
        cl.tube([ring[i] - d * .055, ring[i] + d * .055], .068, 4, n=8)
    finish_room("toby", m)
