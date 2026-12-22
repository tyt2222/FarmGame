"""Granny Cecily e Jake: cumeeira de lado a lado, sotao e jardim cercado.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


# ------------------------------------------------------------------ casa da Granny Cecily e do Jake (cumeeira de lado a lado)
def cz(y):
    """Face de baixo do telhado em y: uma agua comprida desce por cima da varanda, a outra e curta, atras."""
    return RIDGE + .13 - PITCH * abs(y - RIDGE_Y)


def boards(g, rnd, base, along_, n, lo, hi, k0, top, holes=()):
    """Parede de tabuas deitadas com as pontas cortadas: lo(z) e hi(z) dizem de onde ate onde vai a fileira na altura z.
    holes: (t0, t1, z0, z1) ao longo de along_."""
    k = k0
    while True:
        z = .13 + k * .235
        zb, zt = z - .125, z + .125
        depth, e = .03 + .004 * (k % 2), .03 * (k % 2)
        k += 1
        if z > top or hi(zb) - lo(zb) < .16: break
        lb, lt, hb, ht = lo(zb) + e, lo(zt) + e, hi(zb) - e, hi(zt) - e
        if ht - lt < .02: lt = ht = (lt + ht) / 2
        cuts = [(lb, hb)]
        for t0, t1, z0, z1 in holes:
            if z0 - .1 < z < z1 + .1:
                cuts = [c for p in cuts for c in ((p[0], min(p[1], t0 - e / 5)), (max(p[0], t1 + e / 5), p[1])) if c[1] - c[0] > .02]
        for c0, c1 in cuts:
            for a, b in T.split(c0, c1, rnd):
                a1 = min(lt, b - .01) if a == lb else a
                b1 = max(ht, a + .01) if b == hb else b
                p = lambda t, h: base + along_ * t + n * depth + Z * h
                T.panel(g, (p(a1, zt - .003), p(a, zb + .003)), (p(b1, zt - .003), p(b, zb + .003)), n, .05, rnd.choice(ROWS))


def cecily_body(m, rnd):
    wl, paint, g = m["paredes"], m["janela"], m["estrutura"]
    d0, d1, dz = DOOR
    keep = T.WALL_ROWS, ROWS, T.RIDGE
    T.WALL_ROWS, T.RIDGE = (0,), 9.0
    globals()["ROWS"] = (0,)
    t = lambda x: (x + W) / (2 * W)
    T.wall(wl, rnd, P(-W, Y0, 0), P(W, Y0, 0), -Y, lambda _: cz(Y0) - .02,
           [(t(d0), t(d1), -1, dz)] + [(t(x - h), t(x + h), z0, z1) for x, h, z0, z1 in WIN_FRONT])
    bx, bh, bz0, bz1 = WIN_BACK
    T.wall(wl, rnd, P(W, Y1, 0), P(-W, Y1, 0), Y, lambda _: cz(Y1) - .02, [(t(-bx - bh), t(-bx + bh), bz0, bz1)])
    lo = lambda z: max(Y0, RIDGE_Y - (RIDGE + .13 - z) / PITCH)
    hi = lambda z: min(Y1, RIDGE_Y + (RIDGE + .13 - z) / PITCH)
    for sx, wins in ((1, WIN_RIGHT), (-1, WIN_LEFT)):
        boards(m["oitao"], rnd, P(sx * W, 0, 0), Y, X * sx, lo, hi, 0, 9, [(y - h, y + h, z0, z1) for y, h, z0, z1 in wins])
        for y, h, z0, z1 in wins:
            window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
            paint.beam([P(sx * (W - .06), y, z0 - .15), P(sx * (W - .06), y, z1 + .15)], (2 * h + .3, .02), 2, up=X)
        corner(g, sx, Y0, -1, cz(Y0) - .16)
        corner(g, sx, Y1, 1, cz(Y1) - .16)
    T.WALL_ROWS, globals()["ROWS"], T.RIDGE = keep
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    window(paint, P(bx, Y1, 0), -X, Y, bh, bz0, bz1)
    dark_inside(paint, Y0 + .09, Y1 - .09, W - .1, 2.58)
    door(paint)


def cecily_slope(rf, trim, rnd, eave, ridge, cross):
    up_slope = (ridge - eave).normalized()
    nrm = V((0, (1 if cross else -1) * abs(up_slope.z), abs(up_slope.y))).normalized()
    x0, x1 = -W - OVER, W + OVER
    shingles(rf, rnd, eave, up_slope, nrm, (ridge - eave).length, axis=X, span=(x0, x1), cross=cross)
    trim.beam([eave - up_slope * .025 + nrm * .07 + X * x0, eave - up_slope * .025 + nrm * .07 + X * x1], (.05, .22), 0, up=nrm)
    return eave + nrm * .07 - up_slope * .058, abs(nrm.z)


def cecily_roof(m, rnd):
    rf, trim = m["telhado"], m["beiral"]
    y0, y1 = -.4, Y1 + .4
    ridge = P(0, RIDGE_Y, RIDGE + .14)
    a, cos = cecily_slope(rf, trim, rnd, P(0, y0, cz(y0) + .01), ridge, False)
    b, _ = cecily_slope(rf, trim, rnd, P(0, y1, cz(y1) + .01), ridge, True)
    for xx in (-W - OVER - .022, W + OVER + .022):
        trim.beam([a + X * xx, ridge + Z * (.07 / cos) + X * xx, b + X * xx], [(.22, .05), (.22 / cos, .05), (.22, .05)], 0, up=X)
    rf.tube([ridge + Z * .09 - X * (W + OVER + .03), ridge + Z * .09 + X * (W + OVER + .03)], .095, ROOF[0], n=8)


def dormer(m, rnd):
    """O sotao do Jake: janela saindo da agua da frente, com paredinhas dos lados e telhadinho de duas aguas."""
    wl, g, paint, rf, trim = m["paredes"], m["estrutura"], m["janela"], m["telhado"], m["beiral"]
    cx, half, yf, zw, sl = DORMER
    top = zw + sl * half                                  # face de baixo na cumeeira dela
    meet = lambda z: RIDGE_Y - (RIDGE + .13 - z) / PITCH  # onde o telhado grande chega a altura z
    z0, z1, h = zw - .59, zw - .16, .27
    keep = ROWS
    globals()["ROWS"] = (0,)
    side = lambda z: min(half, max(0, (top - z) / sl))
    boards(wl, rnd, P(cx, yf, 0), X, -Y, lambda z: -side(z), side, 11, 9, [(-h, h, z0, z1)])
    for sx in (-1, 1):
        boards(wl, rnd, P(cx + sx * half, 0, 0), Y, X * sx, lambda z: yf + .01, lambda z: max(meet(z) + .12, yf + .3), 11, zw - .1)
        g.beam([P(cx + sx * (half + .035), yf + .03, zw - .115), P(cx + sx * (half + .035), meet(zw - .1) + .1, zw - .115)], (.2, .062), 3, up=X)  # friso
        g.beam([P(cx + sx * (half + .02), yf - .02, cz(yf) - .05), P(cx + sx * (half + .02), yf - .02, zw - .05)], (.13, .13), 3, up=Y)
    globals()["ROWS"] = keep
    window(paint, P(cx, yf, 0), X, -Y, h, z0, z1)
    paint.beam([P(cx, yf + .07, z0 - .1), P(cx, yf + .07, z1 + .15)], (2 * h + .3, .02), 2, up=Y)
    ridge, over, s0, s1 = P(cx, 0, top + .01), .17, yf - .24, meet(top) + .02
    ends = []
    for s in (-1, 1):
        eave = P(cx + s * (half + over), 0, zw + .01 - over * sl)
        us = (ridge - eave).normalized()
        nrm = V((s * abs(us.z), 0, abs(us.x))).normalized()
        shingles(rf, rnd, eave, us, nrm, (ridge - eave).length, span=(s0, s1))
        e = eave - us * .02 + nrm * .055
        trim.beam([e + Y * s0, e + Y * (meet(eave.z) - .02)], (.045, .17), 0, up=nrm)
        ends.append(eave + nrm * .055 - us * .046)
    c = abs(nrm.z)
    yy = Y * (s0 - .02)
    trim.beam([ends[0] + yy, ridge + Z * (.055 / c) + yy, ends[1] + yy], [(.17, .045), (.17 / c, .045), (.17, .045)], 0, up=Y)
    rf.tube([ridge + Z * .075 + Y * (s0 - .028), ridge + Z * .075 + Y * (s1 + .05)], .075, ROOF[0], n=8)


def stone_stack(st, rnd, yc):
    """Chamine de pedra por fora da parede +X: larga embaixo, estreita no ombro e passa do telhado."""
    k, z, top = 0, -1.0, RIDGE + .75
    wide = lambda z: .56 if z < 2.0 else max(.33, .56 - .4 * (z - 2.0))
    xc = W + .34
    while z < top:
        h = wide(z)
        w = .6 + .012 * (k % 2)
        cuts = [-h, -h * .3, h * .38, h] if k % 2 else [-h, h * .1, h]
        if h > .5: cuts = [-h, -h * .45, h * .2, h] if k % 2 else [-h, -h * .1, h * .55, h]
        for a, b in zip(cuts, cuts[1:]):
            o = X * rnd.uniform(0, .02)
            st.beam([P(xc, yc + a + .006, z + .1) + o, P(xc, yc + b - .006, z + .1) + o], (w, .188), rnd.choice((0, 2, 4, 6)), up=Z)
        z += .2
        k += 1
    st.beam([P(xc, yc, -.9), P(xc, yc, z - .02)], (.52, .52), 2, up=Y)
    st.beam([P(xc, yc - .42, z + .04), P(xc, yc + .42, z + .04)], (.76, .08), 2, up=Z)
    for d in (-.17, .17):
        st.tube([P(xc, yc + d, z + .08), P(xc, yc + d, z + .3)], [.09, .075], 2, n=8)


def cecily_porch(m, rnd):
    """Varanda debaixo do telhado grande: esteios com maos-francesas, renda de madeira na viga e guarda-corpo em X."""
    g, paint = m["estrutura"], m["janela"]
    zb = cz(.06) - .1
    for x in (-(W - .06), -.92, .92, W - .06):
        g.beam([P(x, .06, .02), P(x, .06, zb)], (.15, .15), 3, up=X)
        g.beam([P(x, .06, 0), P(x, .06, .12)], (.19, .19), 3, up=X)
        for s in (-1, 1):
            if abs(x + s * .3) < W:
                g.beam([P(x, .06 + .008 * s, zb - .42), P(x + s * .3, .06 + .008 * s, zb - .06)], (.07, .07), 3, up=Y)
    g.beam([P(-W - .2, .06, zb), P(W + .2, .06, zb)], (.17, .16), 3, up=Y)
    for x in (-2.2, -1.4, -.5, .5, 1.4, 2.2):
        g.beam([P(x, -.02, cz(-.02) - .1), P(x, Y0 - .06, cz(Y0 - .06) - .1)], (.07, .09), 3, up=Z)
    n = 34
    for i in range(n):  # renda: bicos brancos pendurados na frente da viga
        x = -W - .12 + (2 * W + .24) * (i + .5) / n
        long = .15 if i % 2 else .1
        paint.beam([P(x, -.04, zb + .02), P(x, -.04, zb - .08), P(x, -.04, zb - .08 - long)], [(.15, .02), (.15, .02), (.03, .02)], 0, up=Y)
    paint.beam([P(-W - .16, -.042, zb + .03), P(W + .16, -.042, zb + .03)], (.06, .045), 0, up=Y)
    runs = [(P(-W + .06, .06, 0), P(-.92, .06, 0)), (P(.92, .06, 0), P(W - .06, .06, 0)),
            (P(-W + .06, .06, 0), P(-W + .06, Y0 - .12, 0)), (P(W - .06, .06, 0), P(W - .06, Y0 - .12, 0))]
    for j, (a, b) in enumerate(runs):
        d = (b - a).normalized()
        out = d.cross(Z)
        lift = Z * (.006 if j > 1 else 0.0)
        paint.beam([a + Z * .9 + lift, b + Z * .9 + lift + d * (.04 if j > 1 else 0)], (.11, .05), 0, up=Z)
        paint.beam([a + Z * .16 + lift, b + Z * .16 + lift], (.08, .05), 0, up=Z)
        for i in range(2):
            p, q = a.lerp(b, i / 2), a.lerp(b, (i + 1) / 2)
            paint.beam([p + out * .018 + Z * .18, q + out * .018 + Z * .88], (.05, .03), 0, up=out)
            paint.beam([p - out * .018 + Z * .88, q - out * .018 + Z * .18], (.05, .03), 0, up=out)
        c = (a + b) / 2
        paint.beam([c + Z * .17, c + Z * .89], (.07, .092), 0, up=out)
    for sx in (-1, 1):
        paint.beam([P(sx * (W - .06), Y0 - .12, 0), P(sx * (W - .06), Y0 - .12, .92)], (.09, .09), 0, up=X)


def picket(paint, a, b, end=True):
    """Cerquinha branca de ripas pontudas, na altura da cintura, com um pilar em cada ponta."""
    d = (b - a).normalized()
    out = d.cross(Z)
    low = .006 if abs(d.y) > .5 else 0.0   # na quina as travessas dos dois lados nao ficam no mesmo plano
    for z in (.28, .72):
        paint.beam([a + Z * (z - low), b + Z * (z - low)], (.08, .035), 0, up=out)
    n = max(2, round((b - a).length / .2))
    for i in range(1, n):
        q = a.lerp(b, i / n) + out * .036
        paint.beam([q - Z * .1, q + Z * .87, q + Z * .97], [(.115, .03), (.115, .03), (.015, .03)], 0, up=out)
    for q in (a, b)[:2 if end else 1]:
        if any((q - k).length < .05 for k in POSTS): continue
        POSTS.append(q.copy())
        paint.beam([q - Z * .3, q + Z * 1.02], (.13, .13), 0, up=X)
        paint.tube([q + Z * 1.02, q + Z * 1.06, q + Z * 1.12, q + Z * 1.17], [.095, .095, .07, .01], 0, n=8)


POSTS = []


def rocker(g, o, c, f, row):
    """Cadeira de balanco virada para f, com almofada."""
    s = f.cross(Z)
    q = lambda a, b, z: c + s * a + f * b + Z * z
    for a in (-.24, .24):
        o.tube([q(a, -.36 + .72 * i / 6, .03 + .05 * ((i - 3) / 3) ** 2) for i in range(7)], .022, 2, n=5)
        g.beam([q(a, .2, .05), q(a, .2, .66)], (.05, .05), 3, up=f)
        g.beam([q(a, -.2, .05), q(a, -.22, .5), q(a, -.32, 1.12)], (.05, .05), 3, up=s)
        g.beam([q(a, .25, .68), q(a, -.25, .68)], (.07, .04), 1, up=Z)
    g.beam([q(-.27, 0, .44), q(.27, 0, .44)], (.46, .04), 1, up=Z)
    for k in range(4):
        a = -.15 + .1 * k
        g.beam([q(a, -.225, .5), q(a, -.31, 1.05)], (.045, .025), 1, up=f)
    g.beam([q(-.27, -.315, 1.08), q(.27, -.315, 1.08)], (.12, .04), 3, up=f)
    o.beam([q(-.21, .01, .485), q(.21, .01, .485)], (.38, .05), row, up=Z)
    o.beam([q(-.18, -.225, .72), q(.18, -.225, .72)], (.3, .05), row, up=(f + Z * .15).normalized())


def yarn(o, c, r, row):
    o.tube([c + Z * (r * h) for h in (-.95, -.6, 0, .6, .95)], [r * .3, r * .8, r, r * .8, r * .3], row, n=9)


def toy_boat(o, c, along_, size=1.0, row=4):
    side = along_.cross(Z)
    o.beam([c - along_ * .14 * size, c + along_ * .08 * size, c + along_ * .17 * size], [(.09 * size, .06 * size), (.09 * size, .06 * size), (.015, .05 * size)], row, up=Z)
    o.tube([c + Z * .02, c + Z * .27 * size], .008, 3, n=4)
    o.beam([c - along_ * .06 * size + Z * .06 * size, c - along_ * .025 * size + Z * .25 * size], [(.12 * size, .008), (.02, .008)], 0, up=side)


def cecily_things(g, o, rnd):
    """Varanda da Cecily (balanco, almofada de renda, novelos), as coisas do Jake do lado, jardim com cerquinha."""
    rocker(g, o, P(-1.75, .82, 0), -Y, 4)
    t = P(-1.1, 1.12, 0)   # banquinha com a almofada de renda e os bilros
    g.tube([t, t + Z * .5], [.05, .04], 3, n=6)
    g.tube([t + Z * .5, t + Z * .54], [.22, .22], 1, n=12)
    o.tube([t + P(-.15, 0, .63), t + P(.15, 0, .63)], .085, 5, n=9)
    o.beam([t + P(0, -.05, .725), t + P(0, -.1, .62), t + P(0, -.125, .5)], (.13, .008), 0, up=-Y)
    for k in range(4):
        q = t + P(-.05 + .034 * k, -.13, .5)
        o.tube([q, q - Z * .07], [.006, .011], 3, n=4)
    b = P(-2.35, 1.18, 0)  # cesto de novelos
    o.tube([b, b + Z * .22], [.15, .19], 7, n=10)
    for k, row in enumerate((4, 5, 0, 3)):
        yarn(o, b + P(.08 * math.cos(k * 1.6), .08 * math.sin(k * 1.6), .25 + .02 * (k % 2)), .075, row)
    s = P(1.62, Y0 - .3, 0)  # banco da direita, com uma manta dobrada
    for sx in (-1, 1):
        g.beam([s + P(sx * .4, 0, 0), s + P(sx * .4, 0, .4)], (.07, .26), 3, up=Y)
    g.beam([s + P(-.52, 0, .425), s + P(.52, 0, .425)], (.32, .05), 1, up=Z)
    for k, row in enumerate((6, 0, 4)):
        o.beam([s + P(.12, 0, .465 + .03 * k), s + P(.42, 0, .465 + .03 * k)], (.27, .028), row, up=Z)
    # Jake, na parede da direita: remo encostado, caixa de ferramentas e um barquinho por acabar
    G = -.45
    f = P(W + .62, 3.5, G)
    o.tube([f, f + P(-.44, .02, 1.75)], .028, 3, n=6)
    o.beam([f + P(-.42, .02, 1.68), f + P(-.47, .02, 1.88), f + P(-.56, .02, 2.25)], [(.05, .03), (.17, .03), (.14, .02)], 5, up=X)
    c = P(W + .52, 2.85, G)
    o.beam([c + Z * .0, c + Z * .2], (.28, .5), 4, up=Y)
    o.tube([c + P(0, -.2, .2), c + P(0, -.2, .32), c + P(0, .2, .32), c + P(0, .2, .2)], .014, 2, n=5)
    c = P(W + .55, 2.1, G)
    for d in (-.18, .18):
        g.beam([c + P(-.18, d, .16), c + P(.18, d, .16)], (.06, .32), 3, up=Z)
    toy_boat(o, c + Z * .36, Y, 1.9, 0)
    for k in range(5):  # lenha entre a chamine e a quina
        y = 5.13 + .17 * (k % 3) + .085 * (k // 3)
        g.tube([P(W + .24, y, G + .08 + .145 * (k // 3)), P(W + .68, y, G + .08 + .145 * (k // 3))], .078, (3, 1)[k % 2], n=7)
    # barquinho no peitoril do sotao
    cx, half, yf, zw, _ = DORMER
    g.beam([P(cx - .4, yf - .2, zw - .8), P(cx + .4, yf - .2, zw - .8)], (.22, .04), 3, up=Z)
    toy_boat(o, P(cx + .02, yf - .21, zw - .745), X, 1.0, 4)


def cecily_dress(paint, g, o, rnd):
    G = -.45
    for x, h, z0, z1 in WIN_FRONT:
        flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)
    y, h, z0, z1 = WIN_RIGHT[0]
    flower_box(o, rnd, P(W, y, 0), Y, X, h, z0 - .27)
    def rose(q, n, s=1.0):
        row = rnd.choice((4, 4, 0))
        u = n.cross(Z if abs(n.z) < .8 else X).normalized()
        v = n.cross(u)
        for r, lift, num, turn in ((.095, .0, 5, 0), (.06, .025, 4, .6)):   # duas voltas de petalas abertas e o miolo
            for k in range(num):
                a = 2 * math.pi * k / num + turn
                d = u * math.cos(a) + v * math.sin(a)
                c = q + n * lift * s
                o.beam([c + d * .01 * s, c + d * r * .6 * s + n * .012 * s, c + d * r * s + n * .035 * s],
                       [(.03 * s, .01), (r * .95 * s, .01), (r * .5 * s, .01)], row, up=(n - d * .35).normalized())
        o.tube([q, q + n * .045 * s, q + n * .065 * s], [.025 * s, .032 * s, .012 * s], row, n=6)
    zb = cz(.06) - .1
    for sx in (-1, 1):  # roseiras subindo nos esteios das pontas
        climb(o, rnd, P(sx * (W - .06), .06, .14), P(sx * (W - .06), .06, zb - .1), r=.12, turns=1.8)
        for k in range(7):
            a = k * 2.3
            n = P(math.cos(a), -abs(math.sin(a)), .2).normalized()
            q = P(sx * (W - .06), .06, .35 + k * .24)
            sprout(q + n * .08, "muda_1", .34, n)
            if k % 2: rose(q + n * .17 + Z * .06, n, .8)
    for x in (-2.3, -1.6, 1.3, 2.0):
        hang(o, rnd, P(x, -.1, zb - .02), rnd.uniform(.25, .4))
    lantern(o, P(.5, .8, cz(.8) - .14), .16)
    # roseira grande na parede da esquerda: trelica alta, tronco grosso e folhas largas cobrindo quase tudo
    x = -W - .1
    for k in range(5):
        g.beam([P(x, 1.85 + k * .38, G), P(x, 1.85 + k * .38, 3.0)], (.05, .035), 3, up=X)
    for k in range(8):
        g.beam([P(x - .034, 1.75, .05 + k * .4), P(x - .034, 3.47, .05 + k * .4)], (.05, .03), 3, up=X)
    for k in range(3):
        y = 2.15 + k * .46
        o.tube([P(x - .06, 2.6 + (y - 2.6) * min(1, i / 3) + .1 * math.sin(i * 1.4 + k * 2), G - .05 + i * .46) for i in range(8)],
               [.055 - .006 * i for i in range(8)], 3, n=6)
    for i in range(12):      # em fileiras desencontradas, mais cheia no meio e com pontas soltas em cima
        for j in range(5):
            if i == 11 and j in (0, 1, 4): continue
            q = P(x - .05, 1.88 + j * .34 + .17 * (i % 2) + rnd.uniform(-.07, .07), -.24 + i * .28 + rnd.uniform(-.05, .05))
            if q.y > 3.4: continue
            n = P(-1, rnd.uniform(-.35, .35), rnd.uniform(-.1, .45)).normalized()
            sprout(q, "muda_%d" % ((i + j) % 2), rnd.uniform(.8, 1.05), n)
            if (i * 2 + j) % 4 == 0: rose(q + n * .19 + P(0, .1, .1), n, 1.3)
    # canteiros dos dois lados da escada e cerquinha em volta
    for sx in (-1, 1):
        a, b = sx * 1.12, sx * (W + .1)
        o.beam([P(a, -.52, G - .02), P(b, -.52, G - .02)], (.6, .16), 2, up=Z)
        for i in range(8):
            q = P(a + (b - a) * (i + .5) / 8, -.86 + .02 * (i % 2), G + .02)
            o.beam([q - X * .1, q + X * .1], (.13, .16 + .02 * (i % 3)), 1, up=Z)
        for i in range(6):
            q = P(a + (b - a) * (i + .5) / 6, -.42 - .2 * (i % 2), G + .062)
            if i in (1, 4): sprout(q, "folhagem", .55)
            else: sprout(q, "flores_%d" % ((i + (0 if sx < 0 else 2)) % 5), rnd.uniform(.75, .95))
        x0, x1 = sx * 1.0, sx * (W + .55)   # a cerca sai do arco, da a volta no jardim e encosta na pedra da casa
        picket(paint, P(x0, -1.7, G), P(x1, -1.7, G))
        picket(paint, P(x1, -1.7, G), P(x1, .5, G))
        picket(paint, P(x1, .5, G), P(sx * (W + .17), .5, G), end=False)
        # arco de rosas na entrada
        for y in (-1.98, -1.42):
            paint.beam([P(x0, y, G - .2), P(x0, y, 1.75)], (.09, .09), 0, up=X)
        for z in (.35, .75, 1.15, 1.5):
            paint.beam([P(x0, -1.98, z), P(x0, -1.42, z)], (.05, .04), 0, up=X)
        for i in range(6):
            q = P(x0 + sx * .06, -1.7 + .14 * (-1) ** i, -.1 + i * .33)
            sprout(q, "muda_%d" % (i % 2), .5, P(sx, .2 * (-1) ** i, .3).normalized())
            if i % 2: rose(q + P(sx * .1, .08, .1), P(sx, 0, .3).normalized())
    for y in (-1.98, -1.42):
        paint.beam([P(-1.2, y, 1.79), P(1.2, y, 1.79)], (.09, .1), 0, up=Z)
    for k in range(7):
        paint.beam([P(-1.05 + .35 * k, -2.14, 1.87), P(-1.05 + .35 * k, -1.26, 1.87)], (.07, .07), 0, up=Z)
    for k in range(9):
        q = P(-1.1 + .275 * k, -1.7 + .2 * (-1) ** k, 1.9)
        sprout(q, "muda_%d" % (k % 2), .55, P(0, .25 * (-1) ** k, 1).normalized())
        if k % 2 == 0: rose(q + P(.1, 0, .09), Z)
    pot(o, rnd, P(1.12, .42, 0))
    pot(o, rnd, P(2.38, 1.2, 0), plant="folhas")


UP = (14, .193, .235, 1.5)   # escada para o quarto do Jake: degraus, espelho, pisada, x do pe (ver ramp em houses.gd)


def stair_up(m, rnd):
    """Escada de dentro (UP) para o andar de cima, em salas de RW 3.6 e RD 6.2."""
    wl, fu, cl = m["parede"], m["moveis"], m["pano"]
    # escada para cima, encostada na parede do fundo, fechada de tabuas em pe por baixo, com um armario
    n, rise, run, foot = UP
    for i in range(n):
        x, tp = foot - run * (i + .5), rise * (i + 1)
        y = 5.195 + .004 * (i % 2)
        wl.beam([P(x, y, 0), P(x, y, tp - .025)], (run - .004, .05), rnd.choice((2, 4, 5)), up=Y)     # lateral: tabua em pe
        wl.beam([P(x, RD - .045, 0), P(x, RD - .045, tp - .025)], (run - .004, .05), 2, up=Y)          # e a de tras, vista de fora da sala
        fu.beam([P(x + run / 2 - .015, 5.2, tp - .03 - (rise - .03) / 2), P(x + run / 2 - .015, RD - .01, tp - .03 - (rise - .03) / 2)],
                (.02, rise - .025), 3, up=Z)                                                          # espelho do degrau
        fu.beam([P(x + .015, 5.12, tp - .015), P(x + .015, RD - .01, tp - .015)], (run + .03, .03), 1, up=Z)
    x = foot - run * n
    k = 0
    while x > -RW + .01:
        w = min(.3, x + RW)
        y, row = 5.195 + .004 * (k % 2), rnd.choice((2, 4, 5))
        wl.beam([P(x - w / 2, y, 0), P(x - w / 2, y, RH - .01)], (w - .004, .05), row, up=Y)
        wl.beam([P(x - w / 2, RD - .045, 0), P(x - w / 2, RD - .045, RH - .07)], (w - .004, .05), 2, up=Y)
        wl.beam([P(x - w / 2, 5.225, RH - .04), P(x - w / 2, RD + .02, RH - .04)], (w - .004, .05), row, up=Z)
        x -= w
        k += 1
    slope = rise / run
    line = lambda x: (foot - x) * slope
    for k in range(4):
        y = 5.24 + (RD - .08 - 5.24) * (k + .5) / 4
        wl.beam([P(-RW + .03, y, 0), P(-RW + .03, y, RH - .07)], ((RD - .08 - 5.24) / 4 - .004, .05), 2, up=X)
    # corrimao ate o ultimo degrau, com um poste grosso em cada ponta
    for i in (0, 4, 9, n - 1):
        x, end = foot - run * (i + .5), i in (0, n - 1)
        top = line(x) + (1.03 if end else .95)
        fu.beam([P(x, 5.2, rise * (i + 1) - .01), P(x, 5.2, top)], (.1, .1) if end else (.06, .06), 3, up=X)
        if end: fu.tube([P(x, 5.2, top), P(x, 5.2, top + .05), P(x, 5.2, top + .1)], [.065, .055, .015], 3, n=8)
    a, b = foot - run * .5, foot - run * (n - .5)
    fu.beam([P(a, 5.2, line(a) + .95), P(b, 5.2, line(b) + .95)], (.08, .07), 3, up=Y)
    c = P(-1.45, 5.15, 0)
    fu.beam([c + Z * .08, c + Z * 1.75], (.8, .05), 1, up=Y)
    for z in (.4, 1.4):
        fu.beam([c + P(-.36, -.035, z), c + P(.36, -.035, z)], (.1, .03), 3, up=Y)
    cl.tube([c + P(.3, -.02, .95), c + P(.3, -.07, .95)], [.02, .03], 3, n=6)


def stair_hole(m, rnd, w, dep):
    """No andar de cima: piso e rodape com o vao da escada, e o guarda-corpo em volta dele."""
    wl, fl, fu = m["parede"], m["piso"], m["moveis"]
    HX0, HX1, HY0, HY1 = -1.5, 1.1, 3.3, 4.3   # o vao da escada
    # rodape e piso, com o vao da escada
    for a, b, n in ((P(-w, dep, 0), P(w, dep, 0), -Y), (P(-w, 0, 0), P(-w, dep, 0), X), (P(w, 0, 0), P(w, dep, 0), -X), (P(-w, 0, 0), P(w, 0, 0), Y)):
        inner_flat(wl, (a + b) / 2, (b - a).normalized(), n, (b - a).length / 2, 0, .1, .012, 2)
    for ya, yb, runs in ((-.05, HY0, ((-w - .05, w + .05),)), (HY0, HY1, ((-w - .05, HX0), (HX1, w + .05))), (HY1, dep + .05, ((-w - .05, w + .05),))):
        num = round((yb - ya) / .23)
        for i in range(num):
            y = ya + (yb - ya) * (i + .5) / num
            for xa, xb in runs:
                fl.beam([P(xa, y, -.035), P(xb, y, -.035)], ((yb - ya) / num - .01, .07), rnd.choice((0, 1, 2, 4)))
    _, rise, run, _ = UP
    for i in range(10):
        x = HX0 + run * (i + .5)
        fu.beam([P(x, HY0 + .01, -rise * (i + 1) - .02), P(x, HY1 - .01, -rise * (i + 1) - .02)], (run + .02, .04), 1, up=Z)
        fu.beam([P(HX0 + run * i + .01, HY0 + .02, -rise * (i + .5) - .01), P(HX0 + run * i + .01, HY1 - .02, -rise * (i + .5) - .01)], (.02, rise - .02), 3, up=Z)
    for k in range(9):
        z, row = -.19 - k * .235, rnd.choice((2, 4, 5))
        for y in (HY0 - .03, HY1 + .03):
            wl.beam([P(HX0 - .02, y, z), P(HX1 + .02, y, z)], (.23, .05 + .008 * (k % 2)), row, up=Y)
        wl.beam([P(HX1 + .03, HY0, z), P(HX1 + .03, HY1, z)], (.23, .05 + .008 * (k % 2)), row, up=X)
    # guarda-corpo em volta do vao
    pts = [P(HX0, HY0 - .04, 0), P(HX1 + .04, HY0 - .04, 0), P(HX1 + .04, HY1 + .04, 0), P(HX0, HY1 + .04, 0)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        o = .005 * (i == 1)
        fu.beam([a + Z * (.8 + o), b + Z * (.8 + o)], (.09, .05), 3, up=Z)
        num = round((b - a).length / .26)
        for j in range(1, num):
            q = a.lerp(b, j / num)
            fu.beam([q, q + Z * .79], (.045, .045), 1, up=X)
    for q in pts:
        fu.beam([q - Z * .02, q + Z * .92], (.1, .1), 3, up=X)
        fu.tube([q + Z * .92, q + Z * .97, q + Z * 1.02], [.065, .055, .015], 3, n=8)


def cecily_inside(rnd):
    """Dentro: lareira de pedra com o balanco da Cecily, bastidor, novelos, mesa para dois e a cama dela com colcha de
    listras, roca e estante; no fundo, a escada para o quarto do Jake (cecily_attic)."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela", "pedra")}
    wl, fl, fu, cl = m["parede"], m["piso"], m["moveis"], m["pano"]
    room(m, rnd, [(2.5, .36)], .8, 1.5)
    # lareira na parede da esquerda
    fy, x0 = 2.2, -RW
    for s in (-1, 1):
        for k in range(3):
            e = .02 * (k % 2)
            m["pedra"].beam([P(x0 + .25 + e / 2, fy + s * .4, .17 + k * .335), P(x0 + .25 + e / 2, fy + s * (.73 + e), .17 + k * .335)], (.5 + e, .325), (0, 4, 2)[(k + (s > 0)) % 3], up=Z)
    cl.beam([P(x0 + .02, fy, .5), P(x0 + .06, fy, .5)], (.9, 1.0), 2, up=Z)
    cl.beam([P(x0 + .24, fy - .4, .02), P(x0 + .24, fy + .4, .02)], (.46, .06), 2, up=Z)
    m["pedra"].beam([P(x0 + .74, fy - .75, .0285), P(x0 + .74, fy + .75, .0285)], (.44, .045), 2, up=Z)
    fu.beam([P(x0 + .3, fy - .9, 1.09), P(x0 + .3, fy + .9, 1.09)], (.62, .14), 3, up=Z)
    for k in range(4):
        h, e = (RH - 1.17) / 4, .02 * (k % 2)
        for a, b in (((-.6, .1), (.1, .6)) if k % 2 else ((-.6, .6),)):
            m["pedra"].beam([P(x0 + .19 + e / 2, fy + a + .006, 1.17 + h * (k + .5)), P(x0 + .19 + e / 2, fy + b - .006, 1.17 + h * (k + .5))], (.38 + e, h - .012), (0, 4, 2, 6)[(k + (a > 0)) % 4], up=Z)
    cl.beam([P(x0 + .18, fy, 1.17), P(x0 + .18, fy, RH - .01)], (1.1, .3), 2, up=X)
    for s in (-1, 1):  # lenha e fogo
        fu.tube([P(x0 + .24, fy + s * .24, .09), P(x0 + .3, fy - s * .2, .13 + .03 * s)], .05, 3, n=6)
    for dy, h, row in ((-.12, .32, 4), (.02, .46, 3), (.14, .26, 4)):
        q = P(x0 + .27, fy + dy, .12)
        cl.tube([q, q + Z * h * .35, q + Z * h * .7, q + Z * h], [.05, .075, .045, .006], row, n=6)
    ring = P(x0 + .415, fy, 1.95)                                                               # bordado no aro
    cl.tube([ring, ring + X * .012], .27, 0, n=16)
    cl.tube([ring + X * .015 + Y * .27 * math.cos(a * math.pi / 8) + Z * .27 * math.sin(a * math.pi / 8) for a in range(16)], .02, 3, n=5, closed=True)
    for a in range(5):
        q = ring + X * .014 + Y * .1 * math.cos(a * 1.257) + Z * .1 * math.sin(a * 1.257)
        cl.tube([q, q + X * .01], .05, 4, n=7)
    cl.tube([ring + X * .014, ring + X * .03], .045, 3, n=7)
    # tapete redondo, balanco virado para o fogo, cesto e bastidor
    c = P(-1.75, 2.2, 0)
    for r, row, h in ((.95, 4, .006), (.75, 0, .01), (.55, 5, .014), (.3, 0, .018)):
        cl.tube([c, c + Z * h], r, row, n=20)
    rocker(fu, cl, P(-1.75, 1.95, .018), (-X + Y * .15).normalized(), 5)
    b = P(-1.95, 2.95, 0)
    cl.tube([b, b + Z * .26], [.17, .22], 7, n=10)
    for k, row in enumerate((4, 5, 0, 3, 6)):
        yarn(cl, b + P(.1 * math.cos(k * 1.3), .1 * math.sin(k * 1.3), .29 + .02 * (k % 2)), .085, row)
    e = P(-.55, 3.3, 0)  # bastidor de pe com o bordado
    for s in (-1, 1):
        fu.beam([e + P(s * .42, 0, 0), e + P(s * .42, 0, 1.15)], (.05, .05), 3, up=Y)
        fu.beam([e + P(s * .42, -.22, .03), e + P(s * .42, .22, .03)], (.06, .06), 3, up=Z)
    for h in (.5, 1.1):
        fu.beam([e + P(-.46, -.01, h), e + P(.46, -.01, h)], (.06, .06), 3, up=Y)
    cl.beam([e + P(-.38, 0, .8), e + P(.38, 0, .8)], (.56, .012), 0, up=Y)
    for i, (dx, dz, row) in enumerate(((-.22, .72, 5), (-.05, .7, 5), (.12, .72, 5), (.0, .9, 4), (.24, .92, 3), (-.22, .93, 6))):
        for s in (-1, 1):
            q = e + P(dx, s * .009, dz)
            cl.tube([q, q + Y * s * .008], .06, row, n=7)
    # mesa para dois junto da janela da direita
    t = P(2.45, 1.5, 0)
    fu.tube([t, t + Z * .7], [.07, .06], 3, n=8)
    fu.tube([t + Z * .02, t + Z * .06], [.32, .3], 3, n=10)
    fu.tube([t + Z * .7, t + Z * .75], [.55, .55], 1, n=16)
    cl.tube([t + Z * .75, t + Z * .76], .42, 0, n=16)
    cl.tube([t + Z * h for h in (.76, .8, .9, .94)], [.07, .1, .09, .04], 5, n=9)        # bule
    cl.tube([t + P(.08, 0, .83), t + P(.17, 0, .92)], [.025, .015], 5, n=5)
    for s in (-1, 1):
        cl.tube([t + P(-.1, s * .28, .76), t + P(-.1, s * .28, .83)], [.035, .05], 0, n=8)
        ch, f = t + P(0, s * .85, 0), Y * -s
        for a in (-1, 1):
            for d in (-1, 1):
                fu.beam([ch + X * a * .17 + f * d * .17, ch + X * a * .17 + f * d * .17 + Z * (.43 if d > 0 else .92)], (.05, .05), 3, up=X)
        fu.beam([ch - X * .22 + Z * .445, ch + X * .22 + Z * .445], (.44, .05), 1, up=Z)
        cl.beam([ch - X * .17 + Z * .485, ch + X * .17 + Z * .485], (.34, .035), 4, up=Z)
        fu.beam([ch - f * .17 - X * .22 + Z * .82, ch - f * .17 + X * .22 + Z * .82], (.18, .035), 3, up=f)
    # cama da Cecily e a mesinha, na direita do fundo
    bed(fu, cl, RW - 1.25, RW - .06, 2.95, 4.95, 0, (0, 4, 0, 5, 0, 4))
    n = P(RW - .35, 5.35, 0)
    fu.beam([n, n + Z * .5], (.42, .42), 3, up=Y)
    fu.beam([n + Z * .5, n + Z * .55], (.48, .48), 1, up=Y)
    cl.tube([n + Z * .55, n + Z * .58, n + Z * .7], [.07, .03, .02], 3, n=8)
    cl.tube([n + Z * .68, n + Z * .88], [.13, .08], 0, n=10)
    # guarda-louca na parede da frente, a direita da porta
    h = P(1.35, .22, 0)
    fu.beam([h, h + Z * .85], (.95, .4), 3, up=Y)
    fu.beam([h + Z * .85, h + Z * .9], (1.0, .44), 1, up=Y)
    for zz in (1.25, 1.6):
        fu.beam([h + P(-.46, -.06, zz), h + P(.46, -.06, zz)], (.26, .03), 3, up=Z)
        for k in range(4):
            q = h + P(-.33 + k * .22, -.03, zz + .015)
            cl.tube([q, q + Z * (.13 + .03 * (k % 2))], .06, (5, 0, 4, 6)[(k + (zz > 1.3)) % 4], n=8)
    for s in (-1, 1):
        fu.beam([h + P(s * .47, -.06, .9), h + P(s * .47, -.06, 1.75)], (.04, .28), 3, up=Y)
    stair_up(m, rnd)
    # estante de livros e rendas na parede da esquerda
    s = P(-RW + .17, 4.2, 0)
    for d in (-.6, .6):
        fu.beam([s + Y * d, s + Y * d + Z * 1.8], (.05, .32), 3, up=X)
    for z in (.1, .62, 1.14, 1.77):
        fu.beam([s + P(0, -.575, z), s + P(0, .575, z)], (.3, .04), 3, up=Z)
    for j, z in enumerate((.12, .64, 1.16)):
        y = -.52
        while y < (.2 if j == 1 else .45):
            w, h = rnd.uniform(.05, .08), rnd.uniform(.26, .38)
            cl.beam([s + P(.02, y + w / 2, z), s + P(.02, y + w / 2, z + h)], (w - .006, .22), rnd.choice((4, 5, 6, 3, 0)), up=X)
            y += w
    yarn(cl, s + P(.02, .36, .74), .09, 4)
    # roca de fiar
    r = P(-2.2, 4.35, 0)
    for a, b in (((-.3, -.12), (-.2, -.05)), ((-.3, .12), (-.2, .05)), ((.42, 0), (.3, 0))):
        fu.beam([r + P(a[0], a[1], 0), r + P(b[0], b[1], .42)], (.05, .05), 3, up=Y)
    fu.beam([r + P(-.38, 0, .45), r + P(.48, 0, .45)], (.2, .06), 1, up=Z)
    hub = r + P(.2, 0, .85)
    for d in (-.09, .09):
        fu.beam([r + P(.2, d, .46), hub + Y * d], (.05, .035), 3, up=Y)
    fu.tube([hub + P(.34 * math.cos(a * math.pi / 8), 0, .34 * math.sin(a * math.pi / 8)) for a in range(16)], .026, 3, n=5, closed=True)
    for k in range(4):
        a = k * math.pi / 4
        d = P(math.cos(a), 0, math.sin(a)) * .33
        fu.tube([hub - d, hub + d], .013, 1, n=5)
    fu.tube([r + P(-.28, 0, .47), r + P(-.28, 0, .95)], .018, 3, n=5)
    cl.tube([r + P(-.28, 0, z) for z in (.85, .92, 1.05, 1.16)], [.03, .085, .075, .015], 0, n=8)
    finish_room("cecily", m)


def cecily_attic(rnd):
    """O quarto do Jake, no segundo andar (outra sala no jogo): teto inclinado, vao da escada no piso, janela do sotao com a
    bancada de barquinhos, mapa do mundo com a rota, luneta apontada para fora, cama e mala pronta."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    wl, fl, fu, cl, li = m["parede"], m["piso"], m["moveis"], m["pano"], m["janela"]
    keep = RW, RD, RH
    w, dep, knee, sl = 3.0, 5.4, .94, 1.04
    globals().update(RW=w, RD=dep, RH=knee)
    mid = dep / 2
    inner_wall(wl, rnd, P(-w, 0, 0), P(w, 0, 0), Y)
    inner_wall(wl, rnd, P(w, dep, 0), P(-w, dep, 0), -Y)
    # oitoes: fileiras cortadas na inclinacao do teto, com a janela
    edge = lambda z: max(0.0, (z - knee) / sl)
    for sx, wy in ((-1, 1.35), (1, 2.2)):
        n, k = X * -sx, 0
        while k * .235 < knee + mid * sl - .02:
            z0, z1 = k * .235, min((k + 1) * .235, knee + mid * sl)
            k += 1
            row = rnd.choice((2, 4, 5))
            a0, a1 = edge(z0), min(edge(z1), mid)
            segs = [((a0, a1), (dep - a0, dep - a1))]
            if z1 > 1.03 and z0 < 1.79:
                segs = [((a0, a1), (wy - .38,) * 2), ((wy + .38,) * 2, (dep - a0, dep - a1))]
            for (b0, t0), (b1, t1) in segs:
                u = lambda y: y / B.TILE + k * .37
                quad(wl, [P(sx * w, b0, z0), P(sx * w, b1, z0), P(sx * w, t1, z1), P(sx * w, t0, z1)],
                     [(u(b0), tv(row, 1)), (u(b1), tv(row, 1)), (u(t1), tv(row, 0)), (u(t0), tv(row, 0))], n)
        inner_window(cl, li, P(sx * w, wy, 0), Y, n, .38, 1.02, 1.80)
    # teto inclinado (some quando a camera olha de cima) e o nicho da janela do sotao
    NX, NZ = .75, 2.0
    for front in (True, False):
        k = 0
        while k * .235 * sl < mid * sl - .01:
            y0, y1 = k * .235, min((k + 1) * .235, mid)
            k += 1
            f = (lambda y: y) if front else (lambda y: dep - y)
            for xa, xb in (((-w, -NX), (NX, w)) if front and y0 < (NZ - knee) / sl else ((-w, w),)):
                row = rnd.choice((2, 4, 5))
                quad(wl, [P(xa, f(y0), knee + y0 * sl), P(xb, f(y0), knee + y0 * sl), P(xb, f(y1), knee + y1 * sl), P(xa, f(y1), knee + y1 * sl)],
                     [(xa / B.TILE, tv(row, 1)), (xb / B.TILE, tv(row, 1)), (xb / B.TILE, tv(row, 0)), (xa / B.TILE, tv(row, 0))], P(0, 1 if front else -1, -1))
    for k in range(5):
        z0, z1 = knee + k * .212, knee + (k + 1) * .212
        for xa, xb in (((-NX, -.42), (.42, NX)) if z0 < 1.76 else ((-NX, NX),)):
            row = rnd.choice((2, 4, 5))
            quad(wl, [P(xa, 0, z0), P(xb, 0, z0), P(xb, 0, z1), P(xa, 0, z1)],
                 [(xa / B.TILE, tv(row, 1)), (xb / B.TILE, tv(row, 1)), (xb / B.TILE, tv(row, 0)), (xa / B.TILE, tv(row, 0))], Y)
        for sx in (-1, 1):
            quad(wl, [P(sx * NX, 0, z0), P(sx * NX, (z0 - knee) / sl + .001, z0), P(sx * NX, (z1 - knee) / sl, z1), P(sx * NX, 0, z1)],
                 [(0, tv(4, 1)), ((z0 - knee) / B.TILE, tv(4, 1)), ((z1 - knee) / B.TILE, tv(4, 0)), (0, tv(4, 0))], X * -sx)
    e0, e1 = (NZ - knee) / sl, .235 * 5    # forro do nicho, da janela ate a primeira fileira inteira do teto
    quad(wl, [P(-NX, 0, NZ), P(NX, 0, NZ), P(NX, e1, knee + e1 * sl), P(-NX, e1, knee + e1 * sl)],
         [(0, tv(4, 1)), (1, tv(4, 1)), (1, tv(4, 0)), (0, tv(4, 0))], -Z)
    for sx in (-1, 1):
        quad(wl, [P(sx * NX, 0, NZ - .001), P(sx * NX, e0, NZ - .001), P(sx * NX, e1, knee + e1 * sl), P(sx * NX, e1 * .5, (NZ + knee + e1 * sl) / 2)],
             [(0, tv(4, 1)), (.6, tv(4, 1)), (.7, tv(4, 0)), (.3, tv(4, .5))], X * -sx)
    inner_window(cl, li, P(0, 0, 0), X, Y, .42, 1.02, 1.80)
    stair_hole(m, rnd, w, dep)
    # bancada na janela do sotao, com o barco em construcao, e o banquinho
    for sx in (-1, 1):
        fu.beam([P(sx * .6, .3, 0), P(sx * .6, .3, .7)], (.07, .44), 3, up=X)
    fu.beam([P(-.7, .33, .725), P(.7, .33, .725)], (.56, .05), 1, up=Z)
    toy_boat(cl, P(-.1, .32, .815), X, 2.0, 0)
    for k, row in enumerate((4, 5, 3)):
        q = P(.42 + .09 * k, .42 - .08 * (k % 2), .75)
        cl.tube([q, q + Z * .1], [.035, .035], row, n=8)
    cl.beam([P(-.6, .2, .76), P(-.4, .3, .76)], (.05, .02), 2, up=Z)
    q = P(.05, .95, 0)
    fu.tube([q, q + Z * .42], [.05, .04], 3, n=6)
    fu.tube([q + Z * .42, q + Z * .47], [.21, .21], 1, n=12)
    # mapa do mundo no oitao da esquerda, com a rota, e a prateleira de barquinhos embaixo
    mp = P(-w + .02, 3.0, 1.75)
    fu.beam([mp - Y * .72, mp + Y * .72], (.92, .025), 3, up=X)
    cl.beam([mp - Y * .66 + X * .02, mp + Y * .66 + X * .02], (.8, .012), 5, up=X)
    for dy, dz, ww, h, row in ((-.42, .15, .26, .2, 6), (-.36, -.02, .12, .16, 6), (-.3, -.2, .16, .22, 3), (.02, .2, .2, .13, 6), (.06, -.03, .22, .3, 3),
                               (.36, .18, .38, .24, 6), (.4, .0, .14, .16, 3), (.5, -.22, .18, .12, 3)):
        q = mp + P(.03, dy, dz)
        cl.beam([q - Y * ww / 2, q, q + Y * ww / 2], [(h * .5, .008), (h, .008), (h * .6, .008)], row, up=X)
    for i in range(7):
        q = mp + P(.036, -.24 + .08 * i, -.06 + .05 * math.sin(i))
        cl.tube([q, q + X * .006], .014, 4, n=5)
    fu.beam([P(-w + .13, 2.3, 1.0), P(-w + .13, 3.7, 1.0)], (.24, .035), 1, up=Z)
    for k, row in enumerate((4, 0, 5)):
        toy_boat(cl, P(-w + .14, 2.55 + k * .45, 1.05), Y, .95, row)
    # luneta no tripe, apontada para a janela da esquerda
    q = P(-2.15, 1.35, 0)
    for k in range(3):
        a = k * 2.094
        fu.tube([q + P(.26 * math.cos(a), .26 * math.sin(a), 0), q + Z * 1.05], [.022, .018], 3, n=5)
    cl.tube([q + P(.3, 0, .98), q + P(.05, 0, 1.08), q + P(.05, 0, 1.08), q + P(-.35, 0, 1.22)], [.035, .035, .05, .05], 3, n=9)
    # cama encostada no oitao da direita, tapete, bau, mala pronta e o remo
    bed(fu, cl, w - 1.1, w - .06, 2.95, 4.95, 0, (5, 5, 0, 5, 5))
    for k, row in enumerate((6, 0, 6, 0, 6)):
        cl.beam([P(-1.0 + k * .4, 1.6, .006), P(-1.0 + k * .4, 2.6, .006)], (.4, .012), row, up=Z)
    c = P(1.95, .55, 0)
    fu.beam([c, c + Z * .4], (.8, .45), 3, up=Y)
    fu.beam([c + Z * .4, c + Z * .48], (.84, .49), 4, up=Y)
    cl.coil(c + Z * .53, Z, .14, .024, 3, .05, n=9)
    c = P(-2.45, 4.75, 0)
    cl.beam([c, c + Z * .46], (.62, .2), 4, up=Y)
    for s in (-.18, .18):
        cl.beam([c + P(s, 0, -.0) + Z * .004, c + P(s, 0, .468)], (.05, .212), 3, up=Y)
    cl.tube([c + P(-.1, 0, .46), c + P(-.08, 0, .53), c + P(.08, 0, .53), c + P(.1, 0, .46)], .014, 2, n=5)
    finish_room("cecily_sotao", m)
    globals().update(RW=keep[0], RD=keep[1], RH=keep[2])
