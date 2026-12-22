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
    """Janela de dentro: nevoa escura atras do vidro (view.gdshader), caixilho em relevo, peitoril fundo.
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
    # costas encostadas na parede: ninguem ve
    g.bm.normal_update()
    back = [f for f in g.bm.faces if f.normal.dot(n) < -.95 and abs((f.calc_center_median() - c).dot(n)) < .006]
    bmesh.ops.delete(g.bm, geom=back, context="FACES_ONLY")


def inner_port(cloth, light, c, along, n, r, zc):
    """Escotilha vista de dentro: chapa escura, a claridade redonda, aro de latao e parafusos (sem furo na parede).
    O aro tem relevo: vai para a malha "vao", que some junto com a parede (window.gdshader)."""
    rim = cloth.__dict__.setdefault("vao", S.Mesh())
    inner_flat(cloth, c, along, n, r + .09, zc - r - .09, zc + r + .09, .006, 2)
    ring = [c + Z * zc + (along * math.cos(k * math.pi / 8) + Z * math.sin(k * math.pi / 8)) * r for k in range(16)]
    light.solid([q + n * .012 for q in ring], [tuple(range(16))], [[(r * math.cos(k * math.pi / 8) / B.TILE, tv(0, .5 + .5 * math.sin(k * math.pi / 8))) for k in range(16)]])
    light.bm.faces.ensure_lookup_table()
    f = light.bm.faces[-1]
    f.normal_update()
    if f.normal.dot(n) < 0:
        f.normal_flip()
    rim.tube([q + n * .03 for q in ring], .03, 3, n=6, closed=True)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        b = c + Z * zc + (along * math.cos(a) + Z * math.sin(a)) * (r + .055)
        rim.tube([b + n * .006, b + n * .026], .016, 3, n=6)


def room(m, rnd, back, left_y, right_y, port=0.0):
    """Paredes, janelas, porta, rodape e piso da sala. back: janelas do fundo (meio, meia largura); left_y, right_y:
    meio da janela de cada lado. port: escotilhas desse raio no lugar das janelas."""
    wl, fl, cl, li = m["parede"], m["piso"], m["pano"], m["janela"]
    keep = INNER_ROWS
    wl = paint_walls(m)      # furniture.py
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
    globals().update(INNER_ROWS=keep)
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
        if not FINISH: inner_flat(wl, mid, (b - a).normalized(), n, half, 0, .1, .012, 2)
    # piso de tabuas, um pouco alem das paredes
    y = -.05
    while y < RD + .04:
        w = min(rnd.uniform(.2, .26), RD + .05 - y)
        fl.beam([P(-RW - .05, y + w / 2, -.035), P(RW + .05, y + w / 2, -.035)], (w - .01, .07), rnd.choice((0, 1, 2, 4)))
        y += w


def finish_room(name, m):
    for mesh in list(m.values()):
        if "vao" in mesh.__dict__: m["vao"] = mesh.vao
    m = {k: mesh for k, mesh in m.items() if len(mesh.bm.verts)}
    every = list(m.values())
    for k, mesh in m.items():
        ob = B.finish(mesh, name + "_int_" + k, [o for o in every if o is not mesh])
        for c in ob.data.color_attributes["Col"].data:  # verde = 1: o shore.gdshader pinta de craca onde ele e baixo
            c.color = (c.color[0], 1.0, c.color[2], 1.0)
        if k == "porta":  # a origem fica na dobradica, como na porta de fora
            hinge = P(-.45, 0, 0)
            ob.data.transform(Matrix.Translation(-hinge))
            ob.location = hinge


def drape(g, x0, x1, y0, y1, z, hang, foot=True, puff=.012, cell=.192, uv=None, wave=.013):
    """Pano grosso por cima do colchao: topo acolchoado (um gomo por quadro de cell), quinas redondas e as abas caindo dos lados e, com
    foot, no pe da cama. O desenho segue por cima da quina. uv: (x, y) em metros -> textura."""
    uv = uv or (lambda x, y: (x / B.TILE, y / B.TILE))
    r = .05
    nx, ny = (max(2, 2 * round((b - a - 2 * r) / cell)) for a, b in ((x0, x1), (y0, y1)))
    ax = [x0 + r + (x1 - x0 - 2 * r) * i / nx for i in range(nx + 1)]
    ya = y0 + r if foot else y0
    ay = [ya + (y1 - ya) * j / ny for j in range(ny + 1)]
    lift = lambda i, j: puff * ((i % 2) + (j % 2)) / 2 + .006 * math.sin(ax[i] * 5.3 + ay[j] * 3.1)
    verts, quads, st = [], [], []

    def add(p, t):
        verts.append(p)
        st.append(uv(*t))
        return len(verts) - 1

    top = [[add(P(x, y, z + lift(i, j)), (x, y)) for i, x in enumerate(ax)] for j, y in enumerate(ay)]
    for j in range(ny):
        for i in range(nx): quads.append((top[j][i], top[j][i + 1], top[j + 1][i + 1], top[j + 1][i]))
    # a volta: da cabeceira para o pe, pelo pe e de volta pelo outro lado; nas quinas a normal abre em leque
    edge = [(top[j][0], -X) for j in range(ny, 0, -1)] + [(top[0][0], -X)]
    if foot:
        edge += [(top[0][0], (-X - Y).normalized())] + [(top[0][i], -Y) for i in range(nx + 1)] + [(top[0][nx], (X - Y).normalized())]
        runs = [edge + [(top[0][nx], X)] + [(top[j][nx], X) for j in range(1, ny + 1)]]
    else:
        runs = [edge, [(top[j][nx], X) for j in range(ny + 1)]]
    for run in runs:
        rings = [[k for k, _ in run]]
        for out, down, w in ((r * .62, r * .22, 0), (r, r * .85, .15), (r + .008, hang * .55, .6), (r + .010, hang, 1)):
            ring = []
            for q, (k, n) in enumerate(run):
                p = verts[k]
                sway = wave * w * math.sin(q * 1.9 + p.x * 4)
                fall = down * (1 + .05 * w * math.sin(q * 1.27))
                ring.append(add(P(p.x, p.y, z) + n * (out + sway) - Z * fall, (p.x + n.x * (out * .5 + down), p.y + n.y * (out * .5 + down))))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            for q in range(len(run) - 1):
                f = (a[q], a[q + 1], b[q + 1], b[q])
                quads.append(f if a[q] != a[q + 1] else (a[q], b[q + 1], b[q]))
        # beirada virada para dentro: da grossura ao pano
        for q0, s in ((0, 1), (len(run) - 1, 0)):
            n = run[q0][1]
            col = [ring[q0] for ring in rings]
            inn = [add(verts[k] - n * .022 - Z * .02, (0, 0)) for k in col]
            for k, e in zip(inn, col): st[k] = st[e]
            for a in range(1, len(col) - 1): quads.append((col[a], col[a + 1], inn[a + 1], inn[a]))
    for row in (top[ny],) if foot else (top[ny], top[0]):
        low = [add(verts[k] - Z * .05, (0, 0)) for k in row]
        for k, e in zip(low, row): st[k] = st[e]
        for i in range(nx): quads.append((row[i], row[i + 1], low[i + 1], low[i]))
    mid = P((x0 + x1) / 2, (y0 + y1) / 2, z - .06)
    vs = [g.bm.verts.new(p) for p in verts]
    for f in quads:
        q = g.bm.faces.new([vs[i] for i in f])
        for l, i in zip(q.loops, f): l[g.uv].uv = st[i]
        q.normal_update()
        if (q.normal.z if abs(q.normal.z) > .6 else q.normal.dot(q.calc_center_median() - mid)) < 0: q.normal_flip()


def pillow(cl, c, w=.5, d=.32, h=.13, tilt=.03):
    """Travesseiro fofo: gordo no meio, cantos finos e puxados."""
    n, m = 8, 6
    vs, fs, us = [], [], []
    for s in (1, -1):
        for j in range(m + 1):
            for i in range(n + 1):
                a, b = 2 * i / n - 1, 2 * j / m - 1
                fat = max(.09, ((1 - abs(a) ** 3.2) * (1 - abs(b) ** 3.2)) ** .55)
                pull = 1 - .10 * (1 - abs(a)) * abs(b) ** 4 - .08 * (1 - abs(b)) * abs(a) ** 4
                vs.append(c + P(a * w / 2 * pull, b * d / 2 * pull, h * (.40 + (.60 if s > 0 else -.40) * fat) + tilt * (b + 1) / 2))
    N = (n + 1) * (m + 1)
    for s in (0, 1):
        for j in range(m):
            for i in range(n):
                f = [s * N + j * (n + 1) + i, s * N + j * (n + 1) + i + 1, s * N + (j + 1) * (n + 1) + i + 1, s * N + (j + 1) * (n + 1) + i]
                fs.append(f)
                us.append([((k % N % (n + 1)) / n * w / B.TILE, tv(0, (k % N // (n + 1)) / m)) for k in f])
    rim = [i for i in range(n)] + [n + j * (n + 1) for j in range(m)] + [N - 1 - i for i in range(n)] + [(m - j) * (n + 1) for j in range(m)]
    for a, b in zip(rim, rim[1:] + rim[:1]):      # costura em volta
        fs.append([a, b, b + N, a + N])
        us.append([(0, tv(0, .4)), (.05, tv(0, .4)), (.05, tv(0, .6)), (0, tv(0, .6))])
    cl.solid(vs, fs, us)


def bedding(cl, co, x0, x1, y0, y1, z, pillows=1, hang=.24):
    """Roupa de cama por cima do colchao (topo em z): colcha com volume, a dobra do lencol por cima dela e os travesseiros.
    x0..y1: por fora da cama, cabeceira em y1. co: a malha da colcha, tex(m, "colcha_<nome>") (COLCHAS, em make_surfaces.py)."""
    ym = y1 - .50
    drape(co, x0 - .015, x1 + .015, y0 - .015, ym, z + .03, hang)
    white = lambda x, y: (x / B.TILE, tv(0, B.clamp(0, 1, (y - ym + .16) / .22)))
    drape(cl, x0 - .027, x1 + .027, ym - .13, ym + .05, z + .046, hang * .8, False, .004, .2, white, .008)
    wide = min(.6, (x1 - x0 - .16) / pillows - .04)
    for i in range(pillows):
        pillow(cl, P(x0 + .08 + (x1 - x0 - .16) * (i + .5) / pillows, y1 - .27, z + .002), wide)


def bed(fu, cl, x0, x1, y0, y1, z, co, pillows=1):
    """Cama com a cabeceira em y1, no piso de altura z. co: a malha da colcha."""
    for x in (x0 + .05, x1 - .05):
        for yy in (y0 + .05, y1 - .05):
            fu.beam([P(x, yy, z), P(x, yy, z + (.42 if yy < y1 - .1 else .95))], (.09, .09), 3, up=X)
        fu.beam([P(x, y0, z + .3), P(x, y1, z + .3)], (.16, .06), 3, up=X)
    fu.beam([P(x0, y0 + .05, z + .3), P(x1, y0 + .05, z + .3)], (.14, .06), 3, up=Y)
    fu.beam([P(x0 + .02, y1 - .05, z + .68), P(x1 - .02, y1 - .05, z + .68)], (.46, .05), 1, up=Y)
    cl.beam([P(x0 + .1, (y0 + y1) / 2, z + .44), P(x1 - .1, (y0 + y1) / 2, z + .44)], (y1 - y0 - .12, .16), 0, up=Z)
    bedding(cl, co, x0, x1, y0, y1, z + .52, pillows)
