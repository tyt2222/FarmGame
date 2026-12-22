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
        if stage == 1:                 # crosta de sal crescendo a partir do canto
            for k, (fx, fy, r) in enumerate(((.24, .26, .4), (.7, .2, .3), (.2, .68, .32), (.62, .56, .24), (.8, .84, .15))):
                e = P(x0 + wx * fx, y0 + wy * fy, G + .094 + .003 * k)
                pts = [e + P(math.cos(a), math.sin(a), 0) * r * rnd.uniform(.78, 1.08) for a in (j * 2 * math.pi / 11 for j in range(11))]
                slab(o, pts, .012)
        if stage == 2:                 # sal ja puxado para o canto
            mound(o, rnd, P(x0 + .72, y1 - .74, G + .1), .42, .36, P(.5, -.35, 0))


def bea_things(g, o, rnd):
    G = -.45
    # os montes grandes, direto no chao, entre a casa e os tanques
    mound(SALT, rnd, P(4.25, -2.4, G), 1.2, 1.3, P(-.35, -.5, 0))
    mound(SALT, rnd, P(3.7, -5.75, G), 1.05, 1.08, P(.5, -.3, 0))
    mound(SALT, rnd, P(4.95, 2.7, G), .9, .92, P(-.2, .55, 0))
    # pa fincada no monte
    a = P(3.65, -2.95, G + .5)
    g.tube([a, a + P(-.34, -.3, 1.0)], .022, 3, n=6)
    # carrinho de mao com sal, no patio
    c = P(1.75, -4.3, G)
    d = P(.25, .97, 0).normalized()
    u = d.cross(Z)
    for s in (-1, 1):
        g.beam([c + u * s * .2 + d * .48 + Z * .2, c + u * s * .25 - d * .2 + Z * .34, c + u * s * .3 - d * .85 + Z * .5], (.05, .05), 3, up=u)
        g.beam([c + u * s * .24 - d * .3 + Z * .34, c + u * s * .27 - d * .34], (.05, .05), 3, up=u)
        o.tube([c + d * .52 + u * s * .035 + Z * .17, c + d * .52 + u * s * .001 + Z * .17], .17, 2, n=12)
    lo = [c + d * q + u * r + Z * .33 for q, r in ((-.32, -.2), (.3, -.2), (.3, .2), (-.32, .2))]
    hi = [c + d * q + u * r + Z * .6 for q, r in ((-.42, -.31), (.42, -.31), (.42, .31), (-.42, .31))]
    g.loft([lo, hi], 1)
    salt(SALT, c + Z * .57, .3, .24, 9)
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


def jar(cl, q, row, s=1.0):
    """Pote de vidro com sal temperado e tampa de rolha."""
    cl.tube([q, q + Z * .1 * s], .05 * s, 0, n=8)
    cl.tube([q + Z * .02 * s, q + Z * .075 * s], .053 * s, row, n=8)
    cl.tube([q + Z * .1 * s, q + Z * .13 * s], .036 * s, 3, n=7)


def dried_fish(cl, top, s, row, d):
    """Peixe aberto secando, pendurado pelo rabo. d: para onde a chapa olha."""
    cl.beam([top, top - Z * .07 * s, top - Z * .12 * s, top - Z * .25 * s, top - Z * .4 * s, top - Z * .47 * s],
            [(.13 * s, .015), (.07 * s, .015), (.04 * s, .02), (.16 * s, .03), (.12 * s, .03), (.03, .02)], row, up=d)


def bea_inside(rnd):
    """Dentro da Bea: forno redondo caiado, mesa comprida de ensacar sal com a balanca, prateleiras de potes, peixe no varal e cama."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela", "pedra")}
    fu, cl, st = m["moveis"], m["pano"], m["pedra"]
    room(m, rnd, [(-.7, .38), (1.0, .38)], 1.0, 1.35)
    # forno no canto do fundo, a esquerda
    c = P(-RW + .78, RD - .78, 0)
    for k in range(3):
        for s in (-1, 1):
            e = .02 * (k % 2)
            st.beam([c + P(-.72, s * (.36 + e / 2), .14 + k * .245), c + P(.68 + e, s * (.36 + e / 2), .14 + k * .245)], (.235, .7 + e), (0, 2, 4)[(k + (s > 0)) % 3], up=Y)
    st.beam([c + P(-.76, 0, .8), c + P(.76, 0, .8)], (1.5, .09), 0, up=Z)
    cl.tube([c + Z * h for h in (.84, 1.05, 1.28, 1.46, 1.56)], [.66, .64, .5, .28, .05], 0, n=16)
    cl.tube([c + P(-.2, .2, 1.3), c + P(-.2, .2, RH + .2)], .13, 0, n=10)
    q = c + P(.0, -.6, .86)          # boca, virada para a sala
    cl.beam([q + Z * .0, q + Z * .2, q + Z * .32], [(.42, .16), (.4, .16), (.2, .16)], 2, up=-Y)
    for k in range(7):
        a0, a1 = math.pi * k / 7, math.pi * (k + 1) / 7
        ring = lambda a, r: q + P(math.cos(a) * r, -.09, math.sin(a) * r * 1.15 + .02)
        st.loft([[ring(a, .22), ring(a, .31), ring(a, .31) + Y * .16, ring(a, .22) + Y * .16] for a in (a0 + .03, a1 - .03)], (0, 2, 4)[k % 3])
    for dx, h, row in ((-.08, .16, 4), (.02, .23, 3), (.1, .14, 4)):
        f = q + P(dx, -.085, .01)
        cl.tube([f, f + Z * h * .4, f + Z * h], [.03, .045, .005], row, n=6)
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
        jar(cl, top + P(.52 + .15 * k, -.05 + .1 * (k % 2), 0), row, 1.1)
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
            jar(cl, P(-RW + .13, 1.88 + k * .185, z + .018), (4, 0, 6, 3, 0, 4, 5, 3)[(k + 3 * i) % 8], 1.25 if (k + i) % 3 else 1.0)
    fu.beam([P(-RW + .09, 1.75, .98), P(-RW + .09, 3.3, .98)], (.04, .04), 3, up=Z)
    for k in range(6):
        dried_fish(cl, P(-RW + .1, 1.92 + k * .24, .96), 1.1 + .12 * (k % 2), (1, 3, 1)[k % 3], X)
    # cama e bau no canto do fundo, a direita; tapete trancado
    bed(fu, cl, RW - 1.3, RW - .06, RD - 2.05, RD - .06, 0, tex(m, "colcha_bea"))
    ch = P(RW - .68, RD - 2.38, 0)
    fu.beam([ch, ch + Z * .4], (.84, .42), 3, up=Y)
    fu.beam([ch + Z * .4, ch + Z * .48], (.88, .46), 5, up=Y)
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
    cl.tube([k_ + P(0, -.12, .83), k_ + P(0, -.12, .86), k_ + P(0, -.12, .94)], [.1, .17, .2], 0, n=12)
    cl.tube([k_ + P(.02, .28, .83), k_ + P(.02, .28, .92), k_ + P(.02, .28, 1.04), k_ + P(.02, .28, 1.12)], [.06, .1, .05, .07], 5, n=10)
    finish_room("bea", m)
