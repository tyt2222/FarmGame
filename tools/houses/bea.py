"""Bea Salter, das salinas: casa baixa e comprida de pedra caiada, telhado de palha de quatro aguas, e do lado os tanques e os montes de sal.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def thatch(m, rnd, over=.5):
    """Telhado de palha de quatro aguas: feixes grossos em voltas, a de cima cobrindo a de baixo, e rolos nos espigoes."""
    rf = m["telhado"]
    yc, hx, hy = (Y0 + Y1) / 2, W + over, (Y1 - Y0) / 2 + over
    ez, rz = EAVE, RIDGE
    slope = (rz - ez) / hy
    # miolo: fecha por baixo (o forro do beiral) e atras dos feixes
    rect = lambda a, b, z: [P(-a, yc - b, z), P(a, yc - b, z), P(a, yc + b, z), P(-a, yc + b, z)]
    rf.loft([rect(hx - .06, hy - .06, ez - .02), rect(hx - hy + .02, .02, rz - .05)], 3)
    rows, run = 6, hy / 6
    c = math.cos(math.atan(slope))
    for out, along_, far, side in ((-Y, X, hy, hx), (Y, -X, hy, hx), (X, Y, hx, hy), (-X, -Y, hx, hy)):
        nrm = (Z * c + out * math.sin(math.atan(slope))).normalized()
        at_ = lambda u, t, d: P(0, yc, 0) + out * (far - t) + along_ * u + Z * (ez + slope * t) + nrm * d
        for k in range(rows):
            t0, t1 = k * run - .03, min((k + 1) * run + .16, hy - .02)
            l0, l1 = side - t0, max(.02, side - t1)
            u = -l0
            while u < l0 - .02:
                e = u + rnd.uniform(.2, .32)
                if l0 - e < .14: e = l0
                a, b = u + .006, e - .006
                a1, b1 = max(-l1, min(l1 - .012, a)), min(l1, max(-l1 + .012, b))
                drop = rnd.uniform(-.035, .02)      # ponta desigual, como palha aparada a mao
                th = .13 + rnd.uniform(-.012, .012)
                rf.loft([[at_(a, t0 + drop, .0), at_(b, t0 + drop, .0), at_(b, t0 + drop, th), at_(a, t0 + drop, th)],
                         [at_(a1, t1, .0), at_(b1, t1, .0), at_(b1, t1, .05), at_(a1, t1, .05)]], ROOF[1] if rnd.random() < ROOF[2] else ROOF[0])
                u = e
    for sx in (-1, 1):
        top = P(sx * (hx - hy), yc, rz + .1)
        for sy in (-1, 1):
            foot = P(sx * (hx + .0), yc + sy * (hy + .0), ez + .1)
            rf.tube([foot, foot.lerp(top, .5) + Z * .02, top], [.1, .115, .12], ROOF[1], n=8)
    a, b = P(-(hx - hy) - .16, yc, rz + .1), P(hx - hy + .16, yc, rz + .1)
    rf.tube([a, b], .15, ROOF[1], n=10)
    for k in range(7):       # amarras de corda na cumeeira
        q = a.lerp(b, (k + .5) / 7)
        rf.tube([q - X * .025, q + X * .025], .165, 2, n=10)


def bea_body(m, rnd):
    wl, paint = m["paredes"], m["janela"]
    d0, d1, dz = DOOR
    top = EAVE + .06
    flat = lambda z: -W, lambda z: W
    masonry(wl, rnd, P(0, Y0, 0), X, -Y, *flat, top, [(d0, d1, -1, dz)] + [(x - h, x + h, z0, z1) for x, h, z0, z1 in WIN_FRONT])
    x, h, z0, z1 = WIN_BACK
    masonry(wl, rnd, P(0, Y1, 0), X, Y, *flat, top, [(x - h, x + h, z0, z1)])
    window(paint, P(x, Y1, 0), -X, Y, h, z0, z1)
    y, h, z0, z1 = WIN_SIDE
    for sx in (-1, 1):
        masonry(wl, rnd, P(sx * W, 0, 0), Y, X * sx, lambda z: Y0, lambda z: Y1, top, [(y - h, y + h, z0, z1)])
        window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
        quoins(wl, rnd, sx * W, Y0, sx, -1, top, rows=(0,))
        quoins(wl, rnd, sx * W, Y1, sx, 1, top, rows=(0,))
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, EAVE)
    door(paint)
    # chamine baixa e caiada, com tampa de pedra
    c = P(-W + 1.1, Y1 - .85, 0)
    for k in range(6):
        a, b = (.52, .46) if k % 2 else (.5, .48)
        wl.beam([c + Z * (2.5 + k * .235), c + Z * (2.5 + k * .235 + .228)], (a, b), 0, up=Y)
    m["pedra"].beam([c + Z * 3.905, c + Z * 3.985], (.64, .62), 0, up=Y)
    m["pedra"].tube([c + Z * 3.98, c + Z * 4.16], [.1, .09], 2, n=8)


def salt(o, c, r, h, n=11):
    """Monte de sal: a textura da uma volta so, sem as listras do tube de build_shore."""
    B.Mesh.tube(o, [c, c + Z * h * .12, c + Z * h * .5, c + Z * h * .86, c + Z * h], [r, r * .93, r * .54, r * .17, .02], 0, n=n)


def sack(o, c, d, size=1.0, row=7, full=True):
    """Saco de pano em pe, com a boca aberta mostrando o sal (full) ou amarrada."""
    s = size
    o.tube([c, c + Z * .05 * s, c + Z * .22 * s, c + Z * .38 * s, c + Z * .44 * s], [.13 * s, .175 * s, .185 * s, .15 * s, .16 * s], row, n=10)
    if full:
        o.tube([c + Z * .4 * s, c + Z * .46 * s, c + Z * .52 * s], [.14 * s, .12 * s, .02], 0, n=9)
    else:
        o.tube([c + Z * .4 * s, c + Z * .46 * s, c + Z * .55 * s], [.1 * s, .045 * s, .1 * s], row, n=9)


def mound(g, rnd, c, r, h, side=None):
    """Monte grande de sal solto no chao: um cone gordo com outro menor encostado, beirada irregular e sulcos de escorrer."""
    side = side or P(.55, .25, 0)
    waves = [(rnd.uniform(0, 6.28), k, a) for k, a in ((2, .06), (3, .06), (5, .035), (9, .02))]
    edge = lambda a: 1 + sum(w * math.sin(k * a + p) for p, k, w in waves)
    def high(q, a):
        cone = lambda o, r_, h_: h_ * (1.03 - math.sqrt((q - o).length_squared / (r_ * edge(a)) ** 2 + .012))
        return max(cone(P(0, 0, 0), r, h), cone(side * r, r * .62, h * .56)) + rnd.uniform(-.012, .012)
    n, rows = 26, 10
    top = c + Z * high(P(0, 0, 0), 0)
    rings = []
    for k in range(1, rows + 1):
        line = []
        for i in range(n):
            a = 2 * math.pi * (i + .5 * (k % 2)) / n
            q = P(math.cos(a), math.sin(a), 0) * r * 1.5 * k / rows
            line.append(c + q + Z * (max(high(q, a), -.03) if k < rows else -.04))
        rings.append(line)
    verts = [top] + [p for l in rings for p in l]
    at = lambda k, i: 1 + (k - 1) * n + i % n
    faces = [(0, at(1, i), at(1, i + 1)) for i in range(n)]
    for k in range(1, rows):
        for i in range(n):
            s = (k + 1) % 2     # os aneis impares estao meio passo adiante
            if s: faces += [(at(k, i), at(k + 1, i), at(k + 1, i + 1)), (at(k, i), at(k + 1, i + 1), at(k, i + 1))]
            else: faces += [(at(k, i), at(k + 1, i), at(k, i + 1)), (at(k, i + 1), at(k + 1, i), at(k + 1, i + 1))]
    faces = [f if (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]]).z > 0 else f[::-1] for f in faces]
    faces = [f for f in faces if max(verts[k].z for k in f) > c.z - .02]
    g.solid(verts, faces, [[(verts[k].x / B.TILE, verts[k].y / B.TILE) for k in f] for f in faces])


def salt_pans(m, rnd):
    """Tres tanques em fila do lado do mar, com passagem em volta de cada um: agua, crosta se formando e sal pronto para puxar."""
    g, o = m["estrutura"], S.Mesh()   # o sal e a agua sao pecas a parte: a sujeira de rente ao chao nao pega neles
    m["sal"], m["agua"] = o, S.Mesh()
    globals()["SALT"] = o
    G = -.45
    x0, y_, wx, wy, step = PANS
    x1 = x0 + wx
    for stage in range(3):
        y0 = y_ + stage * step
        y1 = y0 + wy
        for y in (y0, y1):
            g.beam([P(x0 - .05, y, G + .03), P(x1 + .05, y, G + .03)], (.3, .07), rnd.choice((0, 1, 4)), up=Y)
        for x in (x0, x1):
            g.beam([P(x, y0 + .036, G + .026), P(x, y1 - .036, G + .026)], (.3, .07), rnd.choice((0, 1, 4)), up=X)
            for y in (y0, y1):
                g.beam([P(x, y, G - .1), P(x, y, G + (.24 if y == y0 else .245))], (.11, .11), 3, up=X)
        q = [P(x0 + .03, y0 + .03, G + .08), P(x1 - .03, y0 + .03, G + .08), P(x1 - .03, y1 - .03, G + .08), P(x0 + .03, y1 - .03, G + .08)]
        slab(o if stage == 2 else m["agua"], q)
        if stage < 2: slab(o, [p - Z * .045 for p in q])     # o fundo de sal, que se ve pela agua
        if stage == 1:                 # ilhas de sal crescendo a partir do canto
            own = random.Random(7)
            for k, (fx, fy, r) in enumerate(((.24, .26, .4), (.7, .2, .3), (.2, .68, .32), (.62, .56, .24), (.8, .84, .15))):
                mound(o, own, P(x0 + wx * fx, y0 + wy * fy, G + .066), r * .8, .05 + r * .22, P(.4, (-1) ** k * .3, 0))
        if stage == 2:                 # sal ja puxado para o canto
            mound(o, rnd, P(x0 + .72, y1 - .74, G + .1), .42, .36, P(.5, -.35, 0))


def barrow(g, o, c, d):
    """Carrinho de mao de tabuas, cheio de sal: roda de raios na frente, entre os varais. c: no chao; d: para onde anda."""
    u = d.cross(Z)
    at = lambda q, r, z: c + d * q + u * r + Z * z
    for s in (-1, 1):
        g.beam([at(.68, s * .1, .2), at(-.2, s * .23, .345), at(-.88, s * .3, .5)], (.06, .06), 3, up=u)       # varais
        g.beam([at(-.26, s * .27, .38), at(-.34, s * .3, 0)], (.065, .06), 3, up=u)                            # pernas
    g.beam([at(-.3, -.27, .17), at(-.3, .27, .17)], (.05, .04), 3, up=d)
    # roda: aro de madeira com cinta de ferro, cubo e raios
    w = at(.6, 0, .2)
    spin = [w + (d * math.cos(a) + Z * math.sin(a)) * .165 for a in (k * math.pi / 6 for k in range(12))]
    for k in range(12):
        g.beam([spin[k], spin[(k + 1) % 12]], (.07 + .008 * (k % 2), .05), 1, up=(spin[k] + spin[(k + 1) % 12] - w * 2).normalized())
        a, b = ((p - w) * 1.17 + w for p in (spin[k], spin[(k + 1) % 12]))
        o.beam([a, b], (.06 - .008 * (k % 2), .014), 2, up=(a + b - w * 2).normalized())
    for k in range(3):
        a = k * math.pi / 3 + .26
        e = (d * math.cos(a) + Z * math.sin(a)) * .16
        g.beam([w - e, w + e], (.035, .034 - .004 * k), 3, up=u)
    g.tube([w - u * .06, w + u * .06], .045, 1, n=8)
    o.tube([w - u * .125, w + u * .125], .018, 2, n=6)
    # caixa: duas tabuas por lado, abrindo para cima
    lo = [at(q, r, .385) for q, r in ((-.3, -.2), (.24, -.2), (.24, .2), (-.3, .2))]
    hi = [at(q, r, .66) for q, r in ((-.42, -.31), (.4, -.31), (.4, .31), (-.42, .31))]
    g.beam([(lo[0] + lo[3]) / 2, (lo[1] + lo[2]) / 2], (.4, .03), 4, up=Z)
    for i in range(4):
        j = (i + 1) % 4
        along = (lo[j] - lo[i]).normalized()
        n = along.cross(hi[i] - lo[i]).normalized()
        tall = (hi[i] - lo[i] - along * along.dot(hi[i] - lo[i])).length
        for k, t in enumerate((.25, .75)):
            g.beam([lo[i].lerp(hi[i], t), lo[j].lerp(hi[j], t)], (tall / 2 - .006, .03 + .008 * (i % 2) + .004 * k), (1, 4, 0, 1)[(i + 2 * k) % 4], up=n)
        g.beam([lo[i] - Z * .02, hi[i] + (hi[i] - lo[i]) * .06], (.055, .055), 3, up=u)
    # sal ate a borda, amontoado no meio
    N = 7
    own = random.Random(3)
    pts = []
    for i in range(N + 1):
        for j in range(N + 1):
            a, b = i / N * 2 - 1, j / N * 2 - 1
            z = .575 + .235 * (1 - a * a) * (1 - b * b) + (own.uniform(-.014, .014) if max(abs(a), abs(b)) < 1 else 0)
            pts.append(at(-.01 + a * .375, b * .275, z))
    faces = [(i * (N + 1) + j, (i + 1) * (N + 1) + j, (i + 1) * (N + 1) + j + 1, i * (N + 1) + j + 1) for i in range(N) for j in range(N)]
    if (pts[faces[0][1]] - pts[0]).cross(pts[faces[0][3]] - pts[0]).z < 0: faces = [f[::-1] for f in faces]
    SALT.solid(pts, faces, [[(pts[k].x / B.TILE, pts[k].y / B.TILE) for k in f] for f in faces])


def bea_things(g, o, rnd):
    G = -.45
    # os montes grandes, direto no chao, entre a casa e os tanques
    mound(SALT, rnd, P(4.25, -2.4, G), 1.2, 1.3, P(-.35, -.5, 0))
    mound(SALT, rnd, P(3.7, -5.75, G), 1.05, 1.08, P(.5, -.3, 0))
    mound(SALT, rnd, P(4.95, 2.7, G), .9, .92, P(-.2, .55, 0))
    # pa fincada no monte
    a = P(3.65, -2.95, G + .5)
    g.tube([a, a + P(-.34, -.3, 1.0)], .022, 3, n=6)
    barrow(g, o, P(1.75, -4.25, G), P(.25, .97, 0).normalized())     # no patio
    # sacos na varanda e o rodo de puxar sal encostado na parede
    sack(o, P(-1.95, Y0 - .32, 0), X)
    sack(o, P(-2.38, Y0 - .28, 0), X, .9, full=False)
    sack(o, P(-2.2, Y0 - .66, 0), X, .85)
    a = P(2.62, Y0 - .3, 0)
    g.tube([a, a + P(-.02, .2, 1.75)], .022, 3, n=6)
    g.beam([a + P(-.32, .2, 1.76), a + P(.28, .2, 1.76)], (.14, .035), 1, up=Y)
    b = P(1.65, Y0 - .28, 0)     # banco
    for sx in (-1, 1):
        g.beam([b + P(sx * .42, 0, 0), b + P(sx * .42, 0, .4)], (.07, .24), 3, up=Y)
    g.beam([b + P(-.55, 0, .425), b + P(.55, 0, .425)], (.3, .05), 1, up=Z)


def bea_dress(o, rnd):
    x, h, z0, z1 = WIN_FRONT[0]
    flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)
    pot(o, rnd, P(-1.2, .38, 0), plant="folhas")
    pot(o, rnd, P(2.55, .36, 0))


def dried_fish(m, top, s, kind, d):
    """Um peixe do jogo (FISH) pendurado pelo rabo num cordao. d: para onde olha o lado dele."""
    f = fish_model.FISH[kind]
    L, u = f["length"] * s, d.cross(Z)
    fish_model.fish(tex(m, "fish"), list(fish_model.FISH).index(kind), f, lambda p: top + u * p.x * s + d * p.y * s - Z * (L + p.z * s + .05))
    knot = top - Z * (.05 + .19 * L)
    m["objetos" if "objetos" in m else "pano"].tube([top + Z * .02, knot + d * .018, knot - Z * .02], .008, 7, n=4)
    m["objetos" if "objetos" in m else "pano"].tube([knot - Z * .014, knot + Z * .014], .034 * s, 7, n=7)


def oven(m, c):
    """Forno de barro caiado: base de tijolo com laje, cupula lisa, boca em arco e a chamine de tijolo atras. O fogo e do jogo (fire_in)."""
    br, pl, st = tex(m, "tijolo"), tex(m, "reboco"), m["pedra"]
    block(br, c + P(-.7, -.7, 0), c + P(.7, .72, .77), "-z+z")
    st.beam([c + P(-.76, 0, .8), c + P(.76, 0, .8)], (1.5, .09), 0, up=Z)
    block(br, c + P(-.2, .4, .845), c + P(.2, .755, RH + .2), "-z+z")
    # cupula: a textura abre a partir do alto, sem emenda
    top, R, H_, n, rows = c + P(0, .15, .84), .59, .66, 16, 6
    ring = lambda k, i: (math.cos(2 * math.pi * i / n) * math.sin(k / rows * math.pi / 2), math.sin(2 * math.pi * i / n) * math.sin(k / rows * math.pi / 2), math.cos(k / rows * math.pi / 2))
    far = lambda k, i: (math.cos(2 * math.pi * i / n) * k / rows * R * 1.57 / B.TILE, math.sin(2 * math.pi * i / n) * k / rows * R * 1.57 / B.TILE)
    pts, uvs = [top + Z * H_], [(0, 0)]
    for k in range(1, rows + 1):
        for i in range(n):
            x, y, z = ring(k, i)
            pts.append(top + P(x * R, y * R, z * H_))
            uvs.append(far(k, i))
    k_ = lambda k, i: 1 + (k - 1) * n + i % n
    faces = [(0, k_(1, i), k_(1, i + 1)) for i in range(n)] + [(k_(k, i), k_(k + 1, i), k_(k + 1, i + 1), k_(k, i + 1)) for k in range(1, rows) for i in range(n)]
    pl.solid(pts, faces, [[uvs[j] for j in f] for f in faces])
    # boca: arco de tijolo saindo da cupula, escuro por dentro
    y0, y1, foot = -.74, -.3, c + Z * .845
    path = [(1, 0), (1, .14)] + [(math.cos(a), .14 + math.sin(a) * .2) for a in (math.pi * k / 8 for k in range(1, 8))] + [(-1, .14), (-1, 0)]
    edge = lambda r, i, y: foot + P(path[i][0] * r, y, path[i][1] * (1 if r < .3 else 1.0) + (max(0, path[i][1] - .14) / .2) * (r - .22))
    run = 0
    for i in range(len(path) - 1):
        a, b = edge(.34, i, y0), edge(.34, i + 1, y0)
        nxt = run + (b - a).length
        v0, v1, d = run / B.TILE, nxt / B.TILE, .12 / B.TILE
        depth = (y1 - y0) / B.TILE
        for quad, uv in (((edge(.22, i, y0), a, b, edge(.22, i + 1, y0)), ((0, v0), (d, v0), (d, v1), (0, v1))),
                         ((a, edge(.34, i, y1), edge(.34, i + 1, y1), b), ((0, v0), (depth, v0), (depth, v1), (0, v1)))):
            nrm = (quad[1] - quad[0]).cross(quad[2] - quad[0])
            out = -Y if quad[0].y == quad[1].y else (a + b) / 2 - (foot + P(0, y0, .12))
            order = (0, 1, 2, 3) if nrm.dot(out) > 0 else (3, 2, 1, 0)
            vs = [br.bm.verts.new(quad[j]) for j in order]
            face = br.bm.faces.new(vs)
            for l, j in zip(face.loops, order): l[br.uv].uv = uv[j]
        dark = [edge(.22, i, y0), edge(.22, i + 1, y0), edge(.22, i + 1, y1), edge(.22, i, y1)]
        mid = (dark[0] + dark[2]) / 2
        if (dark[1] - dark[0]).cross(dark[2] - dark[0]).dot(foot + P(0, mid.y, .12) - mid) < 0: dark = dark[::-1]
        soot = m["pano"]
        face = soot.bm.faces.new([soot.bm.verts.new(p) for p in dark])
        for l in face.loops: l[soot.uv].uv = (.3, 1 - 2.5 / 8)
        run = nxt
    back = [edge(.22, i, y0 + .28) for i in range(len(path))]
    face = m["pano"].bm.faces.new([m["pano"].bm.verts.new(p) for p in back[::-1]])
    face.normal_update()
    if face.normal.y > 0: face.normal_flip()
    for l in face.loops: l[m["pano"].uv].uv = (.3, 1 - 2.5 / 8)
    for s in (-1, 1):            # lenha em cruz, debaixo do fogo
        m["moveis"].tube([foot + P(-.15, -.56 + s * .05, .03 + .025 * (s > 0)), foot + P(.15, -.56 - s * .05, .03 + .025 * (s > 0))], .032, 3, n=6)


def bea_inside(rnd):
    """Dentro da Bea: forno redondo caiado, mesa comprida de ensacar sal com a balanca, prateleiras de potes, peixe no varal e cama."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela", "pedra")}
    fu, cl, st = m["moveis"], m["pano"], m["pedra"]
    room(m, rnd, [(-.7, .38), (1.0, .38)], 1.0, 1.35)
    # forno no canto do fundo, a esquerda
    c = P(-RW + .78, RD - .78, 0)
    oven(m, c)
    for k in range(5):   # lenha
        fu.tube([P(-RW + 1.72 + .17 * (k % 3) + .085 * (k // 3), RD - .52, .08 + .145 * (k // 3)), P(-RW + 1.72 + .17 * (k % 3) + .085 * (k // 3), RD - .08, .08 + .145 * (k // 3))], .078, (3, 1)[k % 2], n=7)
    # mesa comprida de ensacar no meio
    t = P(-.35, 2.55, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .85, sy * .3, 0), t + P(sx * .85, sy * .3, .74)], (.09, .09), 3, up=X)
        fu.beam([t + P(sx * .85, -.3, .2), t + P(sx * .85, .3, .2)], (.07, .05), 3, up=X)
    for k in range(4):
        fu.beam([t + P(-1.05, -.3 + .2 * k, .765), t + P(1.05, -.3 + .2 * k, .765)], (.192, .055), (1, 4, 0, 5)[k], up=Z)
    top = t + Z * .795
    salt(cl, top + P(-.62, .02, 0), .25, .26, 10)
    b = top + P(.12, .06, 0)         # balanca de dois pratos
    cl.beam([b, b + Z * .035], (.24, .15), 3, up=Y)
    cl.tube([b + Z * .03, b + Z * .4], [.018, .012], 3, n=6)
    cl.beam([b + P(-.24, 0, .4), b + P(.24, 0, .37)], (.022, .022), 3, up=Y)
    for s, z in ((-1, .4), (1, .37)):
        e = b + P(s * .24, 0, z)
        for k in range(3):
            a = k * 2.094
            cl.tube([e, e + P(.085 * math.cos(a), .085 * math.sin(a), -.22)], .004, 2, n=3)
        cl.tube([e - Z * .245, e - Z * .22], [.05, .1], 3, n=10)
    salt(cl, b + P(-.24, 0, .175), .075, .07, 8)
    for k, row in enumerate((4, 6, 3)):
        jar(m, top + P(.52 + .15 * k, -.05 + .1 * (k % 2), 0), row, 1.1)
    stool(fu, P(-.7, 1.88, 0))
    stool(fu, P(.35, 3.2, 0))
    # sacos cheios perto da mesa
    sack(cl, P(-1.95, 2.35, 0), X, 1.05)
    sack(cl, P(-2.0, 2.82, 0), X, 1.0, full=False)
    # prateleiras de potes na parede da esquerda e o varal de peixes embaixo delas
    for i, z in enumerate((1.35, 1.72)):
        fu.beam([P(-RW + .13, 1.75, z), P(-RW + .13, 3.3, z)], (.24, .035), 1, up=Z)
        for y in (1.85, 3.2):
            fu.beam([P(-RW + .03, y, z - .17), P(-RW + .2, y, z - .02)], (.035, .035), 3, up=Y)
        for k in range(8):
            jar(m, P(-RW + .13, 1.88 + k * .185, z + .018), (4, 0, 6, 3, 0, 4, 5, 3)[(k + 3 * i) % 8], 1.25 if (k + i) % 3 else 1.0)
    fu.beam([P(-RW + .09, 1.75, .98), P(-RW + .09, 3.3, .98)], (.04, .04), 3, up=Z)
    for k in range(6):
        dried_fish(m, P(-RW + .1, 1.92 + k * .24, .96), (1.3, 1.25, 1.05)[k % 3], ("pargo", "cavala", "robalo")[k % 3], X)
    # cama e bau no canto do fundo, a direita; tapete trancado
    bed(fu, cl, RW - 1.3, RW - .06, RD - 2.05, RD - .06, 0, tex(m, "colcha_bea"))
    ch = P(RW - .68, RD - 2.38, 0)
    chest(m, ch, X, .84, .42)
    for k, row in enumerate((5, 0, 5, 0, 5, 0)):
        cl.beam([P(1.25 + k * .17, 3.3, .006), P(1.25 + k * .17, 4.6, .006)], (.17, .012), row, up=Z)
    # comoda embaixo da janela da direita, com jarro e bacia
    k_ = P(RW - .3, 1.35, 0)
    fu.beam([k_, k_ + Z * .78], (.95, .5), 3, up=X)
    fu.beam([k_ + Z * .78, k_ + Z * .83], (1.02, .56), 1, up=X)
    for z in (.22, .5):
        fu.beam([k_ + P(-.262, -.4, z), k_ + P(-.262, .4, z)], (.23, .02), 1, up=X)
        for y in (-.2, .2):
            cl.tube([k_ + P(-.27, y, z), k_ + P(-.3, y, z)], .02, 3, n=6)
    basin(m, k_ + P(0, -.14, .83))
    jug(m, k_ + P(.02, .27, .83), FLORAL, Y)
    finish_room("bea", m)
