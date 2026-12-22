"""Interiores: paredes, janelas, piso e moveis usados em mais de uma casa.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


# ------------------------------------------------------------------ interiores
# Outra dimensao, maior que a casa por fora (como em Harvest Moon). Origem na soleira da porta, no piso; a sala fica em +Y.
# Paredes, janelas e porta sao faces de um lado so, viradas para dentro: a parede do lado da camera some sozinha.
# RW, RD, RH (meia largura, fundo e altura da sala) vem de HOMES, por use().


def tv(row, f):
    return 1 - (row + .03 + .94 * f) / 8


def quad(g, pts, uvs, n):
    """Face de um lado so, virada para n."""
    g.solid(pts, [(0, 1, 2, 3)], [uvs])
    g.bm.faces.ensure_lookup_table()
    f = g.bm.faces[-1]
    f.normal_update()
    if f.normal.dot(n) < 0:
        f.normal_flip()


def inner_wall(g, rnd, a, b, n, holes=()):
    """Parede de tabuas deitadas vista de dentro. holes: (t0, t1, z0, z1) ao longo de a->b."""
    size = (b - a).length
    k = 0
    while k * .235 < RH - .01:
        z0, z1 = k * .235, min(RH, (k + 1) * .235)
        k += 1
        cuts = [(0.0, 1.0)]
        for t0, t1, h0, h1 in holes:
            if z1 > h0 + .01 and z0 < h1 - .01:
                cuts = [c for p in cuts for c in ((p[0], min(p[1], t0)), (max(p[0], t1), p[1])) if c[1] - c[0] > .01]
        for c0, c1 in cuts:
            for s0, s1 in T.split(c0 * size, c1 * size, rnd, 1.8):
                row = rnd.choice(INNER_ROWS)  # sem a tabua clara: perto das janelas parecia um painel solto
                p0, p1 = a.lerp(b, s0 / size), a.lerp(b, s1 / size)
                u0, u1 = s0 / B.TILE + k * .37, s1 / B.TILE + k * .37
                quad(g, [p0 + Z * z0, p1 + Z * z0, p1 + Z * z1, p0 + Z * z1],
                     [(u0, tv(row, 1)), (u1, tv(row, 1)), (u1, tv(row, 0)), (u0, tv(row, 0))], n)


def inner_flat(g, c, along, n, half, z0, z1, inset, row, f0=0, f1=1):
    """Quadro chapado na parede (moldura, vidro, porta), um pouco para dentro."""
    p = c + n * inset
    quad(g, [p - along * half + Z * z0, p + along * half + Z * z0, p + along * half + Z * z1, p - along * half + Z * z1],
         [(0, tv(row, f0)), (half * 2 / B.TILE, tv(row, f0)), (half * 2 / B.TILE, tv(row, f1)), (0, tv(row, f1))], n)


def inner_window(cloth, light, c, along, n, half, z0, z1):
    """Janela de dentro: nevoa escura atras do vidro (view.gdshader), caixilho em relevo, peitoril fundo e cortina de pano franzida num varao de latao.
    As pecas em relevo vao para a malha "vao", que some junto com a parede (window.gdshader)."""
    g = cloth.__dict__.setdefault("vao", S.Mesh())
    q = lambda a, o, z: c + along * a + n * o + Z * z
    zc = (z0 + z1) / 2
    inner_flat(light, c, along, n, half + .02, z0 - .02, z1 + .02, .008, 0)
    for s in (-1, 1):                                                                # batentes, travessa de cima e a de baixo
        g.beam([q(s * (half + .035), .022, z0 - .03), q(s * (half + .035), .022, z1 + .03)], (.09, .044), 0, up=n)
        g.beam([q(s * half * .5, .017, zc - .016), q(s * half * .5, .017, zc + .016)], (half - .012, .026), 0, up=n)
        g.beam([q(s * (half - .022), .015, z0 + .002), q(s * (half - .022), .015, z1 - .002)], (.04, .022), 0, up=n)
    g.beam([q(-half - .1, .03, z1 + .05), q(half + .1, .03, z1 + .05)], (.09, .06), 0, up=n)
    g.beam([q(0, .019, z0 + .002), q(0, .019, z1 - .002)], (.034, .03), 0, up=n)
    g.beam([q(-half - .115, .065, z0 - .045), q(half + .115, .065, z0 - .045)], (.13, .04), 0, up=Z)
    g.beam([q(-half - .07, .016, z0 - .105), q(half + .07, .016, z0 - .105)], (.075, .032), 0, up=n)
    # varao e cortinas: pregas de verdade, presas por uma faixa
    zr, end = z1 + .115, half + .09
    g.tube([q(-end, .1, zr), q(end, .1, zr)], .013, 3, n=6)
    for s in (-1, 1):
        g.tube([q(s * end, .1, zr), q(s * (end + .015), .1, zr), q(s * (end + .03), .1, zr)], [.014, .027, .012], 3, n=7)
        g.tube([q(s * (half + .07), .058, zr), q(s * (half + .07), .1, zr)], .009, 3, n=5)
        tie, low = z0 + (z1 - z0) * .36, z0 - .015
        rows = [(zr - .018, .23, 1.0), (zr - .05, .225, 1.0), (zc + .12, .19, 1.0), (tie + .06, .115, .75), (tie, .085, .55), (tie - .07, .115, .75), (low, .15, 1.0)]
        cols = 10
        grid = []
        for z, w, deep in rows:
            grid.append([q(s * (half + .11 - w * k / cols), .1 + .019 * deep * (1 if k % 2 else -1), z) for k in range(cols + 1)])
        for a, b, ra, rb in zip(grid, grid[1:], rows, rows[1:]):
            for k in range(cols):
                v = lambda z: z / B.TILE
                u0, u1 = tv(CURTAIN, .12 + .76 * k / cols), tv(CURTAIN, .12 + .76 * (k + 1) / cols)
                quad(g, [a[k], a[k + 1], b[k + 1], b[k]], [(v(ra[0]), u0), (v(ra[0]), u1), (v(rb[0]), u1), (v(rb[0]), u0)], n)
        g.beam([q(s * (half + .118), .1, tie), q(s * (half + .013), .1, tie)], (.045, .062), 0 if CURTAIN != 0 else 5, up=n)
    # costas encostadas na parede: ninguem ve
    g.bm.normal_update()
    back = [f for f in g.bm.faces if f.normal.dot(n) < -.95 and abs((f.calc_center_median() - c).dot(n)) < .006]
    bmesh.ops.delete(g.bm, geom=back, context="FACES_ONLY")


def inner_port(cloth, light, c, along, n, r, zc):
    """Escotilha vista de dentro: chapa escura, a claridade redonda, aro de latao e parafusos (sem furo na parede)."""
    inner_flat(cloth, c, along, n, r + .09, zc - r - .09, zc + r + .09, .006, 2)
    ring = [c + Z * zc + (along * math.cos(k * math.pi / 8) + Z * math.sin(k * math.pi / 8)) * r for k in range(16)]
    light.solid([q + n * .012 for q in ring], [tuple(range(16))], [[(r * math.cos(k * math.pi / 8) / B.TILE, tv(0, .5 + .5 * math.sin(k * math.pi / 8))) for k in range(16)]])
    light.bm.faces.ensure_lookup_table()
    f = light.bm.faces[-1]
    f.normal_update()
    if f.normal.dot(n) < 0:
        f.normal_flip()
    cloth.tube([q + n * .03 for q in ring], .03, 3, n=6, closed=True)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        b = c + Z * zc + (along * math.cos(a) + Z * math.sin(a)) * (r + .055)
        cloth.tube([b + n * .006, b + n * .026], .016, 3, n=6)


def room(m, rnd, back, left_y, right_y, port=0.0):
    """Paredes, janelas, porta, rodape e piso da sala. back: janelas do fundo (meio, meia largura); left_y, right_y:
    meio da janela de cada lado. port: escotilhas desse raio no lugar das janelas."""
    wl, fl, cl, li = m["parede"], m["piso"], m["pano"], m["janela"]
    door_t = ((RW - .45) / (2 * RW), (RW + .45) / (2 * RW))
    win = (1.02, 1.80)  # janelas: de z a z; com a moldura (8 cm) fecha certinho o vao das fileiras (.94 a 1.88)
    inner_wall(wl, rnd, P(-RW, 0, 0), P(RW, 0, 0), Y, [(door_t[0], door_t[1], 0, 1.86)])  # vao ate 1.88, a moldura cobre ate 2.05
    if port:
        inner_wall(wl, rnd, P(RW, RD, 0), P(-RW, RD, 0), -Y)
        inner_wall(wl, rnd, P(-RW, RD, 0), P(-RW, 0, 0), X)
        inner_wall(wl, rnd, P(RW, 0, 0), P(RW, RD, 0), -X)
        for x, h in back:
            inner_port(cl, li, P(x, RD, 0), X, -Y, port, 1.45)
        inner_port(cl, li, P(-RW, left_y, 0), Y, X, port, 1.45)
        inner_port(cl, li, P(RW, right_y, 0), Y, -X, port, 1.45)
    else:
        room_windows(wl, cl, li, rnd, back, left_y, right_y, win)
    m["porta"] = S.Mesh()
    door_inside(cl, m["porta"])
    floor_inside(m, rnd)


def room_windows(wl, cl, li, rnd, back, left_y, right_y, win):
    inner_wall(wl, rnd, P(RW, RD, 0), P(-RW, RD, 0), -Y, [((RW - x - h) / (2 * RW), (RW - x + h) / (2 * RW), win[0], win[1]) for x, h in back])
    inner_wall(wl, rnd, P(-RW, RD, 0), P(-RW, 0, 0), X, [((RD - left_y - .38) / RD, (RD - left_y + .38) / RD, win[0], win[1])])
    inner_wall(wl, rnd, P(RW, 0, 0), P(RW, RD, 0), -X, [((right_y - .38) / RD, (right_y + .38) / RD, win[0], win[1])])
    for x, h in back:
        inner_window(cl, li, P(x, RD, 0), X, -Y, h, win[0], win[1])
    inner_window(cl, li, P(-RW, left_y, 0), Y, X, .38, win[0], win[1])
    inner_window(cl, li, P(RW, right_y, 0), Y, -X, .38, win[0], win[1])


def door_inside(cl, leaf):
    """Porta por dentro: a folha de tabuas pintadas com travessas e macaneta (peca solta, que abre no jogo) e a moldura branca.
    A folha so tem o lado da sala, para sumir junto com a parede quando a camera olha de fora."""
    for k in range(4):
        x = -.45 + .9 * (k + .5) / 4
        inner_flat(leaf, P(x, 0, 0), X, Y, .9 / 8, .0, 1.94, .002 + .003 * (k % 2), PAINT)
    for z in (.3, 1.45):
        inner_flat(leaf, P(0, 0, 0), X, Y, .4, z, z + .11, .011, PAINT)
    inner_flat(leaf, P(.33, 0, 0), X, Y, .025, .93, .98, .03, 1)
    for s in (-1, 1):
        inner_flat(cl, P(s * .51, 0, 0), X, Y, .06, 0, 2.03, .016, 0)
    inner_flat(cl, P(0, 0, 0), X, Y, .57, 1.95, 2.05, .02, 0)


def floor_inside(m, rnd):
    """Rodape escuro em volta e o piso de tabuas."""
    wl, fl = m["parede"], m["piso"]
    # rodape escuro em volta
    for a, b, n in ((P(-RW, RD, 0), P(RW, RD, 0), -Y), (P(-RW, 0, 0), P(-RW, RD, 0), X), (P(RW, 0, 0), P(RW, RD, 0), -X),
                    (P(-RW, 0, 0), P(-.57, 0, 0), Y), (P(.57, 0, 0), P(RW, 0, 0), Y)):
        mid, half = (a + b) / 2, (b - a).length / 2
        inner_flat(wl, mid, (b - a).normalized(), n, half, 0, .1, .012, 2)
    # piso de tabuas, um pouco alem das paredes
    y = -.05
    while y < RD + .04:
        w = min(rnd.uniform(.2, .26), RD + .05 - y)
        fl.beam([P(-RW - .05, y + w / 2, -.035), P(RW + .05, y + w / 2, -.035)], (w - .01, .07), rnd.choice((0, 1, 2, 4)))
        y += w


def finish_room(name, m):
    for mesh in list(m.values()):
        if "vao" in mesh.__dict__: m["vao"] = mesh.vao
    every = list(m.values())
    for k, mesh in m.items():
        ob = B.finish(mesh, name + "_int_" + k, [o for o in every if o is not mesh])
        for c in ob.data.color_attributes["Col"].data:  # verde = 1: o shore.gdshader pinta de craca onde ele e baixo
            c.color = (c.color[0], 1.0, c.color[2], 1.0)
        if k == "porta":  # a origem fica na dobradica, como na porta de fora
            hinge = P(-.45, 0, 0)
            ob.data.transform(Matrix.Translation(-hinge))
            ob.location = hinge


def bed(fu, cl, x0, x1, y0, y1, z, rows, pillows=1):
    """Cama com a cabeceira em y1, no piso de altura z. rows: listras da colcha."""
    for x in (x0 + .05, x1 - .05):
        for yy in (y0 + .05, y1 - .05):
            fu.beam([P(x, yy, z), P(x, yy, z + (.42 if yy < y1 - .1 else .95))], (.09, .09), 3, up=X)
        fu.beam([P(x, y0, z + .3), P(x, y1, z + .3)], (.16, .06), 3, up=X)
    fu.beam([P(x0, y0 + .05, z + .3), P(x1, y0 + .05, z + .3)], (.14, .06), 3, up=Y)
    fu.beam([P(x0 + .02, y1 - .05, z + .68), P(x1 - .02, y1 - .05, z + .68)], (.46, .05), 1, up=Y)
    cl.beam([P(x0 + .1, (y0 + y1) / 2, z + .44), P(x1 - .1, (y0 + y1) / 2, z + .44)], (y1 - y0 - .12, .16), 0, up=Z)
    w = (y1 - y0 - .62) / len(rows)
    for k, row in enumerate(rows):
        yy = y0 + .08 + w * (k + .5)
        cl.beam([P(x0 + .07, yy, z + .535 + .004 * (k % 2)), P(x1 - .07, yy, z + .535 + .004 * (k % 2))], (w, .03), row, up=Z)
    for i in range(pillows):
        c = x0 + (x1 - x0) * (i + .5) / pillows
        cl.beam([P(c - .22, y1 - .29, z + .57), P(c + .22, y1 - .29, z + .57)], (.3, .1), 0, up=Z)
