"""Moveis da vila: um modelo so de cada, igual em todas as casas. O que muda de um morador para outro e a cor de destaque
(a da colcha) e o acabamento da parede (FINISH, em HOMES). Pedaco de build_houses.py."""

# acabamentos que se repetem entre as casas: fileiras de `pintadas` das tabuas de cima e do lambri de baixo
FINISHES = {
    "azul": ((0, 1, 2), (3,)),
    "verde": ((0, 1, 2), (4,)),
    "ocre": ((0, 1, 2), (5,)),
    "madeira": ((0, 1, 2), (6, 7, 6)),
}


def panel(g, a, b, n, rows, h=.76):
    """Lambri de tabuas em pe, baixo o bastante para passar por baixo do peitoril das janelas, com regua e rodape."""
    size, d = (b - a).length, (b - a).normalized()
    k = max(1, round(size / .2))
    for i in range(k):
        o = n * (.006 + .005 * (i % 2))
        p, q = a + d * size * i / k + o, a + d * size * (i + 1) / k + o
        row, u = rows[i % len(rows)], i * .23
        quad(g, [p, q, q + Z * h, p + Z * h], [(u, tv(row, 1)), (u, tv(row, 0)), (u + .5, tv(row, 0)), (u + .5, tv(row, 1))], n)
    mid = (a + b) / 2
    inner_flat(g, mid, d, n, size / 2, h - .03, h + .05, .024, 2)
    inner_flat(g, mid, d, n, size / 2, 0, .1, .02, 2)


def finish_walls(m, name, door=True):
    """Lambri em volta da sala toda, menos na porta."""
    g = tex(m, "pintadas")
    front = ((P(-RW, 0, 0), P(-.57, 0, 0), Y), (P(.57, 0, 0), P(RW, 0, 0), Y)) if door else ((P(-RW, 0, 0), P(RW, 0, 0), Y),)
    for a, b, n in front + ((P(-RW, 0, 0), P(-RW, RD, 0), X), (P(RW, 0, 0), P(RW, RD, 0), -X), (P(-RW, RD, 0), P(RW, RD, 0), -Y)):
        panel(g, a, b, n, FINISHES[name][1])


def chest(m, c, u, w=.84, d=.46):
    """Bau de tabuas com a tampa abaulada, duas cintas de ferro e o fecho de latao. u: o comprimento; a frente olha para Z x u."""
    fu, mt = m["moveis"], tex(m, "metais")
    f = Z.cross(u)
    if f.y > 0: f = -f
    for k in range(3):                                  # tabuas da frente e de tras, cabeceiras por dentro
        z = .075 + .13 * k
        for s in (-1, 1):
            e = d / 2 - .02 - .004 * (k % 2)
            fu.beam([c + f * s * e - u * w / 2 + Z * z, c + f * s * e + u * w / 2 + Z * z], (.124, .04), (3, 2, 3)[k], up=f)
    for s in (-1, 1):
        fu.beam([c + u * s * (w / 2 - .035) + Z * .02, c + u * s * (w / 2 - .035) + Z * .39], (d - .09, .04), 2, up=u)
    arc = [(math.cos(t), math.sin(t)) for t in (math.pi * k / 5 for k in range(6))]
    lid = lambda a, x, r, h: c + u * x + f * a[0] * r + Z * (.41 + a[1] * h)
    for i, (a, b) in enumerate(zip(arc, arc[1:])):      # tampa: cinco tabuas em arco
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        nrm = (f * mid[0] * .14 + Z * mid[1] * .23).normalized()
        size = (lid(a, 0, d / 2, .13) - lid(b, 0, d / 2, .13)).length
        fu.beam([lid(mid, -w / 2 - .02 + .006 * (i % 2), d / 2, .13), lid(mid, w / 2 + .02 - .006 * (i % 2), d / 2, .13)], (size + .014, .03), (1, 4)[i % 2], up=nrm)
    for s in (-1, 1):
        g0 = c + u * s * (w / 2 - .012)
        fu.solid([g0 + f * a[0] * (d / 2 - .012) + Z * (.40 + a[1] * .118) for a in arc], [tuple(range(6))], [[(a[0] * .15, tv(2, .5 + a[1] * .4)) for a in arc]])
        fu.bm.faces.ensure_lookup_table()
        end = fu.bm.faces[-1]
        end.normal_update()
        if end.normal.dot(u * s) < 0: end.normal_flip()
        x = s * w * .3                                  # cinta de ferro
        for q in (-1, 1): mt.beam([c + u * x + f * q * (d / 2 + .004) + Z * .015, c + u * x + f * q * (d / 2 + .004) + Z * .41], (.06, .014), 0, up=f)
        path = [c + u * x + f * a[0] * (d / 2 + .02) + Z * (.41 + a[1] * .152) for a in arc]
        for p, q in zip(path, path[1:]):
            mt.beam([p, q], (.06, .014), 0, up=((p + q) / 2 - c - u * x - Z * .41).normalized())
    mt.beam([c + f * (d / 2 + .008) + Z * .30, c + f * (d / 2 + .008) + Z * .43], (.10, .022), 1, up=f)
    mt.tube([c + f * (d / 2 + .02) + Z * .345, c + f * (d / 2 + .034) + Z * .345], .02, 0, n=6)


def planks(fu, c, u, w, d, z, t=.05, rows=(1, 4, 0, 5)):
    """Tampo: tabuas no comprimento u e uma travessa em cada ponta."""
    v = Z.cross(u)
    k = max(2, round(d / .2))
    for i in range(k):
        y = -d / 2 + d * (i + .5) / k
        fu.beam([c + v * y - u * (w / 2 - .09) + Z * z, c + v * y + u * (w / 2 - .09) + Z * z], (d / k - .006, t - .004 * (i % 2)), rows[i % len(rows)], up=Z)
    for s in (-1, 1): fu.beam([c + u * s * (w / 2 - .045) - v * (d / 2 + .008) + Z * z, c + u * s * (w / 2 - .045) + v * (d / 2 + .008) + Z * z], (.09, t + .008), 3, up=Z)


def table(m, c, u, w=1.04, d=.84, h=.77):
    fu = m["moveis"]
    v = Z.cross(u)
    planks(fu, c, u, w, d, h - .025)
    for a in (-1, 1):
        for b in (-1, 1): fu.beam([c + u * a * (w / 2 - .11) + v * b * (d / 2 - .1), c + u * a * (w / 2 - .11) + v * b * (d / 2 - .1) + Z * (h - .05)], (.085, .085), 3, up=u)
        fu.beam([c + v * a * (d / 2 - .1) - u * (w / 2 - .15) + Z * (h - .11), c + v * a * (d / 2 - .1) + u * (w / 2 - .15) + Z * (h - .11)], (.1, .04), 3, up=v)


def bench(m, c, u, w=.56, d=.3, h=.48):
    fu = m["moveis"]
    v = Z.cross(u)
    planks(fu, c, u, w, d, h - .022, .044)
    for s in (-1, 1): fu.beam([c + u * s * (w / 2 - .13), c + u * s * (w / 2 - .13) + Z * (h - .045)], (d - .07, .05), 3, up=u)
    fu.beam([c - u * (w / 2 - .15) + Z * .17, c + u * (w / 2 - .15) + Z * .17], (.07, .035), 3, up=v)


def stove(m, c, f, side=0, pot=True):
    """Fogareiro de ferro numa laje, com a grade acesa e o cano ate o teto. f: a frente; side: lado do cano."""
    mt, g, st = tex(m, "metais"), tex(m, "objetos"), m.setdefault("pedra", S.Mesh())
    u = f.cross(Z)
    st.beam([c - u * .42 + f * .04 + Z * .02, c + u * .42 + f * .04 + Z * .02], (.74, .04), 2, up=Z)
    for a in (-1, 1):
        for b in (-1, 1): mt.tube([c + u * a * .23 + f * b * .18 + Z * .035, c + u * a * .23 + f * b * .18 + Z * .17], [.026, .04], 0, n=6)
    mt.beam([c + Z * .15, c + Z * .62], (.58, .48), 0, up=f)
    mt.beam([c - u * .335 + Z * .645, c + u * .335 + Z * .645], (.56, .05), 6, up=Z)
    q = c + f * .25
    mt.beam([q + Z * .21, q + Z * .52], (.40, .03), 7, up=f)
    m["pano"].beam([q + f * .017 + Z * .27, q + f * .017 + Z * .46], (.29, .012), 4, up=f)
    for k in range(4): mt.beam([q + f * .027 + u * (-.105 + .07 * k) + Z * .26, q + f * .027 + u * (-.105 + .07 * k) + Z * .47], (.022, .014), 0, up=f)
    p = c + u * side * .1 - f * .1
    mt.tube([p + Z * .66, p + Z * (RH + .2)], .07, 0, n=8)
    for z in (1.15, 1.85): mt.tube([p + Z * z, p + Z * (z + .04)], .084, 6, n=8)
    if pot: kettle(m, c - u * (side or 1) * .15 + f * .08 + Z * .67, ENAMEL, (f - u * (side or 1)).normalized())


def round_table(m, c, r, h=.75):
    """Mesa redonda de tabuas, com um pe so."""
    fu = m["moveis"]
    n, k = 14, max(4, round(2 * r / .2))
    fu.tube([c + Z * (h - .05), c + Z * (h - .004)], r, 3, n=n)
    ring = [(r * math.cos(2 * math.pi * i / 28), r * math.sin(2 * math.pi * i / 28)) for i in range(28)]
    for i in range(k):                                  # tampo: tabuas cortadas no redondo
        y0, y1 = -r + 2 * r * i / k + .003, -r + 2 * r * (i + 1) / k - .003
        x = lambda y: math.sqrt(max(0, r * r - y * y))
        edge = lambda s: [(s * x(y), y) for y in (y0, y0 + (y1 - y0) / 3, y0 + (y1 - y0) * 2 / 3, y1)]
        pts = edge(1) + edge(-1)[::-1]
        row = (1, 4, 0, 5)[i % 4]
        fu.solid([c + P(a, b, h - .003 * (i % 2)) for a, b in pts], [tuple(range(8))], [[(a / B.TILE + i * .3, tv(row, 1 - (b - y0) / (y1 - y0))) for a, b in pts]])
    fu.tube([c + Z * .06, c + Z * .16, c + Z * .5, c + Z * (h - .05)], [.10, .065, .05, .085], 3, n=8)
    for a in (0, math.pi / 2):
        d = P(math.cos(a + .78), math.sin(a + .78), 0)
        fu.beam([c - d * r * .66 + Z * (.045 + .005 * (a > 0)), c + d * r * .66 + Z * (.045 + .005 * (a > 0))], (.09, .085), 3, up=Z)


def chair(fu, c, f):
    """Cadeira de tabuas com encosto de ripas. f: para onde olha quem senta."""
    side = f.cross(Z)
    for a in (-1, 1):
        fu.beam([c + side * a * .175 + f * .17, c + side * a * .175 + f * .17 + Z * .43], (.05, .05), 3, up=X)
        fu.beam([c + side * a * .175 - f * .17, c + side * a * .175 - f * .18 + Z * .45, c + side * a * .175 - f * .235 + Z * .9], (.05, .046), 3, up=f)
        fu.beam([c + side * a * .11 - f * .2 + Z * .447, c + side * a * .11 + f * .215 + Z * .447], (.214, .046), (1, 4)[a > 0], up=Z)
    for k in (-1, 0, 1): fu.beam([c + side * k * .1 - f * .188 + Z * .46, c + side * k * .1 - f * .224 + Z * .80], (.05, .02), 4, up=f)
    fu.beam([c - side * .215 - f * .23 + Z * .83, c + side * .215 - f * .23 + Z * .83], (.12, .036), 1, up=f)


def paint_walls(m, door=True):
    """Malha onde vao as paredes da sala; com FINISH, tabuas pintadas em cima e lambri embaixo."""
    if not FINISH: return m["parede"]
    finish_walls(m, FINISH, door)
    globals().update(INNER_ROWS=FINISHES[FINISH][0])
    return tex(m, "pintadas")
