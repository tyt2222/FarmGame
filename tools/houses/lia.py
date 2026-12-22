"""Lia Hart, a pintora: celeiro reformado em atelie, de telhado quebrado (duas inclinacoes de cada lado), janelao na frente,
claraboia e um terraco com pergolado e cavalete do lado do farol.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def bz(x):
    """Altura da face de baixo do telhado em x: ingreme do beiral ate o joelho (KNEE) e mais deitado dali a cumeeira."""
    kx, kz = KNEE
    x = abs(x)
    return (kz - (x - kx) * (kz - EAVE) / (W - kx) if x > kx else kz + (kx - x) * (RIDGE - kz) / kx) + .13


def barn_half(z):
    """Meia largura da parede na altura z."""
    kx, kz = KNEE
    z -= .13
    if z > kz: return max(0, kx * (RIDGE - z) / (RIDGE - kz))
    return min(W, kx + (kz - z) * (W - kx) / (kz - EAVE))


def lia_body(m, rnd):
    wl, gb, paint, g = m["paredes"], m["oitao"], m["janela"], m["estrutura"]
    d0, d1, dz = DOOR
    keep = T.WALL_ROWS, ROWS
    T.WALL_ROWS = globals()["ROWS"] = (0,)
    lo, hi = (lambda z: -barn_half(z)), barn_half
    bx, bh, b0, b1 = LOFT
    boards(gb, rnd, P(0, Y0, 0), X, -Y, lo, hi, 0, 9, [(d0, d1, -1, dz), (-bh, bh, b0, b1)] + [(x - h, x + h, z0, z1) for x, h, z0, z1 in WIN_FRONT])
    x, h, z0, z1 = WIN_BACK
    boards(gb, rnd, P(0, Y1, 0), -X, Y, lo, hi, 0, 9, [(-x - h, -x + h, z0, z1)])
    y, h, z0, z1 = WIN_SIDE
    for sx in (-1, 1):
        a, b = (P(W, Y0, 0), P(W, Y1, 0)) if sx > 0 else (P(-W, Y1, 0), P(-W, Y0, 0))
        t = (lambda q: (q - Y0) / (Y1 - Y0)) if sx > 0 else (lambda q: (Y1 - q) / (Y1 - Y0))
        T.wall(wl, rnd, a, b, X * sx, lambda _: bz(W) - .02, [(min(t(y - h), t(y + h)), max(t(y - h), t(y + h)), z0, z1)])
        window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
        corner(g, sx, Y0, -1)
        corner(g, sx, Y1, 1)
    T.WALL_ROWS, globals()["ROWS"] = keep
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    x, h, z0, z1 = WIN_BACK
    window(paint, P(x, Y1, 0), -X, Y, h, z0, z1)
    # janelao do atelie: vidro azulado, moldura grossa e a grade de 4 por 3
    paint.beam([P(-bh - .04, Y0 + .02, (b0 + b1) / 2), P(bh + .04, Y0 + .02, (b0 + b1) / 2)], (b1 - b0 + .1, .03), 5, up=Y)
    for sx in (-1, 1):
        paint.beam([P(sx * (bh + .05), Y0 - .085, b0 - .094), P(sx * (bh + .05), Y0 - .085, b1 + .094)], (.11, .06), 0, up=-Y)
    for z in (b0 - .05, b1 + .05):
        paint.beam([P(-bh - .12, Y0 - .095, z), P(bh + .12, Y0 - .095, z)], (.11, .06), 0, up=-Y)
    paint.beam([P(-bh - .16, Y0 - .14, b0 - .115), P(bh + .16, Y0 - .14, b0 - .115)], (.17, .05), 0, up=Z)
    for k in (1, 2, 3):
        x = -bh + 2 * bh * k / 4
        paint.beam([P(x, Y0 - .03, b0 - .01), P(x, Y0 - .03, b1 + .01)], (.04, .04), 0, up=-Y)
    for k in (1, 2):
        z = b0 + (b1 - b0) * k / 3
        paint.beam([P(-bh - .01, Y0 - .034, z), P(bh + .01, Y0 - .034, z)], (.04, .04), 0, up=-Y)
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, EAVE)
    door(paint)


def barn_roof(m, rnd):
    rf, trim, paint = m["telhado"], m["beiral"], m["janela"]
    kx, kz = KNEE
    ridge, y0, y1 = P(0, 0, RIDGE + .14), ROOF_Y[0], ROOF_Y[1]
    edge, planes = {}, {}
    for s in (-1, 1):
        ex = W + .2
        eave, knee = P(s * ex, 0, bz(ex) + .01), P(s * kx, 0, kz + .14)
        for k, (a, b) in enumerate(((eave, knee), (knee, ridge))):
            us = (b - a).normalized()
            nrm = V((s * abs(us.z), 0, abs(us.x))).normalized()
            start = a - us * (.1 if k else 0)       # a agua de cima passa um pouco da de baixo
            shingles(rf, rnd, start + nrm * (.03 if k else 0), us, nrm, (b - start).length, cross=(s > 0) != (k > 0))
            planes[s, k] = (a, b, us, nrm)
        a, b, us, nrm = planes[s, 0]
        trim.beam([a - us * .025 + nrm * .07 + Y * y0, a - us * .025 + nrm * .07 + Y * y1], (.05, .22), 0, up=nrm)
        mid = (nrm + planes[s, 1][3]).normalized()
        edge[s] = (a + nrm * .08 - us * .058, knee + mid * .09)
    c = abs(planes[1, 1][3].z)
    c2 = planes[1, 0][3].dot((planes[1, 0][3] + planes[1, 1][3]).normalized())
    for yy in (y0 - .031, y1 + .031):
        path = [edge[-1][0], edge[-1][1], ridge + Z * (.09 / c), edge[1][1], edge[1][0]]
        trim.beam([p + Y * yy for p in path], [(.24, .05), (.24 / c2, .05), (.24 / c, .05), (.24 / c2, .05), (.24, .05)], 0, up=Y)
    rf.tube([ridge + Z * .11 + Y * (y0 - .03), ridge + Z * .11 + Y * (y1 + .03)], .095, ROOF[0], n=8)
    # claraboia na agua ingreme do lado do terraco
    a, b, us, nrm = planes[1, 0]
    size = (b - a).length
    lo, hi, ya, yb = .34, size - .3, 2.5, 4.7
    at_ = lambda u, y, d: a + us * u + nrm * d + Y * y
    paint.beam([at_((lo + hi) / 2, ya, .09), at_((lo + hi) / 2, yb, .09)], (hi - lo, .09), 5, up=nrm)
    for u in (lo, hi):
        paint.beam([at_(u, ya - .06, .115), at_(u, yb + .06, .115)], (.11, .12), 0, up=nrm)
    for y in (ya, yb):
        paint.beam([at_(lo, y, .111), at_(hi, y, .111)], (.11, .12), 0, up=nrm)
    for k in (1, 2, 3):
        y = ya + (yb - ya) * k / 4
        paint.beam([at_(lo, y, .12), at_(hi, y, .12)], (.045, .05), 0, up=nrm)
    paint.beam([at_((lo + hi) / 2, ya, .125), at_((lo + hi) / 2, yb, .125)], (.045, .05), 0, up=nrm)
    # cano do fogareiro
    o = m["objetos"]
    p = P(-1.0, 4.9, 0)
    o.tube([p + Z * (bz(1.0) - .1), p + Z * 5.15], .085, 2, n=8)
    o.tube([p + Z * 5.1, p + Z * 5.2, p + Z * 5.32], [.16, .15, .03], 2, n=8)


def balusters(paint, a, b, up, lift=0.0):
    """Guarda-corpo branco de balaustres."""
    lift = Z * lift
    paint.beam([a + Z * .9 + lift, b + Z * .9 + lift], (.11, .05), 0, up=Z)
    paint.beam([a + Z * .16 + lift, b + Z * .16 + lift], (.08, .05), 0, up=Z)
    n = round((b - a).length / .17)
    for i in range(1, n):
        q = a.lerp(b, i / n)
        paint.beam([q + Z * .18, q + Z * .88], (.045, .045), 0, up=up)


def terrace(m, rnd):
    """Terraco do lado +X, junto da varanda: pedra embaixo, piso de tabua, guarda-corpo e pergolado branco."""
    st, fl, paint = m["pedra"], m["piso"], m["janela"]
    x2, y2 = ANNEX
    stones(st, rnd, P(W + .21, -.045, 0), P(x2 + .2, -.045, 0), -Y)
    stones(st, rnd, P(x2 + .04, -.207, 0), P(x2 + .04, y2 + .207, 0), X)
    stones(st, rnd, P(x2 + .2, y2 + .04, 0), P(W + .21, y2 + .04, 0), Y)
    x = W + .075
    while x < x2 + .05:
        w = min(rnd.uniform(.20, .26), x2 + .06 - x)
        fl.beam([P(x + w / 2, -.01 - rnd.uniform(0, .03), -.039), P(x + w / 2, y2 + .02 + rnd.uniform(0, .03), -.039)], (w - .012, .07), rnd.choice((0, 1, 2, 4)), up=Z)
        x += w
    e, r, k = W - .06, x2 - .06, y2 - .06
    balusters(paint, P(-e, .06, 0), P(-.92, .06, 0), Y)
    balusters(paint, P(.92, .06, 0), P(r, .06, 0), Y)
    balusters(paint, P(-e, .06, 0), P(-e, Y0 - .12, 0), X, .006)
    balusters(paint, P(r, .06, 0), P(r, k, 0), X, .006)
    balusters(paint, P(r, k, 0), P(W + .12, k, 0), Y)
    for x, y in ((-e, .06), (-.92, .06), (.92, .06), (-e, Y0 - .12), (W + .12, k)):   # pilaretes
        paint.beam([P(x, y, 0), P(x, y, .97)], (.1, .1), 0, up=X)
        paint.beam([P(x, y, .97), P(x, y, 1.0)], (.14, .14), 0, up=X)
    i = W + .36
    for x in (i, r):
        for y in (.06, k):
            paint.beam([P(x, y, 0), P(x, y, 2.2)], (.12, .12), 0, up=X)
    for y in (.06, k):
        paint.beam([P(i - .16, y, 2.24), P(r + .22, y, 2.24)], (.09, .13), 0, up=Z)
    for j in range(7):
        x = i - .02 + (r + .06 - i) * j / 6
        paint.beam([P(x, -.2, 2.345), P(x, k + .26, 2.345)], (.06, .1), 0, up=Z)


# ------------------------------------------------------------------ quadros
def picture(g, c, u, v, n, w, h, motif):
    """Quadro pintado em formas chapadas. c: meio; u, v: direita e cima; n: para quem olha; w, h: meia largura e meia altura."""
    a = h / w
    def poly(pts, row, k):
        lo, hi = min(p[1] for p in pts), max(p[1] for p in pts)
        g.solid([c + u * (x * w) + v * (y * h) + n * (.005 + .005 * k) for x, y in pts], [tuple(range(len(pts)))],
                [[(x * w / B.TILE + .3 * k, tv(row, .15 + .7 * (hi - y) / (hi - lo))) for x, y in pts]])
        g.bm.faces.ensure_lookup_table()
        f = g.bm.faces[-1]
        f.normal_update()
        if f.normal.dot(n) < 0: f.normal_flip()
    rect = lambda x0, y0, x1, y1, row, k: poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], row, k)
    disc = lambda x, y, r, row, k, s=1.0: poly([(x + r * s * a * math.cos(i * math.pi / 5), y + r * math.sin(i * math.pi / 5)) for i in range(10)], row, k)
    if motif == "farol":
        rect(-1, -1, 1, 1, 5, 0)
        disc(-.5, .5, .24, 3, 1)
        rect(-1, -1, 1, -.45, 6, 1)
        poly([(-.25, -.62), (0, -.3), (.75, -.3), (.95, -.62)], 3, 2)
        side = lambda y: .17 - .06 * (y + .35) / .9
        for i in range(5):
            y0, y1 = -.35 + i * .18, -.35 + (i + 1) * .18
            poly([(.4 - side(y0), y0), (.4 + side(y0), y0), (.4 + side(y1), y1), (.4 - side(y1), y1)], (0, 4)[i % 2], 3)
        rect(.32, .55, .48, .68, 3, 3)
        poly([(.25, .68), (.55, .68), (.4, .88)], 4, 3)
    elif motif == "por":
        rect(-1, -1, 1, 1, 3, 0)
        disc(0, -.1, .5, 4, 1)
        rect(-1, -1, 1, -.15, 5, 2)
        for i, r in enumerate((.4, .27, .15)):
            rect(-r, -.38 - .2 * i, r, -.3 - .2 * i, 4, 3)
    elif motif == "barco":
        rect(-1, -1, 1, 1, 0, 0)
        rect(-1, -1, 1, -.4, 5, 1)
        poly([(-.4, -.6), (.4, -.6), (.6, -.25), (-.6, -.25)], 4, 2)
        poly([(.02, -.18), (.5, -.18), (.02, .8)], 3, 2)
        poly([(-.05, -.18), (-.4, -.18), (-.05, .6)], 6, 2)
    elif motif == "peixe":
        rect(-1, -1, 1, 1, 6, 0)
        disc(-.1, 0, .5, 3, 1, 1.3)
        poly([(.35, 0), (.8, .45), (.8, -.45)], 4, 2)
        disc(-.42, .12, .09, 2, 2)
    elif motif == "flor":
        rect(-1, -1, 1, 1, 5, 0)
        rect(-.05, -1, .05, 0, 6, 1)
        for i in range(5):
            disc(.42 * a * math.cos(i * 1.257 + .3), .15 + .42 * math.sin(i * 1.257 + .3), .27, 0, 2 + i * .2)
        disc(0, .15, .22, 3, 4)


def easel(fu, cl, c, f, motif, w=.36, h=.3):
    """Cavalete virado para f, com um quadro."""
    u = (-f).cross(Z)
    n = (f + Z * .2).normalized()
    v = (Z - f * .2).normalized()
    for s in (-1, 1):
        fu.beam([c + u * s * .3 + f * .14, c + u * s * .07 - f * .16 + Z * 1.5], (.045, .035), 3, up=f)
    fu.beam([c - f * .5, c - f * .17 + Z * 1.42], (.045, .035), 3, up=f)
    p = c + f * .055 + Z * .78
    fu.beam([p - u * .4, p + u * .4], (.12, .035), 1, up=Z)
    q = p + Z * .03 + v * h - f * .02
    cl.beam([q - u * (w + .015), q + u * (w + .015)], (2 * h + .03, .03), 0, up=n)
    picture(cl, q + n * .015, u, v, n, w, h, motif)


def stool(fu, s, h=.5):
    for a in range(3):
        d = P(math.cos(a * 2.094), math.sin(a * 2.094), 0)
        fu.beam([s + d * .19, s + d * .1 + Z * (h - .04)], (.045, .045), 3, up=d.cross(Z))
    fu.tube([s + Z * (h - .05), s + Z * h], .19, 1, n=10)


def paint_table(fu, cl, c, f, w=.36, d=.2, h=.7):
    """Mesinha com potes de tinta, pinceis e a paleta. f: para onde fica a frente."""
    u = f.cross(Z)
    for a in (-1, 1):
        for b in (-1, 1):
            fu.beam([c + u * a * (w - .05) + f * b * (d - .05), c + u * a * (w - .05) + f * b * (d - .05) + Z * (h - .02)], (.055, .055), 3, up=f)
    fu.beam([c - u * w + Z * h, c + u * w + Z * h], (2 * d, .05), 1, up=Z)
    t = c + Z * (h + .025)
    for k, row in enumerate((4, 3, 6, 5)):
        q = t + u * (-w + .1 + k * .125) - f * (d - .1)
        cl.tube([q, q + Z * .09], .045, 0, n=8)
        cl.tube([q + Z * .09, q + Z * .096], .037, row, n=8)
    q = t + u * (w - .1) - f * (d - .1)
    cl.tube([q, q + Z * .13], .05, 5, n=8)
    for k in range(4):
        e = q + u * .05 * math.cos(k * 1.7) + f * .05 * math.sin(k * 1.7) + Z * .27
        fu.tube([q + Z * .06, e], .008, 3, n=4)
        cl.tube([e, e + Z * .045], [.014, .004], (4, 5, 0, 3)[k], n=5)
    q = t - u * .06 + f * (d - .12)
    fu.tube([q, q + Z * .018], .1, 4, n=10)
    for k, row in enumerate((4, 3, 6, 5, 0)):
        p = q + u * .062 * math.cos(k * 1.2) + f * .062 * math.sin(k * 1.2) + Z * .018
        cl.tube([p, p + Z * .008], .02, row, n=6)


def splashes(o, rnd, c, spread, n):
    for k in range(n):
        q = c + P(rnd.uniform(-1, 1) * spread, rnd.uniform(-1, 1) * spread, .003)
        o.tube([q, q + Z * (.006 + .001 * k)], rnd.uniform(.035, .07), (4, 3, 5, 6, 0)[k % 5], n=8)


def canvas(o, c, u, back, w, h, motif):
    """Tela encostada na parede: c no chao, back para onde ela se inclina."""
    v = (Z + back * .2).normalized()
    n = (Z * .2 - back).normalized()
    q = c + v * h
    o.beam([q - u * w, q + u * w], (2 * h, .03), 0, up=n)
    picture(o, q + n * .015, u, v, n, w - .015, h - .015, motif)


def lia_things(g, o, rnd):
    f = P(-.72, -.69, 0).normalized()     # o cavalete olha para quem chega; atras dele fica o farol
    e = P(3.95, 2.35, 0)
    easel(g, o, e, f, "farol", .42, .34)
    stool(g, e + f * .95)
    paint_table(g, o, P(4.35, .95, 0), -X)
    splashes(o, rnd, e + f * .45, .35, 5)
    canvas(o, P(-1.45, Y0 - .3, 0), X, Y, .3, .25, "por")
    canvas(o, P(1.35, Y0 - .3, 0), X, Y, .24, .29, "flor")


def lia_dress(o, rnd):
    x2, y2 = ANNEX
    for x, h, z0, z1 in WIN_FRONT:
        flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)
    i, r, k = W + .36, x2 - .06, y2 - .06
    climb(o, rnd, P(r, .06, .05), P(r, .06, 2.15), r=.11, turns=2.4)
    climb(o, rnd, P(i, k, .05), P(i, k, 2.15), r=.11, turns=2.4)
    for j in range(12):   # primavera por cima do pergolado, mais cheia nas duas quinas de onde sobe
        a = (j % 6) / 5
        x, y = (r - 1.5 * a, .1 + .35 * (j % 2)) if j < 6 else (i + 1.4 * a, k - .1 - .35 * (j % 2))
        q = P(x, y, 2.39)
        sprout(q, "muda_%d" % (j % 2), .62, P(rnd.uniform(-.3, .3), rnd.uniform(-.3, .3), 1).normalized())
        if j % 2 == 0: sprout(q + P(.1, .06, .03), "flores_%d" % (j // 2 % 5), .6)
    for x, y in ((r - .3, -.18), (r - .9, -.18), (i + .4, k + .22), (i + 1.1, k + .22), (r + .1, .8)):
        hang(o, rnd, P(x, y, 2.3), rnd.uniform(.3, .55))
    pot(o, rnd, P(-1.95, .38, 0), plant="folhas")
    pot(o, rnd, P(W + .4, y2 - .45, 0))
    lantern(o, P((i + r) / 2, y2 / 2, 2.3), .15)


def framed(fu, cl, c, n, w, h, motif):
    """Quadro com moldura de madeira na parede."""
    u = (-n).cross(Z)
    fu.beam([c + n * .016 - u * (w + .05), c + n * .016 + u * (w + .05)], (2 * h + .1, .024), 3, up=n)
    picture(cl, c + n * .03, u, Z, n, w, h, motif)


def lia_inside(rnd):
    """Dentro do atelie: tres janelas no fundo, cavalete grande no meio, galeria na parede, mesa de tintas, cama e biombo."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(-.55, .42), (.55, .42), (1.65, .42)], 1.3, 1.5)
    # cavalete no meio, de frente para a porta
    e = P(.75, 3.75, 0)
    f = P(-.35, -.94, 0).normalized()
    easel(fu, cl, e, f, "barco", .5, .4)
    stool(fu, e + f * 1.05 + X * .1)
    paint_table(fu, cl, P(1.75, 3.2, 0), -Y, .38, .22)
    for k, (r, row) in enumerate(((1.15, 4), (.92, 3), (.68, 0), (.42, 6))):   # tapete redondo em aneis
        cl.tube([P(.55, 2.9, .002), P(.55, 2.9, .008 + .005 * k)], r, row, n=20)
    # galeria na parede da esquerda e nas laterais da porta
    for y, z, w, h, motif in ((2.35, 1.75, .36, .28, "por"), (3.2, 1.5, .27, .34, "flor"), (3.18, 2.2, .26, .2, "barco"), (2.35, 1.12, .3, .2, "peixe")):
        framed(fu, cl, P(-RW, y, z), X, w, h, motif)
    framed(fu, cl, P(-1.7, 0, 1.6), Y, .36, .28, "peixe")
    framed(fu, cl, P(1.75, 0, 1.6), Y, .4, .32, "farol")
    # cama no canto do fundo e o biombo de tres folhas coloridas
    bed(fu, cl, -RW + .06, -RW + 1.3, RD - 2.1, RD - .06, 0, tex(m, "colcha_lia"))
    path = [P(-2.02, RD - .3, 0), P(-1.86, RD - .85, 0), P(-2.06, RD - 1.38, 0), P(-1.88, RD - 1.92, 0)]
    for k in range(3):
        a, b = path[k], path[k + 1]
        d = (b - a).normalized()
        n = d.cross(Z)
        for q in (a + d * .025, b - d * .025):
            fu.beam([q, q + Z * 1.62], (.045, .045), 3, up=n)
        for z in (.12, 1.58):
            fu.beam([a + d * .03 + Z * z, b - d * .03 + Z * z], (.07, .035), 3, up=n)
        cl.beam([(a + b) / 2 + Z * .15, (a + b) / 2 + Z * 1.55], ((b - a).length - .09, .015), (5, 3, 6)[k], up=n)
    # bancada de tintas na parede da direita, com prateleira de potes
    bx, b0, b1 = RW - .34, 2.3, 4.0
    for y in (b0 + .07, b1 - .07):
        for dx in (-.2, .22):
            fu.beam([P(bx + dx, y, 0), P(bx + dx, y, .8)], (.075, .075), 3, up=X)
    for k in range(3):
        fu.beam([P(bx - .19 + k * .19, b0, .83), P(bx - .19 + k * .19, b1, .83)], (.182, .06), (1, 4, 0)[k], up=Z)
    fu.beam([P(bx, b0 + .08, .28), P(bx, b1 - .08, .28)], (.42, .04), 2, up=Z)
    for z in (1.5, 1.88):
        fu.beam([P(RW - .13, b0 + .1, z), P(RW - .13, b1 - .1, z)], (.24, .035), 1, up=Z)
        for k in range(7):
            q = P(RW - .13, b0 + .26 + k * .2, z + .018)
            cl.tube([q, q + Z * .12], .06, (0, 1)[k % 2], n=8)
            cl.tube([q + Z * .12, q + Z * .126], .05, (4, 3, 6, 5, 0, 4, 3)[(k + int(z * 10)) % 7], n=8)
    for k, row in enumerate((5, 4, 3)):     # panos dobrados
        cl.beam([P(bx, b0 + .22, .877 + .034 * k), P(bx, b0 + .54, .877 + .034 * k)], (.3, .032), row, up=Z)
    q = P(bx + .05, 3.45, .86)               # jarro com pinceis grandes
    cl.tube([q, q + Z * .08, q + Z * .2], [.07, .09, .06], 5, n=10)
    for k in range(5):
        t = q + P(.08 * math.cos(k * 1.3), .08 * math.sin(k * 1.3), .4)
        fu.tube([q + Z * .14, t], .01, 3, n=4)
        cl.tube([t, t + Z * .06], [.018, .005], (4, 5, 3, 6, 0)[k], n=5)
    for k, (h, motif) in enumerate(((.4, None), (.34, None), (.3, "por"))):   # telas guardadas em pe, embaixo da janela
        y, c = 1.2 + .09 * k, P(RW - .14 - .06 * k, 1.3 + .08 * k, 0)
        v = (Z + X * .16).normalized()
        n = (Z * .16 - X).normalized()
        cl.beam([c + v * h - Y * (h * 1.15), c + v * h + Y * (h * 1.15)], (2 * h, .03), 0, up=n)
        if motif: picture(cl, c + v * h + n * .015, X.cross(Z), v, n, h * 1.1, h * .95, motif)
    # fogareiro e a mesinha do cha, no canto do fundo a direita
    st = P(RW - .5, RD - .5, 0)
    cl.beam([st + Z * .0, st + Z * .62], (.52, .46), 2, up=Y)
    cl.beam([st + Z * .62, st + Z * .67], (.6, .54), 1, up=Y)
    cl.beam([st - Y * .235 + Z * .2, st - Y * .235 + Z * .44], (.28, .014), 4, up=Y)
    cl.tube([st + P(.05, .08, .66), st + P(.05, .08, RH + .2)], .07, 2, n=8)
    cl.tube([st + P(-.13, -.08, .67), st + P(-.13, -.08, .76), st + P(-.13, -.08, .84)], [.09, .1, .05], 3, n=10)
    # poltrona perto da porta, a esquerda
    a = P(-RW + .62, 1.3, 0)
    cl.beam([a + P(-.05, 0, .0), a + P(-.05, 0, .4)], (.66, .688), 4, up=Y)
    cl.beam([a + P(-.32, 0, .2), a + P(-.4, 0, .98)], (.71, .17), 4, up=X)
    for s in (-1, 1):
        cl.beam([a + P(-.36, s * .4, .3), a + P(.3, s * .4, .3)], (.16, .6), 4, up=Z)
    cl.beam([a + P(-.2, 0, .45), a + P(.26, 0, .45)], (.62, .11), 3, up=Z)
    cl.beam([a + P(-.23, 0, .53), a + P(-.29, 0, .82)], (.4, .12), 5, up=X)   # almofada
    splashes(cl, rnd, P(1.6, 2.35, 0), .3, 4)
    finish_room("lia", m)
