"""Jo Marsh: a taverna. Pedra irregular embaixo, andar de cima de enxaimel por cima da varanda, empena cruzada na frente,
chamine grande de tijolo do lado e mesas la fora. Dentro, o salao com balcao e lareira; em cima, os quartos de aluguel.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""

CROSS = (-1.5, 1.2, .95)     # empena da frente: meio, meia largura, inclinacao


def timber(wd, base, u, n, segs):
    """Vigas do enxaimel em cima do reboco: [de t, z, ate t, z]. Deitadas ficam por cima, inclinadas por baixo."""
    for t0, z0, t1, z1 in segs:
        d = .034 if z0 == z1 else .028 if t0 == t1 else .021
        wd.beam([base + u * t0 + Z * z0 + n * d, base + u * t1 + Z * z1 + n * d], (.17 if t0 == t1 or z0 == z1 else .13, .05), 1, up=n)


def lit_window(m, c, along_, n, half, z0, z1):
    """Janela que acende a noite com a luz do salao."""
    inner_flat(m["escuro"], c, along_, n, half + .02, z0 - .02, z1 + .02, .03, 2)
    window(m["janela"], c, along_, n, half, z0, z1)


def tavern_z(y):
    return RIDGE - PITCH * abs(y - (YU + Y1) / 2)


def tavern_body(m, rnd):
    st, wl, wd = tex(m, "lajota"), tex(m, "reboco"), tex(m, "madeiras")
    yc, F = (YU + Y1) / 2, FLOOR2
    d0, d1, dz = DOOR
    full = (lambda z: -W, lambda z: W)
    skin(st, P(0, Y0 - .012, 0), X, -Y, *full, heights(-.03, dz, F), [door_hole(d0, d1, dz)])
    skin(st, P(0, Y1, 0), X, Y, *full, heights(-.03, F))
    skin(wl, P(0, YU, 0), X, -Y, *full, heights(F, EAVE + .02))
    skin(wl, P(0, Y1, 0), X, Y, *full, heights(F, EAVE + .02))
    xc, hw, sl = CROSS
    top = EAVE + hw * sl
    ch = lambda z: max(.012, min(hw, (top + .03 - z) / sl))
    skin(wl, P(xc, YU, 0), X, -Y, lambda z: -ch(z), ch, heights(EAVE + .02, top + .01))
    back = lambda z: max(.012, min(Y1 - yc, (RIDGE + .04 - z) / PITCH))
    for sx in (-1, 1):
        skin(st, P(sx * W, 0, 0), Y, X * sx, lambda z: Y0 - .012, lambda z: Y1, heights(-.03, F))
        skin(wl, P(sx * W, yc, 0), Y, X * sx, lambda z: -back(z), back, heights(F, EAVE + .04, RIDGE + .02))
        c = P(sx * W, 0, 0)
        ys = (YU + .08, 2.3, 4.4, Y1 - .08)
        timber(wd, c, Y, X * sx, [(y, F + .08, y, tavern_z(y) - .04) for y in ys] + [(ys[0] - .13, F + .03, ys[-1] + .13, F + .03), (ys[0], EAVE - .02, ys[-1], EAVE - .02)]
               + [(yc, EAVE + .06, yc, RIDGE - .1), (2.42, EAVE + .1, 3.1, RIDGE - .55), (4.28, EAVE + .1, 3.6, RIDGE - .55)]
               + ([(2.42, F + .15, 4.28, EAVE - .13)] if sx < 0 else []))
        lit_window(m, c + Y * 5.4, Y * -sx, X * sx, .34, 3.3, 4.0)
        lit_window(m, c + Y * 1.3, Y * -sx, X * sx, .34, 3.3, 4.0)
        lit_window(m, c + Y * 5.2, Y * -sx, X * sx, .36, 1.0, 1.6)
        quoins(m["pedra"], rnd, sx * W, Y1, sx, 1, F - .12)
        quoins(m["pedra"], rnd, sx * W, Y0, sx, -1, F - .12)
    # frente e fundo do andar de cima
    c = P(0, YU, 0)
    timber(wd, c, X, -Y, [(x, F + .08, x, EAVE - .06) for x in (-W + .08, -2.72, -.3, .42, 2.4, W - .08)]
           + [(-W - .05, F + .024, W + .05, F + .024), (-W, EAVE - .026, W, EAVE - .026), (-.22, F + .15, .34, EAVE - .13)]
           + [(xc + s * .62, EAVE + .05, xc + s * .62, EAVE + (hw - .7) * sl) for s in (-1, 1)] + [(xc, top - .32, xc, top - .02)])
    lit_window(m, c + X * xc, X, -Y, .4, 3.25, 4.0)
    lit_window(m, c + X * 1.41, X, -Y, .4, 3.25, 4.0)
    p = c + X * xc
    inner_flat(tex(m, "metais"), p, X, -Y, .24, EAVE + .2, EAVE + .66, .03, 4)
    for s in (-1, 1):
        m["janela"].beam([p + P(s * .26, -.04, EAVE + .16), p + P(s * .26, -.04, EAVE + .7)], (.07, .05), 0, up=Y)
        m["janela"].beam([p + P(-.31, -.046, EAVE + .43 + s * .27), p + P(.31, -.046, EAVE + .43 + s * .27)], (.07, .05), 0, up=Y)
    m["janela"].beam([p + P(0, -.036, EAVE + .18), p + P(0, -.036, EAVE + .68)], (.035, .03), 0, up=Y)
    c = P(0, Y1, 0)
    timber(wd, c, X, Y, [(x, F + .08, x, EAVE - .06) for x in (-W + .08, -.95, .95, W - .08)]
           + [(-W - .05, F + .024, W + .05, F + .024), (-W, EAVE - .026, W, EAVE - .026), (-.85, F + .15, -.09, EAVE - .13), (.85, F + .15, .09, EAVE - .13)])
    for x in (-2, 2):
        lit_window(m, c + X * x, -X, Y, .36, 3.3, 4.0)
        lit_window(m, c + X * x, -X, Y, .36, 1.0, 1.6)
    for x in (-1.85, 1.85):
        lit_window(m, P(x, Y0 - .012, 0), X, -Y, .42, .95, 1.65)
    dark_inside(m["janela"], Y0 + .07, Y1 - .07, W - .07, 2.45)
    door(m["janela"])


def tavern_porch(m, rnd):
    g, fl = m["estrutura"], m["piso"]
    y = YU + .02
    while y < Y0 - .03:       # forro da varanda: o piso do andar de cima
        w = min(.24, Y0 - .02 - y)
        fl.beam([P(-W + .03, y + w / 2, FLOOR2 - .04), P(W - .03, y + w / 2, FLOOR2 - .04)], (w - .01, .06), rnd.choice((0, 2, 4)), up=Z)
        y += w
    g.beam([P(-W - .02, YU + .06, FLOOR2 - .16), P(W + .02, YU + .06, FLOOR2 - .16)], (.18, .17), 3, up=Y)
    for x in (-W + .08, -.95, .95, W - .08):
        g.beam([P(x, YU + .06, .02), P(x, YU + .06, FLOOR2 - .24)], (.15, .15), 3, up=X)
        g.beam([P(x, YU + .06, 0), P(x, YU + .06, .14)], (.2, .2), 3, up=X)
        for s in (-1, 1):
            if abs(x + s * .4) < W:
                g.beam([P(x, YU + .06 + .006 * s, 1.95), P(x + s * .38, YU + .06 + .006 * s, 2.33)], (.08, .08), 3, up=Y)
    for sx in (-1, 1):
        g.beam([P(sx * (W - .08), YU + .15, FLOOR2 - .164), P(sx * (W - .08), Y0 - .02, FLOOR2 - .164)], (.15, .16), 3, up=X)
    e, f = W - .08, YU + .06      # guarda-corpo entre os esteios
    for j, (a, b, up) in enumerate(((P(-e, f, 0), P(-.95, f, 0), Y), (P(.95, f, 0), P(e, f, 0), Y), (P(-e, f, 0), P(-e, Y0 - .1, 0), X), (P(e, f, 0), P(e, Y0 - .1, 0), X))):
        for k, z in enumerate((.25, .55, .88)):
            g.beam([a + Z * (z - .006 * (j > 1)), b + Z * (z - .006 * (j > 1))], (.12, .05), (2, 4, 5)[(k + j) % 3], up=up)


def tavern_roof(m, rnd):
    rf, trim = m["telhado"], m["beiral"]
    yc, half = (YU + Y1) / 2, (Y1 - YU) / 2
    x1, over, cut = W + .35, .4, .66
    ridge = P(0, yc, RIDGE + .12)
    xc, hw, sl = CROSS
    ends = []
    for s in (-1, 1):
        eave = P(0, yc + s * (half + over), RIDGE + .12 - PITCH * (half + over))
        us = (ridge - eave).normalized()
        nrm = V((0, s * abs(us.z), abs(us.y))).normalized()
        ends.append((eave, us, nrm))
        size = (ridge - eave).length
        runs = [(-x1, x1)]
        if s > 0:
            shingles(rf, rnd, eave, us, nrm, size, axis=X, span=runs[0], cross=True)
        else:                 # na frente a empena cruzada abre o beiral
            runs = [(-x1, xc - hw - .12), (xc + hw + .12, x1)]
            for r in runs:
                shingles(rf, rnd, eave, us, nrm, cut, axis=X, span=r, cross=False)
            shingles(rf, rnd, eave + us * (cut - .12) + nrm * .014, us, nrm, size - cut + .12, axis=X, span=(-x1, x1), cross=False)
        for a, b in runs:
            trim.beam([eave - us * .025 + nrm * .07 + X * a, eave - us * .025 + nrm * .07 + X * b], (.05, .22), 0, up=nrm)
    (ea, ua, na), (eb, ub, nb) = ends
    cos = abs(na.z)
    for x in (-x1 - .022, x1 + .022):
        trim.beam([ea + na * .07 - ua * .058 + X * x, ridge + Z * (.07 / cos) + X * x, eb + nb * .07 - ub * .058 + X * x], [(.22, .05), (.22 / cos, .05), (.22, .05)], 0, up=X)
    rf.tube([ridge + Z * .09 - X * (x1 + .03), ridge + Z * .09 + X * (x1 + .03)], .1, ROOF[0], n=8)
    # empena cruzada
    top = EAVE + hw * sl + .12
    y0, y1 = YU - .36, yc - (RIDGE + .12 - top) / PITCH + .12
    ends = []
    for s in (-1, 1):
        eave, peak = P(xc + s * (hw + .28), 0, top - sl * (hw + .28)), P(xc, 0, top)
        us = (peak - eave).normalized()
        nrm = V((s * abs(us.z), 0, abs(us.x))).normalized()
        ends.append((eave, us, nrm))
        shingles(rf, rnd, eave, us, nrm, (peak - eave).length, span=(y0, y1), cross=s > 0)
        trim.beam([eave - us * .025 + nrm * .064 + Y * y0, eave - us * .025 + nrm * .064 + Y * (YU + .35)], (.05, .2), 0, up=nrm)
    (ea, ua, na), (eb, ub, nb) = ends
    cos = abs(na.z)
    yy = Y * (y0 - .022)
    trim.beam([ea + na * .07 - ua * .058 + yy, P(xc, 0, top + .07 / cos) + yy, eb + nb * .07 - ub * .058 + yy], [(.22, .05), (.22 / cos, .05), (.22, .05)], 0, up=Y)
    rf.tube([P(xc, y0 - .03, top + .09), P(xc, y1 + .1, top + .09)], .09, ROOF[0], n=8)


def tavern_stack(m):
    """Chamine de tijolo por fora da parede da direita, com os ombros de pedra."""
    br, st = tex(m, "tijolo"), m["pedra"]
    yc = (YU + Y1) / 2
    block(br, P(W - .03, yc - .75, -1.0), P(W + .62, yc + .75, 2.95), "-z-x")
    block(br, P(W - .03, yc - .42, 2.9), P(W + .5, yc + .42, 7.75), "-z")
    for s in (-1, 1):
        st.beam([P(W + .3, yc + s * .84, 2.88), P(W + .3, yc + s * .36, 3.3)], (.76, .1), 4, up=P(0, s * .66, .75).normalized())
    st.beam([P(W + .56, yc - .41, 2.984), P(W + .56, yc + .41, 2.984)], (.2, .1), 4, up=Z)
    st.beam([P(W + .235, yc - .52, 7.8), P(W + .235, yc + .52, 7.8)], (.74, .11), 4, up=Z)
    for s in (-1, 1):
        q = P(W + .235, yc + s * .2, 7.85)
        tex(m, "telhas").tube([q, q + Z * .32], [.13, .11], 2, n=9)


def mug(m, c, full=True, d=X):
    """Caneca de vidro grosso (glass.gdshader), com a cerveja e a espuma dentro (drink.gdshader). d: lado da alca."""
    gl, li = (m.setdefault(k, S.Mesh()) for k in ("copo", "liquido"))
    gl.tube([c + Z * z for z in (.002, .02, .035, .2)], [.078, .084, .078, .08], 0, n=12)
    gl.beam([c + d * a + Z * z for a, z in ((.07, .045), (.122, .048), (.146, .07), (.146, .14), (.122, .162), (.07, .165))], (.03, .026), 0, up=d.cross(Z))
    if full:
        li.tube([c + Z * .04, c + Z * .172], [.068, .071], 3, n=12)
        li.tube([c + Z * z for z in (.173, .203, .213, .219)], [.0715, .0715, .06, .03], 0, n=12)      # espuma: um domo baixo, por dentro da borda


def bottle(m, c, h, row, full=.6):
    gl, li = (m.setdefault(k, S.Mesh()) for k in ("copo", "liquido"))
    gl.tube([c + Z * h * z for z in (.004, .03, .52, .68, .74, .96, 1)], [.06, .068, .068, .034, .027, .027, .034], row, n=10)
    li.tube([c + Z * h * z for z in (.05, .52 * full + .1)], .056, row, n=10)
    m["pano"].tube([c + Z * h * .985, c + Z * (h + .035)], [.021, .025], 7, n=7)


def tavern_sign(m):
    """Placa da caneca num braco de ferro, de frente para quem vem pela trilha dos dois lados."""
    mt, wd, o = tex(m, "metais"), tex(m, "madeiras"), m["objetos"]
    x, z = .62, 3.02
    mt.beam([P(x, YU + .02, z), P(x, YU - 1.12, z)], (.05, .05), 0, up=Z)
    mt.beam([P(x, YU, z + .42), P(x, YU - .8, z + .02)], (.035, .035), 0, up=X)
    c = P(x, YU - .66, z - .42)
    for s in (-1, 1):
        mt.tube([c + P(0, s * .28, .27), c + P(0, s * .28, .42)], .012, 0, n=5)
        wd.beam([c + P(0, -.42, s * .25), c + P(0, .42, s * .25)], (.07, .08), 1, up=X)
        wd.beam([c + P(0, s * .4, -.22), c + P(0, s * .4, .22)], (.07, .076), 1, up=X)
        q = c + P(s * .03, 0, 0)
        mt.beam([q + P(0, .03, -.17), q + P(0, .03, .1)], (.25, .014), 4, up=X)
        o.beam([q + P(s * .004, -.115, .12), q + P(s * .004, .175, .12)], (.09, .02), 0, up=X)
        mt.tube([q + P(0, -.09, .05), q + P(0, -.2, .03), q + P(0, -.2, -.1), q + P(0, -.09, -.12)], .018, 4, n=5)
    for k in range(3):
        wd.beam([c + P(0, -.38, -.147 + .147 * k), c + P(0, .38, -.147 + .147 * k)], (.143, .045), 6, up=X)


def barrel_table(g, o, m, c):
    barrel(g, c, .3, .74)
    tex(m, "madeiras").tube([c + Z * .74, c + Z * .8], [.52, .52], 2, n=14)
    mug(m, c + P(.17, .12, .8))
    mug(m, c + P(-.2, -.1, .8), d=-X)


def jo_things(g, o, rnd):
    pass


def jo_dress(m, rnd):
    g, o, G = m["estrutura"], m["objetos"], -.45
    for c in GARDEN:
        c = P(c[0], c[1], G)
        barrel_table(g, o, m, c)
        for a in (.4, 2.5, 4.6):
            stool(g, c + P(.86 * math.cos(a), .86 * math.sin(a), 0), .48)
    # varal de lampioes entre a casa e dois postes
    for y in (.3, 6.2):
        q = P(5.45, y, G)
        g.beam([q - Z * .4, q + Z * 2.75], (.12, .12), 3, up=X)
        a, b = P(W + .06, y, 2.62), q + Z * 2.68
        path = [a.lerp(b, t / 8) - Z * .32 * math.sin(math.pi * t / 8) for t in range(9)]
        o.tube(path, .012, 2, n=4)
        for t in (2, 4, 6): lantern(o, path[t], .03)
    a, b = P(5.45, .3, 2.23), P(5.45, 6.2, 2.23)
    path = [a.lerp(b, t / 12) - Z * .4 * math.sin(math.pi * t / 12) for t in range(13)]
    o.tube(path, .012, 2, n=4)
    for t in (2, 4, 6, 8, 10): lantern(o, path[t], .03)
    # varanda: banco, barris e a lousa do prato do dia
    wd = tex(m, "madeiras")
    wd.beam([P(-2.75, 1.2, .44), P(-1.2, 1.2, .44)], (.34, .06), 2, up=Z)
    for x in (-2.6, -1.35): wd.beam([P(x, 1.2, 0), P(x, 1.2, .41)], (.08, .28), 1, up=Y)
    barrel(g, P(2.6, 1.15, .0), .25, .66)
    barrel(g, P(1.6, -.52, G), .26, .68)
    pot(o, rnd, P(1.6, -.52, G + .68), .26)
    slate(g, o, P(-1.45, -.6, G), -Y)
    pot(o, rnd, P(-2.4, -.45, G), .34, "folhagem")
    for x in (CROSS[0], 1.41): flower_box(o, rnd, P(x, YU, 0), X, -Y, .4, 2.98)
    lantern(o, P(-.7, .9, FLOOR2 - .07), .14)
    tavern_sign(m)


# ------------------------------------------------------------------ por dentro
def turned(meshes, draw, c, a):
    """Desenha e depois gira em pe, em volta de c."""
    before = [len(g.bm.verts) for g in meshes]
    draw()
    r = Matrix.Translation(c) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation(-c)
    for g, n in zip(meshes, before):
        for v in list(g.bm.verts)[n:]: v.co = r @ v.co


def oak_table(m, c, w, d):
    """Mesa de carvalho de cavaletes, com canecas e tigelas."""
    wd, cl, mt = tex(m, "madeiras"), m["pano"], tex(m, "metais")
    k = 4
    for i in range(k):
        x = c.x - w / 2 + w * (i + .5) / k
        wd.beam([P(x, c.y - d / 2, .74), P(x, c.y + d / 2, .74)], (w / k - .006, .06), (2, 1)[i % 3 == 1], up=Z)
    for s in (-1, 1):
        q = c + P(0, s * (d / 2 - .2), 0)
        for t in (-1, 1):
            wd.beam([q + P(t * w * .36, .004 * t, 0), q + P(-t * w * .2, .004 * t, .71)], (.09, .07), 1, up=Y)
    wd.beam([c + P(0, -d / 2 + .16, .34), c + P(0, d / 2 - .16, .34)], (.08, .06), 1, up=Z)
    candle(m, c + Z * .77, .13, 1.35)
    for x, y, d_ in ((.22, -.32, Y), (-.22, .32, -Y)):
        mug(m, c + P(x, y, .77), d=d_)
        q = c + P(-x, y + .05, .77)
        cl.tube([q, q + Z * .03, q + Z * .08], [.07, .125, .15], 0, n=12)
        cl.tube([q + Z * .07, q + Z * .088], .125, 3, n=12)


def pike_plaque(m, c, d, n, L=1.36):
    """Lucio empalhado numa placa de madeira com plaqueta de latao. d: para onde a cabeca aponta; n: para a sala.
    Medidas em fracoes do comprimento, como em PIKE (tools/fish_shapes.py); a textura lucio.png e o peixe visto de lado."""
    wd, mt, fs, cl = tex(m, "madeiras"), tex(m, "metais"), tex(m, "lucio"), m["pano"]
    for w, h, r, a, b, row in ((.60, .315, .12, .0, .035, 7), (.555, .27, .11, .036, .062, 1)):      # placa em dois degraus, cantos concavos
        out = []
        for sx, sz in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
            arc = [(sx * (w - r * math.cos(k * math.pi / 8)), sz * (h - r * math.sin(k * math.pi / 8))) for k in range(5)]
            out += arc if sx * sz < 0 else arc[::-1]
        pts = [c + d * x + Z * z for x, z in out]
        N = len(pts)
        faces = [tuple(N + i for i in range(N))] + [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)]
        uv = lambda x, z: (x / B.TILE + .3, tv(row, .5 - z / (2.3 * h)))
        uvs = [[uv(*q) for q in out]] + [[uv(*out[i]), uv(*out[(i + 1) % N]), uv(*out[(i + 1) % N]), uv(*out[i])] for i in range(N)]
        wd.solid([p + n * a for p in pts] + [p + n * b for p in pts], faces, uvs)
    q = c - Z * .215 + n * .066
    mt.beam([q - d * .15, q + d * .15], (.075, .012), 4, up=n)
    for s in (-1, 1): cl.tube([q + d * s * .13 + n * .006, q + d * s * .13 + n * .014], .009, 2, n=6)
    # peixe: aneis de cima a baixo, da cauda para a boca. t = 0 na boca
    mid = c + n * .13 + Z * .015
    at_ = lambda t, y, o=0: mid + d * (.5 - t) * L + Z * y * L + n * o * L
    skin_uv = lambda t, y: ((1 + t * 126) / 128, 1 - (24 - y * 126) / 128)

    def loft(rings, k=10):
        vs, st = [], []
        for t, top, bot, th in rings:
            for i in range(k):
                a = 2 * math.pi * (i + .5) / k
                y = (top + bot) / 2 + (top - bot) / 2 * math.sin(a)
                vs.append(at_(t, y, th * math.cos(a)))
                st.append(skin_uv(t, y))
        fc = [(j * k + i, j * k + (i + 1) % k, (j + 1) * k + (i + 1) % k, (j + 1) * k + i) for j in range(len(rings) - 1) for i in range(k)]
        fc += [tuple(range(k)), tuple((len(rings) - 1) * k + i for i in range(k))]
        fs.solid(vs, fc, [[st[i] for i in f] for f in fc])

    loft([(t, top, -bot, th) for t, top, bot, th in PIKE])
    loft([(.150, .050, -.004, .030), (.09, .043, .006, .025), (.045, .037, .013, .021), (.012, .036, .020, .019), (0, .033, .024, .013)])      # mandibula de cima
    loft([(.150, .000, -.052, .029), (.09, -.024, -.055, .024), (.035, -.043, -.062, .020), (-.012, -.055, -.066, .012)])          # e a de baixo, aberta
    cl.beam([at_(.155, -.005), at_(.10, -.012)], (.04 * L, .03 * L), 4, up=n)
    for i in range(6):      # dentes
        t = .012 + .018 * i
        a, b = .021 - .0135 * t / .09, -.052 + .27 * t
        for o in (-1, 1):
            cl.tube([at_(t, a + .001, .014 * o), at_(t, a - .013, .015 * o)], [.0045 * L, .0008 * L], 0, n=4)
            cl.tube([at_(t, b - .004, .014 * o), at_(t, b + .012, .015 * o)], [.0045 * L, .0008 * L], 0, n=4)
    for poly, o, tilt in PIKE_FINS:      # nadadeiras: laminas finas
        vs = [at_(t, y, o + tilt * (1 if i in (1, 2) else 0) + e) for e in (-.004, .004) for i, (t, y) in enumerate(poly)]
        N = len(poly)
        fc = [tuple(range(N)), tuple(N + i for i in range(N))] + [(i, (i + 1) % N, N + (i + 1) % N, N + i) for i in range(N)]
        fs.solid(vs, fc, [[skin_uv(*poly[i % N]) for i in f] for f in fc])


def tavern_hearth(m, fy):
    """Lareira larga de tijolo com o caldeirao de ensopado. O fogo e do jogo (fire_in)."""
    br, wd, mt, cl, st = tex(m, "tijolo"), tex(m, "madeiras"), tex(m, "metais"), m["pano"], m["pedra"]
    x0, w, d = -RW + .01, .95, .62
    for s in (-1, 1):
        a, b = sorted((fy + s * w, fy + s * (w - .3)))
        block(br, P(x0, a, 0), P(x0 + d, b, 1.3), "-z-x+z")
    inner_flat(cl, P(-RW, fy, 0), Y, X, w - .28, 0, 1.32, .02, 2)
    wd.beam([P(x0 + d / 2 + .03, fy - w - .1, 1.38), P(x0 + d / 2 + .03, fy + w + .1, 1.38)], (d + .1, .17), 1, up=Z)
    block(br, P(x0, fy - w + .12, 1.47), P(x0 + d - .14, fy + w - .12, RH), "-z-x")
    st.beam([P(x0 + d / 2 + .1, fy - w + .31, .03), P(x0 + d / 2 + .1, fy + w - .31, .03)], (d + .2, .06), 4, up=Z)
    fu = m["moveis"]
    for s in (-1, 1):
        fu.tube([P(x0 + .2, fy + s * .3, .11), P(x0 + .42, fy - s * .26, .14 + .04 * s)], .055, 3, n=6)
    c = P(x0 + .34, fy, .56)
    mt.tube([P(x0 + .34, fy - w + .3, 1.18), P(x0 + .34, fy + w - .3, 1.18)], .02, 0, n=6)
    mt.tube([c + Z * h for h in (0, .05, .16, .27, .31)], [.1, .2, .25, .2, .22], 0, n=12)
    m.setdefault("caldo", S.Mesh()).tube([c + Z * .305, c + Z * .322], .205, 3, n=16)      # stew.gdshader: borbulha
    mt.tube([c + P(.216 * math.cos(k * math.pi / 8), .216 * math.sin(k * math.pi / 8), .32) for k in range(16)], .02, 0, n=6, closed=True)
    mt.tube([c + P(0, -.2, .29), c + P(0, -.12, .5), c + P(0, 0, .62), c + P(0, .12, .5), c + P(0, .2, .29)], .012, 0, n=5)
    pike_plaque(m, P(x0 + d - .135, fy, 2.1), Y, X)     # o lucio do recorde em cima da lareira
    for s in (-1, 1): candle(m, P(x0 + d - .06, fy + s * .75, 1.466), .16, 1.35)


def keg(m, c, r, h):
    """Barril deitado, com a torneira para a sala."""
    fu, mt = m["moveis"], tex(m, "metais")
    fu.tube([c + X * h * t for t in (0, .25, .5, .75, 1)], [r * .86, r * .97, r, r * .97, r * .86], 1, n=12)
    for f, k in ((.1, .915), (.34, 1.0), (.66, 1.0), (.9, .915)):
        mt.tube([c + X * (h * f - .02), c + X * (h * f + .02)], r * k + .01, 0, n=12)
    mt.tube([c - Z * r * .45, c - Z * r * .45 - X * .1], .02, 1, n=6)
    mt.tube([c - Z * r * .45 - X * .08 - Z * .05, c - Z * r * .45 - X * .08 + Z * .07], .014, 1, n=6)


def jo_inside(rnd):
    m = {k: S.Mesh() for k in ("parede", "moveis", "pano", "janela", "pedra")}
    fu, cl, li = m["moveis"], m["pano"], m["janela"]
    wl, wd, mt, az = (tex(m, k) for k in ("reboco", "madeiras", "metais", "azulejo"))
    for a, b, n in ((P(-RW, 0, 0), P(-.57, 0, 0), Y), (P(.57, 0, 0), P(RW, 0, 0), Y), (P(-RW, 0, 0), P(-RW, RD, 0), X), (P(RW, 0, 0), P(RW, RD, 0), -X),
                    (P(-RW, RD, 0), P(RW, RD, 0), -Y)):
        wall_face(wl, a, b, n, .8, RH)
        for p, q in ([(a, P(RW, .7, 0)), (P(RW, 3.8, 0), b)] if n == -X else [(a, b)]):      # atras do balcao o azulejo vai do chao ao teto
            wainscot(wd, p, q, n, (6, 6, 1))
    wall_face(wl, P(-.57, 0, 0), P(.57, 0, 0), Y, 1.96, RH)
    m["porta"] = S.Mesh()
    door_inside(cl, m["porta"])
    for c, u, n in ((P(-2.0, 0, 0), X, Y), (P(-RW, 1.15, 0), Y, X), (P(2.75, RD, 0), X, -Y)):
        inner_window(cl, li, c, u, n, .4, 1.15, 1.85)
    floor(tex(m, "terracota"), -RW - .05, RW + .05, -.05, RD + .05, 0)
    stair_up(m, rnd)
    # balcao de mogno com pe de latao, e as prateleiras de garrafas no azulejo
    x, y0, y1 = 2.18, .98, 3.7   # atras dele cabe quem serve (test_espaco)
    k = 13
    for i in range(k):
        y = y0 + (y1 - y0) * (i + .5) / k
        wd.beam([P(x - .16 - .004 * (i % 2), y, 0), P(x - .16 - .004 * (i % 2), y, 1.0)], ((y1 - y0) / k - .004, .05), (1, 7, 7)[i % 3], up=X)
    for y in (y0 + .03, y1 - .03): wd.beam([P(x + .066, y, .003), P(x + .066, y, .997)], (.4, .05), 1, up=Y)
    wd.beam([P(x + .02, y0 - .07, 1.03), P(x + .02, y1 + .07, 1.03)], (.58, .07), 7, up=Z)
    mt.tube([P(x - .27, y0 + .05, .17), P(x - .27, y1 - .05, .17)], .022, 1, n=7)
    for y in (y0 + .2, (y0 + y1) / 2, y1 - .2): mt.tube([P(x - .27, y, .17), P(x - .17, y, .17)], .016, 1, n=6)
    for y in (1.18, 1.5, 3.3): mug(m, P(x - .06, y, 1.065), d=-Y)
    q = P(x + .05, 2.2, 1.065)
    tex(m, "palhinha").tube([q, q + Z * .05, q + Z * .1], [.14, .19, .21], 3, n=11)
    for i in range(5):
        a = i * 1.256
        cl.tube([q + P(.1 * math.cos(a), .1 * math.sin(a), z) for z in (.07, .11, .16)], [.04, .07, .02], 3, n=7)      # paezinhos
    for y in (1.48, 2.12, 2.76, 3.4): stool(fu, P(1.6, y, 0), .66)
    skin(az, P(RW - .012, 0, 0), Y, -X, lambda z: .7, lambda z: 3.8, heights(0, RH))
    for z in (1.02, 1.42, 1.82):
        wd.beam([P(RW - .15, .72, z), P(RW - .15, 3.78, z)], (.26, .04), 1, up=Z)
        for i in range(9):
            q = P(RW - .16, .93 + .33 * i, z + .02)
            if (i + round(z * 10)) % 4 == 3:
                mug(m, q, False, -Y)
                continue
            bottle(m, q, rnd.uniform(.27, .32), rnd.choice((6, 6, 4, 5, 3, 3)), rnd.uniform(.5, .9))
    for y in (.7, 3.8): wd.beam([P(RW - .15, y, .93), P(RW - .15, y, 2.1)], (.27, .05), 1, up=Y)
    # barris de cerveja no canto
    for y, z in ((4.2, .42), (4.84, .42), (4.52, .97)): keg(m, P(2.68, y, z), .31, .86)
    for x_ in (2.85, 3.35): wd.beam([P(x_, 3.92, .06), P(x_, 5.12, .06)], (.12, .12), 1, up=Z)
    tavern_hearth(m, 3.35)
    # mesas e tapete de retalhos
    for c, w, d in TABLES:
        c = P(c[0], c[1], 0)
        oak_table(m, c, w, d)
        for s in (-1, 1):
            q = c + X * s * (w / 2 + .3)
            wd.beam([q + Y * -d * .42 + Z * .44, q + Y * d * .42 + Z * .44], (.28, .06), 2, up=Z)
            for t in (-1, 1): wd.beam([q + Y * t * d * .3, q + Y * t * d * .3 + Z * .41], (.07, .22), 1, up=Y)
    slate(fu, cl, P(1.05, .3, 0), Y)
    # roda de leme com velas no teto
    c = P(-.6, 2.4, 2.25)
    fu.tube([c + P(.5 * math.cos(i * math.pi / 8), .5 * math.sin(i * math.pi / 8), 0) for i in range(16)], .035, 3, n=6, closed=True)
    for i in range(4):
        a = i * math.pi / 4
        d = P(math.cos(a), math.sin(a), 0) * .62
        fu.tube([c - d + Z * .004 * i, c + d + Z * .004 * i], .02, 1, n=6)
    fu.tube([c - Z * .04, c + Z * .07], .1, 3, n=8)
    cl.tube([c + Z * .07, c + Z * (RH - 2.25)], .014, 7, n=5)
    for i in range(8):
        a = i * math.pi / 4 + .39
        q = c + P(.5 * math.cos(a), .5 * math.sin(a), .03)
        cl.tube([q, q + Z * .14], .03, 0, n=7)
        flame(m, q + Z * .14, .12)
    finish_room("jo", m)


def jo_upstairs(rnd):
    """Os quartos: duas camas de hospede separadas por biombos de pano, e a cama da Jo no fundo."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl, li = m["moveis"], m["pano"], m["janela"]
    keep = RW, RD, RH
    w, dep = 3.0, 5.4
    globals().update(RW=w, RD=dep, RH=2.585)
    pp, wd, te, mt = (tex(m, k) for k in ("papel_listra", "madeiras", "tecidos", "metais"))
    for a, b, n in ((P(-w, 0, 0), P(w, 0, 0), Y), (P(-w, 0, 0), P(-w, dep, 0), X), (P(w, 0, 0), P(w, dep, 0), -X), (P(-w, dep, 0), P(w, dep, 0), -Y)):
        wall_face(pp, a, b, n, .8, RH)
        wainscot(wd, a, b, n, (0, 0, 2))
    for c, u, n in ((P(0, 0, 0), X, Y), (P(-w, 2.55, 0), Y, X), (P(w, 2.4, 0), Y, -X), (P(-.4, dep, 0), X, -Y)):
        inner_window(cl, li, c, u, n, .38, 1.1, 1.8)
    stair_hole(m, rnd, w, dep)
    def quilt(x0, x1, y0, row):
        for k in range(5):
            yy = y0 + .13 + .24 * k
            te.beam([P(x0 + .05, yy, .57 + .003 * (k % 2)), P(x1 - .05, yy, .57 + .003 * (k % 2))], (.238, .03), row, up=Z, u0=0)
    for x, row in ((-2.36, 0), (2.36, 1)):
        c = P(x, 1.07, 0)
        def one():
            bed(fu, cl, x - .55, x + .55, .1, 2.04, 0, (0,) * 3)
            quilt(x - .55, x + .55, .14, row)
        turned((fu, cl, te), one, c, math.pi)
        s = -1 if x < 0 else 1
        # biombo de pano e mesinha com vela
        for j, (ya, yb) in enumerate(((.08, .62), (.64, 1.18), (1.2, 1.74))):
            xs = s * (1.52 + .05 * (j % 2))
            for y in (ya + .02, yb - .02): wd.beam([P(xs, y, .02), P(xs, y, 1.36)], (.045, .045), 1, up=X)
            for z in (.12, 1.32): wd.beam([P(xs, ya + .03, z), P(xs, yb - .03, z)], (.045, .04), 1, up=X)
            for k in range(3):
                y = ya + .05 + (yb - ya - .1) * (k + .5) / 3
                te.beam([P(xs, y, .14), P(xs, y, 1.3)], ((yb - ya - .1) / 3 - .002, .014), 3, up=X, u0=0)
    # lavatorio debaixo da janela da frente
    t = P(0, .32, 0)
    wd.beam([t, t + Z * .7], (.9, .42), 4, up=Y)
    wd.beam([t + P(-.5, .01, .73), t + P(.5, .01, .73)], (.48, .06), 1, up=Z)
    for s in (-1, 1):
        wd.beam([t + P(s * .22, .215, .1), t + P(s * .22, .215, .62)], (.38, .02), 0, up=Y)
        mt.tube([t + P(s * .06, .225, .4), t + P(s * .06, .26, .4)], [.014, .02], 1, n=6)
    q = t + P(-.14, 0, .76)
    cl.tube([q, q + Z * .03, q + Z * .1], [.09, .16, .2], 0, n=12)
    cl.tube([q + Z * .085, q + Z * .093], .175, 5, n=12)
    q = t + P(.27, 0, .76)
    cl.tube([q + Z * z for z in (0, .06, .16, .22, .27)], [.06, .09, .07, .045, .06], 5, n=10)
    # cama da Jo com colcha de retalhos, bau e tapete
    bed(fu, cl, w - 1.35, w - .06, 3.05, 5.2, 0, (0,) * 4, 2)
    for k in range(6):
        yy = 3.18 + .24 * k
        te.beam([P(w - 1.3, yy, .57 + .003 * (k % 2)), P(w - .11, yy, .57 + .003 * (k % 2))], (.238, .03), 5, up=Z)
    c = P(0, 2.2, 0)
    for r, row, h in ((.8, 4, .006), (.62, 0, .012), (.42, 3, .018)): cl.tube([c, c + Z * h], r, row, n=20)
    c = P(-2.55, 5.12, 0)
    wd.beam([c, c + Z * 1.75], (.8, .46), 2, up=Y)
    for s in (-1, 1):
        wd.beam([c + P(s * .19, -.235, .12), c + P(s * .19, -.235, 1.62)], (.35, .02), 7, up=Y)
        mt.tube([c + P(s * .05, -.245, .9), c + P(s * .05, -.28, .9)], [.014, .022], 1, n=6)
    wd.beam([c + P(-.44, 0, 1.78), c + P(.44, 0, 1.78)], (.54, .07), 1, up=Z)
    finish_room("jo_sotao", m)
    globals().update(RW=keep[0], RD=keep[1], RH=keep[2])
