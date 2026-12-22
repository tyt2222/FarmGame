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
                row = rnd.choice((2, 4, 5, 4, 2))  # sem a tabua clara: perto das janelas parecia um painel solto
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
    inner_flat(cloth, c, along, n, half + .08, z0 - .08, z1 + .08, .006, 0)          # moldura branca
    inner_flat(light, c, along, n, half, z0, z1, .012, 0)                            # claridade de fora
    inner_flat(cloth, c, along, n, .025, z0, z1, .018, 0)                            # cruz
    inner_flat(cloth, c, along, n, half, (z0 + z1) / 2 - .025, (z0 + z1) / 2 + .025, .022, 0)
    for s in (-1, 1):  # cortinas presas dos lados, na cor da casa
        inner_flat(cloth, c + along * s * (half - .06), along, n, .13, z0 - .02, z1 + .06, .03, CURTAIN)
    inner_flat(cloth, c, along, n, half + .12, z0 - .14, z0 - .07, .04, 0)           # peitoril


def inner_port(cloth, light, c, along, n, r, zc):
    """Escotilha vista de dentro: chapa escura, a claridade redonda, aro de latao e parafusos (sem furo na parede)."""
    inner_flat(cloth, c, along, n, r + .09, zc - r - .09, zc + r + .09, .006, 2)
    ring = [c + Z * zc + (along * math.cos(k * math.pi / 8) + Z * math.sin(k * math.pi / 8)) * r for k in range(16)]
    light.solid([q + n * .012 for q in ring], [tuple(range(16))], [[(0, 0)] * 16])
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
        inner_flat(leaf, P(x, 0, 0), X, Y, .9 / 8 - .003, .0, 1.94, .002 + .003 * (k % 2), PAINT)
    for z in (.3, 1.45):
        inner_flat(leaf, P(0, 0, 0), X, Y, .4, z, z + .11, .011, PAINT)
    leaf.tube([P(.33, .01, .95), P(.33, .06, .95)], .022, 1, n=6)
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
