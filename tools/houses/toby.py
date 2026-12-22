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
    for dy, h, row in ((-.12, .32, 4), (.02, .46, 3), (.14, .26, 4)):
        q = P(x0 + .27, fy + dy, .12)
        cl.tube([q, q + Z * h * .35, q + Z * h * .7, q + Z * h], [.05, .075, .045, .006], row, n=6)


def toy_lighthouse(o, c, s=1.0):
    r = lambda z: (.085 - .1 * z) * s
    for k in range(5):
        a, b = k * .08, (k + 1) * .08
        o.tube([c + Z * a * s, c + Z * b * s], [r(a), r(b)], (0, 4)[k % 2], n=10)
    o.tube([c + Z * .4 * s, c + Z * .42 * s], .07 * s, 2, n=10)
    o.tube([c + Z * .42 * s, c + Z * .49 * s], .035 * s, 3, n=8)
    o.tube([c + Z * .49 * s, c + Z * .57 * s], [.055 * s, .008], 4, n=10)


def toby_inside(rnd):
    """Dentro do Toby: lareira com cadeira de balanco, a lente velha do farol, escrivaninha com o diario, carta nautica e cama."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela", "pedra")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(-.1, .38)], .85, 1.55)
    fireplace(m, 2.5)
    toy_lighthouse(cl, P(-RW + .32, 2.0, 1.16), 1.0)
    toby_shelf = P(-RW + .3, 2.95, 1.16)
    for k, row in enumerate((4, 5, 3)):
        cl.beam([toby_shelf + P(0, k * .055, 0), toby_shelf + P(0, k * .055, .24 - .02 * k)], (.17, .048), row, up=Y)
    c = P(-1.65, 2.5, 0)
    for r, row, h in ((.95, 4, .006), (.76, 0, .01), (.56, 4, .014), (.34, 0, .018)):
        cl.tube([c, c + Z * h], r, row, n=20)
    rocker(fu, cl, P(-1.6, 2.35, .018), (-X + Y * .1).normalized(), 5)
    # lente velha do farol num pedestal, no canto do fundo
    q = P(-RW + .75, RD - .7, 0)
    fu.tube([q, q + Z * .1], .42, 3, n=12)
    fu.tube([q + Z * .1, q + Z * .62], [.26, .2], 3, n=10)
    fu.tube([q + Z * .62, q + Z * .7], .36, 1, n=12)
    for k, r in enumerate((.2, .26, .3, .32, .3, .26, .2)):   # aneis de vidro e latao
        z = .73 + k * .115
        cl.tube([q + Z * z, q + Z * (z + .05), q + Z * (z + .1)], [r - .03, r, r - .03], 0 if k % 2 else 5, n=14)
        cl.tube([q + Z * (z - .012), q + Z * (z + .004)], r - .005, 3, n=14)
    cl.tube([q + Z * 1.53, q + Z * 1.58, q + Z * 1.68], [.22, .2, .03], 3, n=12)
    # escrivaninha embaixo da janela da direita: diario, tinteiro, lampiao e luneta de mao
    dx, y0, y1 = RW - .36, .85, 2.3
    for y in (y0 + .07, y1 - .07):
        for s in (-.22, .22):
            fu.beam([P(dx + s, y, 0), P(dx + s, y, .72)], (.07, .07), 3, up=X)
    for k in range(3):
        fu.beam([P(dx - .2 + k * .2, y0, .75), P(dx - .2 + k * .2, y1, .75)], (.192, .055), (1, 4, 0)[k], up=Z)
    b = P(dx - .06, 1.55, .78)
    cl.beam([b - Y * .23, b + Y * .23], (.32, .018), 4, up=Z)
    for s in (-1, 1):
        cl.beam([b + Y * s * .11 - Y * .1 + Z * .02, b + Y * s * .11 + Y * .1 + Z * .02], (.28, .03), 0, up=Z)
    cl.tube([P(dx + .08, 1.98, .776), P(dx + .08, 1.98, .85)], .045, 5, n=8)
    fu.tube([P(dx + .08, 1.98, .82), P(dx + .02, 2.05, 1.04)], .008, 0, n=4)
    cl.tube([P(dx - .08, 1.05, .82), P(dx + .1, 1.2, .82)], .036, 3, n=8)
    cl.tube([P(dx + .1, 1.2, .82), P(dx + .22, 1.3, .82)], .046, 4, n=8)
    h = P(dx + .08, 2.16, .776)
    cl.tube([h, h + Z * .05], .075, 3, n=8)
    cl.tube([h + Z * .05, h + Z * .2], .055, 0, n=8)
    cl.tube([h + Z * .2, h + Z * .24, h + Z * .29], [.075, .06, .015], 3, n=8)
    stool(fu, P(dx - .62, 1.55, 0))
    # cama no canto do fundo, a direita, e a carta nautica em cima dela
    bed(fu, cl, RW - 1.3, RW - .06, RD - 2.05, RD - .06, 0, (4, 0, 4, 0, 4))
    ch = P(RW - .68, RD - 2.38, 0)
    fu.beam([ch, ch + Z * .4], (.84, .42), 3, up=Y)
    fu.beam([ch + Z * .4, ch + Z * .48], (.88, .46), 5, up=Y)
    c = P(1.85, RD, 1.72)
    fu.beam([c + P(-.8, -.016, 0), c + P(.8, -.016, 0)], (1.06, .024), 3, up=Y)
    inner_flat(cl, P(c.x, RD, 0), X, -Y, .74, c.z - .47, c.z + .47, .034, 0)
    for z in (-.3, 0, .3):   # mar em tres faixas, para a textura nao esticar
        inner_flat(cl, P(c.x, RD, 0), X, -Y, .68, c.z + z - .135, c.z + z + .135, .04, 5)
    def land(pts, row, k):
        cl.solid([c + P(a, -.044 - .004 * k, b) for a, b in pts], [tuple(range(len(pts)))], [[(a, tv(row, .5 + b)) for a, b in pts]])
        cl.bm.faces.ensure_lookup_table()
        f = cl.bm.faces[-1]
        f.normal_update()
        if f.normal.dot(-Y) < 0: f.normal_flip()
    coast = [(-6, -42), (1, -40), (8, -36), (24, -35), (32, -29), (27, -24), (22, -20), (25, -10), (33, -5), (28, 0), (27, 8), (21, 14), (16, 21), (14, 27),
             (8, 33), (6, 42), (-4, 41), (-12, 36), (-20, 32), (-31, 26), (-36, 18), (-42, 12), (-43, -5), (-32, -12), (-35, -20), (-30, -31), (-15, -33)]
    to = lambda x, z, k=1.0: (-.12 + .0099 * (-5 + (x + 5) * k), -.0099 * (-2 + (z + 2) * k))   # a ilha de verdade, com o norte para cima
    land([to(x, z) for x, z in coast], 3, 0)
    land([to(x, z, .74) for x, z in coast], 6, 1)
    land([to(41 + 9 * math.cos(a * .785), 31 + 9 * math.sin(a * .785)) for a in range(8)], 3, 0)
    land([to(38.5, 35), to(43.5, 35), to(42.5, 21), to(39.5, 21)], 4, 1)
    land([to(38.5, 21), to(43.5, 21), to(41, 15)], 0, 1)
    # barometro e boia na parede da porta
    q = P(1.35, .02, 1.62)
    fu.tube([q, q + Y * .04], .17, 3, n=12)
    cl.tube([q + Y * .04, q + Y * .05], .13, 0, n=12)
    cl.beam([q + P(0, .056, -.02), q + P(.05, .056, .08)], (.016, .006), 4, up=Y)
    k = P(-1.5, .08, 1.6)
    ring = [k + P(.26 * math.cos(i * math.pi / 8), 0, .26 * math.sin(i * math.pi / 8)) for i in range(16)]
    cl.tube(ring, .06, 0, n=8, closed=True)
    for j in range(4):
        i = 2 + 4 * j
        d = (ring[(i + 1) % 16] - ring[i - 1]).normalized()
        cl.tube([ring[i] - d * .055, ring[i] + d * .055], .068, 4, n=8)
    finish_room("toby", m)
