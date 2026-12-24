"""Mayor Abel Thorne: a maior casa da vila. Tijolo com quinas de pedra, portico branco de quatro colunas ate o frontao, uma ala baixa
de cada lado e a bandeira no alto (o pano e do jogo, chave flag). Dentro, o gabinete com a maquete da ilha; em cima, o quarto.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""

WINGS = (5.2, 2.7, 6.4, 2.86)    # ate que x, de y a y, altura da parede
PORTICO = (2.95, .42, .22)       # meia largura, inclinacao do frontao, y das colunas
COLUMNS = (-2.75, -.85, .85, 2.75)


def win_hole(x, h, z0, z1):
    return lambda z: (x - h, x + h) if z0 < z < z1 else None


def brick_wall(m, base, u, n, a, b, top, wins, door_=False):
    """Parede de tijolo com os vaos das janelas (meio, meia largura, de z a z) e as janelas neles."""
    marks = sorted({-.03, top} | {z for w in wins for z in w[2:]} | ({DOOR[2]} if door_ else set()))
    holes = [win_hole(*w) for w in wins] + ([door_hole(*DOOR)] if door_ else [])
    skin(tex(m, "tijolo"), base, u, n, lambda z: a, lambda z: b, heights(*marks), holes)
    for x, h, z0, z1 in wins:
        window(m["janela"], base + u * x, u if u.cross(Z).dot(n) > 0 else -u, n, h, z0, z1)


def abel_body(m, rnd):
    st, paint = m["pedra"], m["janela"]
    keep = PAINT
    globals()["PAINT"] = 6       # venezianas verdes; a porta usa a fileira das madeiras
    top = EAVE - .02
    brick_wall(m, P(0, Y0 - .012, 0), X, -Y, -W, W, top, WIN_FRONT + WIN_UP, True)
    brick_wall(m, P(0, Y1, 0), X, Y, -W, W, top, WIN_BACK)
    for sx in (-1, 1):
        brick_wall(m, P(sx * W, 0, 0), Y, X * sx, Y0 - .012, Y1, top, WIN_SIDE)
        for y, sy in ((Y0, -1), (Y1, 1)):
            quoins(st, rnd, sx * W, y, sx, sy, EAVE - .07, rows=(0, 0, 4))
        paint.beam([P(sx * (W + .067), Y0 + .08, 2.54), P(sx * (W + .067), Y1 - .08, 2.54)], (.16, .06), 0, up=X)
    for y, n in ((Y0 - .012, -1), (Y1, 1)):
        paint.beam([P(-W + .08, y + n * .067, 2.54), P(W - .08, y + n * .067, 2.54)], (.16, .06), 0, up=Y)
    dark_inside(paint, Y0 + .09, Y1 - .09, W - .1, EAVE - .06)
    globals()["PAINT"] = keep
    door(paint)
    # sobreporta em leque de latao
    c = P(0, Y0 - .1, DOOR[2] + .13)
    paint.beam([c - X * .72 + Z * .02, c + X * .72 + Z * .02], (.09, .22), 0, up=Y)


def wings(m, rnd):
    """As duas alas baixas, com o terraco de balaustres em cima."""
    st, paint = m["pedra"], m["janela"]
    lx, ya, yb, h = WINGS
    keep = PAINT
    globals()["PAINT"] = 6
    for sx in (-1, 1):
        a, b = sorted((sx * W, sx * lx))
        near, far = P(sx * (W + .2), 0, 0), P(sx * (lx + .2), 0, 0)
        stones(st, rnd, *sorted((near + Y * (ya - .04), far + Y * (ya - .04)), key=lambda q: q.x), -Y)
        stones(st, rnd, *sorted((near + Y * (yb + .04), far + Y * (yb + .04)), key=lambda q: -q.x), Y)
        stones(st, rnd, P(sx * (lx + .04), ya - .2, 0), P(sx * (lx + .04), yb + .2, 0), X * sx)
        x, y = sx * (W + lx) / 2 + sx * .06, (ya + yb) / 2
        brick_wall(m, P(0, ya, 0), X, -Y, a, b, h, ((x, .4, .85, 1.85),))
        brick_wall(m, P(0, yb, 0), X, Y, a, b, h, ((x, .4, .85, 1.85),))
        brick_wall(m, P(sx * lx, 0, 0), Y, X * sx, ya, yb, h, ((y - .95, .36, .85, 1.85), (y + .95, .36, .85, 1.85)))
        paint.beam([P(x, ya + .09, h / 2), P(x, yb - .09, h / 2)], (lx - W - .18, h - .12), 2, up=Z)      # o escuro de dentro
        for yy, sy in ((ya, -1), (yb, 1)):
            quoins(st, rnd, sx * lx, yy, sx, sy, h - .06, rows=(0, 0, 4))
        # baldrame e cornija
        for j, (p, q, out) in enumerate(((P(sx * W, ya, 0), P(sx * (lx + .1), ya, 0), -Y), (P(sx * W, yb, 0), P(sx * (lx + .1), yb, 0), Y), (P(sx * lx, ya - .1, 0), P(sx * lx, yb + .1, 0), X * sx))):
            e = Z * .005 * (j == 2)
            st.beam([p + out * .035 - Z * .03 - e, q + out * .035 - Z * .03 - e], (.115, .15), 0, up=out)
            paint.beam([p + out * .06 + Z * (h + .02) - e, q + out * .06 + Z * (h + .02) - e], (.18, .2), 0, up=out)
            paint.beam([p + out * .1 + Z * (h + .13) - e, q + out * .1 + Z * (h + .13) - e], (.06, .3), 0, up=out)
        floor(tex(m, "lajota"), a + (.02 if sx > 0 else 0), b, ya, yb, h + .1)
        up = Z * (h + .155)
        e = lx - .02
        balusters(paint, P(sx * (W + .1), ya + .02, 0) + up, P(sx * e, ya + .02, 0) + up, Y)
        balusters(paint, P(sx * (W + .1), yb - .02, 0) + up, P(sx * e, yb - .02, 0) + up, Y)
        balusters(paint, P(sx * e, ya + .02, 0) + up, P(sx * e, yb - .02, 0) + up, X, .006)
        for yy in (ya + .02, yb - .02):
            q = P(sx * e, yy, 0) + up
            paint.beam([q - Z * .02, q + Z * .99], (.15, .15), 0, up=X)
            paint.tube([q + Z * .99, q + Z * 1.03, q + Z * 1.1, q + Z * 1.2, q + Z * 1.26], [.05, .05, .1, .09, .02], 0, n=9)
    globals()["PAINT"] = keep


def column(paint, x, y, z1):
    paint.beam([P(x, y, 0), P(x, y, .12)], (.46, .46), 0, up=X)
    paint.tube([P(x, y, z) for z in (.12, .2, .24, z1 * .4, z1 - .24, z1 - .2, z1 - .1)], [.21, .21, .172, .168, .14, .18, .2], 0, n=12)
    paint.beam([P(x, y, z1 - .1), P(x, y, z1)], (.44, .44), 0, up=X)


def portico(m, rnd):
    """Quatro colunas ate o alto, a sacada em cima da porta e o frontao com o brasao da vila."""
    paint, rf, trim, o, mt = m["janela"], m["telhado"], m["beiral"], m["objetos"], tex(m, "metais")
    hw, sl, yf = PORTICO
    z1 = EAVE - .5
    for x in COLUMNS: column(paint, x, yf, z1)
    paint.beam([P(-hw, yf, z1 + .19), P(hw, yf, z1 + .19)], (.4, .38), 0, up=Z.cross(X))
    for s in (-1, 1):
        paint.beam([P(s * (hw - .2), yf + .1, z1 + .186), P(s * (hw - .2), Y0 - .02, z1 + .186)], (.38, .36), 0, up=X)
    paint.beam([P(0, yf + .1, z1 + .3), P(0, Y0 - .02, z1 + .3)], (2 * hw - .5, .05), 0, up=Z)       # forro
    paint.beam([P(-hw - .14, yf - .06, EAVE - .06), P(hw + .14, yf - .06, EAVE - .06)], (.12, .62), 0, up=Y)
    # frontao
    wall, top = EAVE + hw * sl, EAVE + hw * sl + .12
    ch = lambda z: max(.012, min(hw, (wall + .04 - z) / sl))
    skin(tex(m, "reboco"), P(0, yf - .14, 0), X, -Y, lambda z: -ch(z), ch, heights(EAVE - .03, EAVE + .04, wall + .02))
    y0, y1 = yf - .52, Y0 - .45 + (top - EAVE) * ((Y1 - Y0) / 2 + .45) / (RIDGE - EAVE) + .15
    ends = []
    for s in (-1, 1):
        eave, peak = P(s * (hw + .28), 0, top - sl * (hw + .28)), P(0, 0, top)
        us = (peak - eave).normalized()
        nrm = V((s * abs(us.z), 0, abs(us.x))).normalized()
        ends.append((eave, us, nrm))
        shingles(rf, rnd, eave, us, nrm, (peak - eave).length, span=(y0, y1), cross=s > 0)
        trim.beam([eave - us * .025 + nrm * .064 + Y * y0, eave - us * .025 + nrm * .064 + Y * (Y0 - .1)], (.05, .2), 0, up=nrm)
    (ea, ua, na), (eb, ub, nb) = ends
    cos, yy = abs(na.z), Y * (y0 - .022)
    trim.beam([ea + na * .06 - ua * .058 + yy, P(0, 0, top + .06 / cos) + yy, eb + nb * .06 - ub * .058 + yy], [(.26, .06), (.26 / cos, .06), (.26, .06)], 0, up=Y)
    rf.tube([P(0, y0 - .03, top + .09), P(0, y1 + .1, top + .09)], .09, ROOF[0], n=8)
    # brasao: disco azul com aro dourado, o peixe e as ondas
    c = P(0, yf - .15, EAVE + .47)
    o.tube([c, c - Y * .05], .36, 5, n=20)
    mt.tube([c - Y * .04 + (X * math.cos(k * math.pi / 10) + Z * math.sin(k * math.pi / 10)) * .37 for k in range(20)], .042, 4, n=6, closed=True)
    fish(o, c + P(.02, -.075, .07), X, -Y, .5, 3, 3, .03)
    for k in range(2):
        q = c + P(0, -.062, -.14 - .09 * k)
        w = .27 - .07 * k
        o.tube([q + X * w * t + Z * .018 * (1 if i % 2 else -1) for i, t in enumerate((-1, -.66, -.33, 0, .33, .66, 1))], .015, 0, n=5)
    # sacada
    zb, yb, half = 2.7, 1.02, .82
    paint.beam([P(-half - .06, (yb + Y0) / 2, zb), P(half + .06, (yb + Y0) / 2, zb)], (Y0 - yb + .1, .1), 0, up=Z)
    for s in (-1, 1):
        paint.beam([P(s * .66, Y0 - .06, 2.28), P(s * .66, Y0 - .06, 2.65)], (.1, .1), 0, up=X)
        paint.beam([P(s * .66, Y0 - .08, 2.32), P(s * .66, yb + .14, 2.64)], (.09, .09), 0, up=X)
        balusters(paint, P(s * half, yb, zb + .06), P(s * half, Y0 - .06, zb + .06), X, .006)
        q = P(s * half, yb, zb + .05)
        paint.beam([q, q + Z * 1.0], (.1, .1), 0, up=X)
    balusters(paint, P(-half, yb, zb + .06), P(half, yb, zb + .06), Y)
    # guarda-corpo da varanda
    e = W - .1
    for s in (-1, 1):
        balusters(paint, P(s * .9, yf, 0), P(s * e, yf, 0), Y)
        balusters(paint, P(s * e, yf, 0), P(s * e, Y0 - .1, 0), X, .006)
        q = P(s * e, yf, 0)
        paint.beam([q, q + Z * .98], (.14, .14), 0, up=X)


def abel_stacks(m):
    br, st = tex(m, "tijolo"), m["pedra"]
    for s in (-1, 1):
        c = P(s * 2.15, 5.7, 0)
        block(br, c + P(-.3, -.42, 5.6), c + P(.3, .42, 7.7), "-z")
        st.beam([c + P(0, -.52, 7.32), c + P(0, .52, 7.32)], (.8, .1), 0, up=Z)
        st.beam([c + P(0, -.54, 7.75), c + P(0, .54, 7.75)], (.84, .12), 0, up=Z)
        for t in (-1, 1):
            q = c + P(0, t * .2, 7.81)
            tex(m, "telhas").tube([q, q + Z * .3], [.12, .1], 2, n=9)


def shrub():
    """Arvorezinha dos vasos da entrada: duas copas de folhas largas e pontudas, com brotos saindo de tamanhos diferentes."""
    rnd, g = random.Random(17), S.Mesh()
    wide = [.24, .82, 1.0, .74, 0]

    def rosette(c, n, size, row, petals):
        a0 = n.orthogonal().normalized()
        b0, turn = n.cross(a0), rnd.uniform(0, 6.28)
        for some, rise, scale, r_ in ((petals, .32, 1.0, row), (3, .95, .6, 1)):
            for k in range(some):
                a = turn + rise + 2 * math.pi * k / some + rnd.uniform(-.16, .16)
                d = a0 * math.cos(a) + b0 * math.sin(a)
                side, ll, r = d.cross(n), size * scale * rnd.uniform(.8, 1.15), rise + rnd.uniform(-.14, .14)
                vs, fs, us = [], [], []
                for i, w in enumerate(wide):
                    f = i / 4
                    p = c + (d * math.cos(r) + n * math.sin(r)) * ll * f - n * .4 * ll * f * f
                    w *= ll * .3
                    vs += [p + side * w + n * .24 * w, p, p - side * w + n * .24 * w]
                tv = lambda f: 1 - (r_ + .06 + .88 * f) / 8
                for i in range(4):
                    for q in (0, 1):
                        fs.append((i * 3 + q, i * 3 + 3 + q, i * 3 + 4 + q, i * 3 + 1 + q))
                        us.append(((i / 4, tv(q / 2)), ((i + 1) / 4, tv(q / 2)), ((i + 1) / 4, tv(q / 2 + .5)), (i / 4, tv(q / 2 + .5))))
                g.solid(vs, fs, us)

    for z, rad, high, count, size in ((.40, .22, .20, 19, .20), (.98, .13, .15, 12, .165)):
        mid = P(0, 0, z)
        core = [mid + P(math.cos(6.2832 * s / 8) * math.cos(e) * rad, math.sin(6.2832 * s / 8) * math.cos(e) * rad, math.sin(e) * high) * .8 for e in (-1.2, -.4, .4, 1.2) for s in range(8)]
        fs = [(r * 8 + s, r * 8 + (s + 1) % 8, r * 8 + 8 + (s + 1) % 8, r * 8 + 8 + s) for r in range(3) for s in range(8)] + [tuple(range(8)), tuple(range(24, 32))]
        g.solid(core, fs, [[(.05, 1 - .5 / 8)] * len(f) for f in fs])      # miolo escuro, que tapa os vaos
        for k in range(count):
            h = 1 - 1.85 * (k + .5) / count
            a, w = 2.39996 * k + rnd.uniform(-.3, .3), math.sqrt(1 - h * h)
            n = P(math.cos(a) * w, math.sin(a) * w, h)
            out = rnd.uniform(.85, 1.25)
            rosette(mid + P(n.x * rad, n.y * rad, n.z * high) * out, (n + Z * .35).normalized(), size * rnd.uniform(.85, 1.2), k % 2, 5)
    rosette(P(0, 0, 1.15), Z, .17, 1, 5)
    SPECIES["arvorezinha"] = S.sway(B.finish(g, "arvorezinha"), lambda co: 0).data.copy()
    bpy.data.objects.remove(bpy.data.objects["arvorezinha"])


def topiary(o, wd, c):
    """Arvorezinha de duas copas folhudas, num vaso quadrado branco."""
    wd.beam([c, c + Z * .42], (.46, .46), 4, up=Y)
    for z in (.04, .4): wd.beam([c + Z * (z - .03), c + Z * (z + .03)], (.52, .52), 4, up=Y)
    o.tube([c + Z * .43, c + Z * .436], .2, 2, n=8)
    o.tube([c + Z * .43, c + Z * 1.3], .035, 3, n=6)
    for _ in range(2): random.random()      # o sorteio das texturas do resto da casa continua o mesmo
    if "arvorezinha" not in SPECIES: shrub()
    sprout(c + Z * .44, "arvorezinha", 1.0)


def notice_board(m, c):
    """Quadro de pedidos da vila, com telhadinho. Os papeis sao do jogo (notice_board.gd)."""
    g, wd = m["estrutura"], tex(m, "madeiras")
    for s in (-1, 1): g.beam([c + P(s * .68, 0, -.4), c + P(s * .68, 0, 1.72)], (.1, .1), 3, up=Y)
    for k in range(4): wd.beam([c + P(-.66, 0, .72 + .21 * k), c + P(.66, 0, .72 + .21 * k)], (.204, .05), 1, up=Y)
    for s in (-1, 1): m["telhado"].beam([c + P(-.86, s * .13, 1.735 + .003 * s), c + P(.86, s * .13, 1.735 + .003 * s)], (.32, .05), ROOF[0], up=P(0, s * .5, .86))


def abel_things(g, o, rnd):
    pass


def abel_dress(m, rnd):
    o, mt, wd, st, so, G = m["objetos"], tex(m, "metais"), tex(m, "madeiras"), m["pedra"], tex(m, "terra"), -.45
    # mastro no meio da cumeeira
    q = P(0, (Y0 + Y1) / 2, RIDGE + .1)
    mt.tube([q, q + Z * .16], [.13, .07], 0, n=9)
    o.tube([q + Z * .1, q + Z * 2.7], [.045, .032], 0, n=8)
    mt.tube([q + Z * z for z in (2.68, 2.72, 2.8, 2.86)], [.02, .07, .07, .015], 4, n=9)
    for s in (-1, 1):
        topiary(o, wd, P(s * 1.32, -.42, G))
        # canteiro florido na frente da varanda
        a, b = sorted((s * 1.85, s * 3.5))
        floor(so, a, b, -.95, -.24, G + .09)
        st.beam([P(a - .06, -1.0, G + .03), P(b + .06, -1.0, G + .03)], (.14, .22), 0, up=Z)
        for x in (a, b): st.beam([P(x, -.93, G + .024), P(x, -.2, G + .024)], (.14, .21), 4, up=Z)
        for k in range(4):
            x = a + .24 + (b - a - .48) * k / 3
            sprout(P(x, -.45, G + .09), "folhagem", .42)
            sprout(P(x + .06, -.74, G + .09), "flores_%d" % ((k + (s > 0)) % 5), .7)
        x = s * ((W + WINGS[0]) / 2 + .06)
        flower_box(o, rnd, P(x, WINGS[1], 0), X, -Y, .4, .57)
    notice_board(m, P(3.0, -1.95, G))
    lantern(o, P(0, .75, EAVE - .22), .9)


# ------------------------------------------------------------------ por dentro
def velvet_chair(wd, te, mt, c, f, back=1.25):
    """Poltrona de espaldar alto, de mogno e veludo. f: para onde olha."""
    s = Z.cross(f)
    for a in (-1, 1):
        wd.beam([c + s * a * .27 + f * .25, c + s * a * .27 + f * .25 + Z * .66], (.06, .06), 7, up=f)
        wd.beam([c + s * a * .27 - f * .25, c + s * a * .27 - f * .25 + Z * back], (.065, .065), 7, up=f)
        wd.beam([c + s * a * .27 - f * .25 + Z * .68, c + s * a * .27 + f * .3 + Z * .68], (.08, .05), 7, up=Z)
        mt.tube([c + s * a * .27 - f * .25 + Z * back, c + s * a * .27 - f * .25 + Z * (back + .07)], [.04, .015], 1, n=7)
    wd.beam([c - s * .27 + Z * .38, c + s * .27 + Z * .38], (.52, .06), 7, up=Z)
    te.beam([c - s * .23 + Z * .45, c + s * .23 + Z * .45], (.48, .1), 6, up=Z)
    te.beam([c - f * .245 + Z * .52, c - f * .245 + Z * (back - .06)], (.48, .07), 6, up=f)


def tiny_house(cl, c, a, s, wall, top):
    d, n = P(math.cos(a), math.sin(a), 0), P(-math.sin(a), math.cos(a), 0)
    cl.beam([c, c + Z * .055 * s], (.07 * s, .09 * s), wall, up=d)
    for t in (-1, 1): cl.beam([c - d * .055 * s + n * t * .02 * s + Z * .07 * s, c + d * .055 * s + n * t * .02 * s + Z * .07 * s], (.062 * s, .014 * s), top, up=(Z + n * t).normalized())


def island_model(m, c):
    """A maquete de Saltwick: mar, praia, grama, as casinhas, o farol na ilhota e a ponte."""
    wd, cl, mt = tex(m, "madeiras"), m["pano"], tex(m, "metais")
    w, d, h = .78, .92, .72
    for sx in (-1, 1):
        for sy in (-1, 1): wd.beam([c + P(sx * (w - .08), sy * (d - .08), 0), c + P(sx * (w - .08), sy * (d - .08), h - .05)], (.11, .11), 7, up=X)
    wd.beam([c + P(0, -d, h - .03), c + P(0, d, h - .03)], (2 * w, .07), 1, up=Z)
    cl.beam([c + P(0, -d + .06, h + .023), c + P(0, d - .06, h + .023)], (2 * w - .12, .026), 5, up=Z)
    for s in (-1, 1):
        wd.beam([c + P(s * (w - .03), -d, h + .035), c + P(s * (w - .03), d, h + .035)], (.06, .08), 7, up=X)
        wd.beam([c + P(-w + .061, s * (d - .03), h + .032), c + P(w - .061, s * (d - .03), h + .032)], (.06, .074), 7, up=Y)
    z = h + .036
    def land(x, y, r, wob, top):
        """Praia e grama: contorno irregular."""
        for k, (f, z0, z1, row) in enumerate(((1.0, 0, .025, 3), (.76, .02, .045, 6)) if top else ((1.0, 0, .025, 3),)):
            ring = [c + P(x + r * f * (1 + wob * math.sin(3 * a + 1) + wob * .6 * math.cos(5 * a)) * math.cos(a), y + r * f * (1 + wob * math.sin(3 * a + 1) + wob * .6 * math.cos(5 * a)) * math.sin(a), 0) for a in (2 * math.pi * i / 18 for i in range(18))]
            cl.loft([[q + Z * (z + z0) for q in ring], [q + Z * (z + z1) for q in ring]], row)
    land(-.08, .1, .56, .08, True)
    land(.46, -.6, .17, .06, False)
    g = z + .045
    for x, y, a, wall, top in ((-.28, -.1, 0, 0, 4), (-.27, .12, 0, 1, 1), (-.28, .32, 0, 3, 4), (.1, -.08, 0, 5, 3), (.1, .14, 0, 0, 6), (.1, .36, 1.57, 0, 3),
                              (-.22, .5, 1.57, 0, 5), (.28, .08, 1.57, 4, 5)):
        tiny_house(cl, c + P(x, y, g), a, 1.25, wall, top)
    toy_lighthouse(cl, c + P(.48, -.6, z + .02), .52)
    a, b = c + P(.16, -.32, z + .035), c + P(.4, -.53, z + .03)
    cl.beam([a, a.lerp(b, .5) + Z * .035, b], (.05, .012), 7, up=Z)
    for x, y in ((-.42, -.2), (-.46, .25), (.3, .4), (-.06, .56), (.3, -.18), (-.02, -.28)):
        q = c + P(x, y, g - .015)
        cl.tube([q, q + Z * .07], .009, 7, n=5)
        cl.tube([q + Z * .06, q + Z * .075, q + Z * .1], [.045, .04, .01], 6, n=6)
    q = c + P(-.42, -.62, z)          # um barquinho a vela
    cl.beam([q - X * .06 + Z * .015, q + X * .06 + Z * .015], (.04, .03), 4, up=Z)
    cl.beam([q + Z * .03, q + Z * .14], [(.08, .008), (.01, .008)], 0, up=Y)
    mt.beam([c + P(-.2, -d - .008, h - .03), c + P(.2, -d - .008, h - .03)], (.05, .012), 1, up=Y)


def marble_hearth(m, fy):
    """Lareira de pedra clara com o farol pintado em cima. O fogo e do jogo (fire_in)."""
    st, cl, wd, mt, fu = m["pedra"], m["pano"], tex(m, "madeiras"), tex(m, "metais"), m["moveis"]
    x0, w, d = -RW + .01, .8, .42
    for s in (-1, 1):
        st.beam([P(x0 + d / 2, fy + s * (w - .14), 0), P(x0 + d / 2, fy + s * (w - .14), 1.0)], (d, .28), 0, up=Y)
        st.beam([P(x0 + d / 2 + .025, fy + s * (w - .14), -.01), P(x0 + d / 2 + .025, fy + s * (w - .14), .12)], (d + .06, .34), 0, up=Y)
        mt.tube([P(x0 + d - .02, fy + s * .24, .03), P(x0 + d - .02, fy + s * .24, .3), P(x0 + d - .02, fy + s * .24, .36)], [.025, .025, .045], 1, n=7)
    inner_flat(cl, P(-RW, fy, 0), Y, X, w - .2, 0, 1.0, .02, 2)
    block(tex(m, "tijolo"), P(x0 + .04, fy - w + .28, 0), P(x0 + .1, fy + w - .28, .95), "-z-x-y+y+z")
    st.beam([P(x0 + d / 2 + .01, fy - w, 1.09), P(x0 + d / 2 + .01, fy + w, 1.09)], (d + .03, .19), 0, up=Z)
    st.beam([P(x0 + d / 2 + .04, fy - w - .08, 1.22), P(x0 + d / 2 + .04, fy + w + .08, 1.22)], (d + .1, .08), 0, up=Z)
    st.beam([P(x0 + d / 2 + .14, fy - w - .02, .02), P(x0 + d / 2 + .14, fy + w + .02, .02)], (d + .3, .04), 4, up=Z)
    for s in (-1, 1): fu.tube([P(x0 + .16, fy + s * .24, .1), P(x0 + .32, fy - s * .2, .13 + .04 * s)], .05, 3, n=6)
    mt.beam([P(-RW + .012, fy - .52, 1.86), P(-RW + .012, fy + .52, 1.86)], (.84, .02), 4, up=X)
    framed(fu, cl, P(-RW + .02, fy, 1.86), X, .42, .32, "farol")
    for s in (-1, 1): candle(m, P(x0 + .2, fy + s * .62, 1.26), .16)


def bookcase(m, rnd, a, b, n, d=.32, h=2.2):
    """Estante de mogno cheia de livros. a, b: os pes na parede; n: para a sala."""
    wd = tex(m, "madeiras")
    u = (b - a).normalized()
    for q in (a, b): wd.beam([q + n * d / 2, q + n * d / 2 + Z * h], (d, .06), 7, up=u)
    wd.beam([a + n * .02 + Z * h / 2, b + n * .02 + Z * h / 2], (h - .04, .03), 1, up=n)
    zs = [.12 + (h - .2) * k / 5 for k in range(6)]
    for z in zs: wd.beam([a + n * d / 2 + Z * z, b + n * d / 2 + Z * z], (d - .02, .045), 7, up=Z)
    wd.beam([a + n * (d / 2 + .02) - u * .07 + Z * (h + .03), b + n * (d / 2 + .02) + u * .07 + Z * (h + .03)], (d + .08, .08), 7, up=Z)
    for k, z in enumerate(zs[:-1]):
        gap = (0, .22, 0, .3, .1)[k]
        books(m, rnd, a + u * .05 + n * .17, b - u * (.05 + gap) + n * .17, z + .023, .2, n)


def abel_inside(rnd):
    m = {k: S.Mesh() for k in ("parede", "moveis", "pano", "janela", "pedra")}
    fu, cl, li = m["moveis"], m["pano"], m["janela"]
    pp, wd, te, mt = (tex(m, k) for k in ("papel_listra", "madeiras", "tecidos", "metais"))
    for a, b, n in ((P(-RW, 0, 0), P(-.57, 0, 0), Y), (P(.57, 0, 0), P(RW, 0, 0), Y), (P(-RW, 0, 0), P(-RW, RD, 0), X), (P(RW, 0, 0), P(RW, RD, 0), -X),
                    (P(-RW, RD, 0), P(RW, RD, 0), -Y)):
        wall_face(pp, a, b, n, .8, RH)
        wainscot(wd, a, b, n, (7, 7, 1))
    wall_face(pp, P(-.57, 0, 0), P(.57, 0, 0), Y, 1.96, RH)
    m["porta"] = S.Mesh()
    door_inside(cl, m["porta"])
    for c, u, n in ((P(-2.0, 0, 0), X, Y), (P(2.0, 0, 0), X, Y), (P(-RW, 1.6, 0), Y, X), (P(RW, 2.2, 0), Y, -X), (P(2.75, RD, 0), X, -Y)):
        inner_window(cl, li, c, u, n, .4, 1.1, 1.9)
    floor(tex(m, "taco"), -RW - .05, RW + .05, -.05, RD + .05, 0)
    stair_up(m, rnd)
    # passadeira de veludo com a beirada dourada
    for k in range(4): te.beam([P(-.36 + .24 * k, .3, .008), P(-.36 + .24 * k, 4.7, .008)], (.239, .012), 6, up=Z)
    for s in (-1, 1): mt.beam([P(s * .5, .3, .007), P(s * .5, 4.7, .007)], (.05, .01), 4, up=Z)
    # a mesa dele, de frente para a porta
    t = P(-2.05, 1.62, 0)
    for s in (-1, 1):
        wd.beam([t + P(s * .55, 0, 0), t + P(s * .55, 0, .74)], (.42, .66), 7, up=Y)
        for z in (.2, .55):
            wd.beam([t + P(s * .55 - .17, .335, z), t + P(s * .55 + .17, .335, z)], (.28, .02), 1, up=Y)
            mt.tube([t + P(s * .55, .345, z), t + P(s * .55, .375, z)], [.016, .022], 1, n=6)
    wd.beam([t + P(-.33, -.3, .42), t + P(.33, -.3, .42)], (.6, .03), 1, up=Y)
    wd.beam([t + P(-.85, 0, .78), t + P(.85, 0, .78)], (.8, .07), 7, up=Z)
    cl.beam([t + P(-.45, .02, .822), t + P(.45, .02, .822)], (.52, .012), 6, up=Z)
    for x, y, a, row in ((-.12, .05, .1, 0), (.1, .09, -.15, 0), (.32, -.05, .3, 3)):
        u = P(math.sin(a), math.cos(a), 0)
        q = t + P(x, y, .834 + .005 * (x > 0) + .005 * (row == 3))
        sheet(m, q, -u.cross(Z), -u, .22, .30)
    q = t + P(.66, -.12, .815)                 # luminaria de latao com cupula verde
    mt.tube([q, q + Z * .03, q + Z * .05, q + Z * .34], [.09, .08, .015, .015], 1, n=9)
    cl.tube([q + P(-.03, 0, .3), q + P(-.03, 0, .4)], [.14, .07], 6, n=10)
    q = t + P(-.66, -.1, .815)                 # tinteiro com pena, e a sineta
    lathe(tex(m, "objetos"), q, [(.056, 0), (.056, .045), (.026, .062), (.026, .078)], tira(GLAZE, FLORAL), 8)
    cl.beam([q + Z * .07, q + P(.05, .02, .2), q + P(.12, .04, .32)], [(.01, .008), (.05, .008), (.015, .008)], 0, up=Y)
    q = t + P(-.6, .2, .815)
    mt.tube([q, q + Z * .02, q + Z * .06, q + Z * .08], [.055, .05, .03, .012], 4, n=9)
    velvet_chair(wd, te, mt, P(-2.05, 2.45, 0), -Y)
    for x in (-2.5, -1.6): chair(fu, P(x, .62, 0), Y)
    # bandeira da vila no canto
    c = P(-3.22, .38, 0)
    mt.tube([c, c + Z * .05, c + Z * .1], [.17, .15, .04], 1, n=10)
    wd.tube([c + Z * .08, c + Z * 2.3], .022, 1, n=7)
    mt.tube([c + Z * 2.28, c + Z * 2.34, c + Z * 2.42], [.03, .05, .008], 4, n=8)
    for k in range(4):
        a = -.2 + .5 * k
        d_ = P(math.cos(a), math.sin(a), 0)
        cl.beam([c + d_ * .05 + Z * 2.24, c + d_ * .13 + Z * 1.6, c + d_ * .16 + Z * (.95 + .07 * k)], [(.1, .03), (.15, .03), (.17, .03)], (5, 0, 5, 3)[k], up=d_)
    island_model(m, P(2.35, 2.15, 0))
    marble_hearth(m, 3.95)
    bookcase(m, rnd, P(RW - .01, 3.62, 0), P(RW - .01, 5.0, 0), -X)
    # relogio de pendulo
    c = P(1.06, .24, 0)
    for z0, z1, w, d in ((0, .4, .46, .36), (.4, 1.5, .34, .27), (1.5, 1.98, .46, .36)): wd.beam([c + Z * z0, c + Z * z1], (w, d), 7, up=Y)
    wd.beam([c + P(-.27, 0, 2.02), c + P(.27, 0, 2.02)], (.42, .08), 1, up=Z)
    cl.beam([c + P(0, .14, .52), c + P(0, .14, 1.4)], (.22, .012), 2, up=Y)
    mt.tube([c + P(0, .155, .85), c + P(0, .155, 1.36)], .01, 1, n=5)
    mt.tube([c + P(0, .15, .8), c + P(0, .17, .8)], .075, 4, n=10)
    mt.tube([c + P(0, .178, 1.74), c + P(0, .192, 1.74)], .19, 4, n=14)
    dial(m, c + P(0, .188, 1.74), Y, Z, .18, CLOCK)
    # lustre de latao
    c = P(0, 2.7, 2.2)
    mt.tube([c + Z * z for z in (-.12, -.06, .05, .12)], [.02, .09, .07, .02], 1, n=9)
    mt.tube([c + Z * .1, c + Z * (RH - 2.2)], .014, 1, n=5)
    for i in range(6):
        a = i * math.pi / 3
        d_ = P(math.cos(a), math.sin(a), 0)
        mt.tube([c, c + d_ * .25 - Z * .1, c + d_ * .46 - Z * .02, c + d_ * .48 + Z * .06], .016, 1, n=5)
        q = c + d_ * .48 + Z * .06
        mt.tube([q, q + Z * .02], [.03, .05], 1, n=7)
        cl.tube([q + Z * .02, q + Z * .14], .02, 0, n=6)
        flame(m, q + Z * .14, .1)
    finish_room("abel", m)


def bathtub(m, c):
    """Banheira de cobre com pes, em pe num tapete de azulejo."""
    mt = tex(m, "metais")
    oval = lambda a, b, z: [c + P(a * math.cos(k * math.pi / 8), b * math.sin(k * math.pi / 8), z) for k in range(16)]
    mt.loft([oval(.24, .5, .12), oval(.34, .68, .25), oval(.38, .76, .45), oval(.41, .8, .66), oval(.385, .775, .66), oval(.365, .75, .54)], 2)
    mt.tube([q for q in oval(.41, .8, .66)], .03, 1, n=6, closed=True)
    random.random()
    w = m.setdefault("banho", S.Mesh())      # agua e espuma do jogo (bath.gdshader). UV: x = 1 na espuma
    w.solid(oval(.379, .768, .605), [tuple(range(16))], [[(0, 0)] * 16])
    for x, y, r in ((.08, -.36, .12), (-.09, -.44, .13), (.12, -.54, .09), (-.17, -.29, .09), (-.03, -.25, .08), (.02, -.59, .08), (.2, -.42, .07), (-.2, -.48, .06), (.09, -.2, .05), (.12, .47, .06), (.05, .52, .045)):
        vs = [c + P(x, y, .6) + P(math.cos(s * math.pi / 6) * math.cos(e), math.sin(s * math.pi / 6) * math.cos(e), math.sin(e) * .85) * r for e in (0, .4, .8, 1.2) for s in range(12)]
        fs = [(j * 12 + s, j * 12 + (s + 1) % 12, j * 12 + 12 + (s + 1) % 12, j * 12 + 12 + s) for j in range(3) for s in range(12)] + [tuple(range(36, 48))]
        w.solid(vs, fs, [[(1, 0)] * len(f) for f in fs])
    for sx in (-1, 1):
        for sy in (-1, 1): mt.tube([c + P(sx * .24, sy * .42, .0), c + P(sx * .22, sy * .42, .06), c + P(sx * .2, sy * .4, .18)], [.05, .035, .04], 1, n=7)


def abel_upstairs(rnd):
    """O quarto: cama de dossel de veludo, banheira de cobre, luneta na janela, guarda-roupa e estante."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl, li = m["moveis"], m["pano"], m["janela"]
    keep = RW, RD, RH
    w, dep = 3.0, 5.4
    globals().update(RW=w, RD=dep, RH=2.585)
    pp, wd, te, mt = (tex(m, k) for k in ("papel_flor", "madeiras", "tecidos", "metais"))
    for a, b, n in ((P(-w, 0, 0), P(w, 0, 0), Y), (P(-w, 0, 0), P(-w, dep, 0), X), (P(w, 0, 0), P(w, dep, 0), -X), (P(-w, dep, 0), P(w, dep, 0), -Y)):
        wall_face(pp, a, b, n, .8, RH)
        wainscot(wd, a, b, n, (4,))
    for c, u, n in ((P(-1.35, 0, 0), X, Y), (P(1.35, 0, 0), X, Y), (P(w, 1.35, 0), Y, -X), (P(-.4, dep, 0), X, -Y)):
        inner_window(cl, li, c, u, n, .4, 1.1, 1.85)
    stair_hole(m, rnd, w, dep)
    # cama de dossel
    x0, x1, y0, y1 = w - 1.6, w - .06, 3.0, 5.25
    bed(fu, cl, x0, x1, y0, y1, 0, tex(m, "colcha_abel"), 2)
    for x in (x0 + .05, x1 - .05):
        for yy in (y0 + .05, y1 - .05):
            wd.tube([P(x, yy, .0), P(x, yy, .9), P(x, yy, .96), P(x, yy, 1.02), P(x, yy, 2.12)], [.055, .055, .075, .05, .04], 7, n=8)
    ym = (y0 + y1) / 2
    for k in range(6):
        x = x0 + (x1 - x0) * (k + .5) / 6
        te.beam([P(x, y0 - .02, 2.15), P(x, y1 + .02, 2.15)], ((x1 - x0) / 6 + .0, .05), 6, up=Z, u0=0)
        te.beam([P(x, y0 - .02, 1.93 + .03 * (k % 2)), P(x, y0 - .02, 2.13)], ((x1 - x0) / 6, .025), 6, up=Y, u0=0)     # babado
    mt.beam([P(x0 - .02, y0 - .036, 2.15), P(x1 + .02, y0 - .036, 2.15)], (.07, .02), 4, up=Y)
    for k in range(9):
        yy = y0 + (y1 - y0) * (k + .5) / 9
        te.beam([P(x0 - .01, yy, 1.93 + .03 * (k % 2)), P(x0 - .01, yy, 2.13)], ((y1 - y0) / 9, .025), 6, up=X, u0=0)
    for k in range(3):      # cortina presa junto da cabeceira
        te.beam([P(x0 - .015 - .02 * (k % 2), y1 - .1 - .12 * k, .25), P(x0 - .015 - .02 * (k % 2), y1 - .08 - .07 * k, 1.1), P(x0 - .015 - .02 * (k % 2), y1 - .1 - .14 * k, 1.95)], [(.15, .03), (.09, .03), (.15, .03)], 6, up=X, u0=0)
    # banheira no canto da frente, em cima do azulejo
    floor(tex(m, "xadrez"), 1.25, 2.96, .06, 2.3, .008)
    bathtub(m, P(2.3, 1.2, .008))
    q = P(1.5, 1.95, .008)
    fu.beam([q, q + Z * .02], (.02, .02), 3, up=X)
    stool(fu, q, .45)
    cloths(m, q + Z * .452, X, Y, .30, .24, (0, 2, 1))      # toalhas
    # luneta apontada para o mar, tapete e poltrona
    c = P(-1.0, 1.35, 0)
    for r, row, h in ((.85, 5, .006), (.68, 0, .012), (.48, 3, .018)): cl.tube([c, c + Z * h], r, row, n=20)
    spyglass(fu, cl, P(-1.35, .75, 0), P(0, -1, .16).normalized(), 1.0, .8)
    velvet_chair(wd, te, mt, P(-1.15, 1.75, .018), P(-.15, -1, 0).normalized(), 1.15)
    bookcase(m, rnd, P(-w + .01, .65, 0), P(-w + .01, 1.95, 0), X, .3, 1.9)
    # comoda com o espelho, e o guarda-roupa no fundo
    c = P(-2.76, 2.65, 0)
    wd.beam([c, c + Z * .78], (.44, .95), 7, up=Y)
    wd.beam([c + P(.01, -.52, .81), c + P(.01, .52, .81)], (.5, .06), 1, up=Z)
    for z in (.17, .4, .63):
        wd.beam([c + P(.225, -.42, z), c + P(.225, .42, z)], (.19, .02), 1, up=X)
        for s in (-1, 1): mt.tube([c + P(.235, s * .22, z), c + P(.265, s * .22, z)], [.015, .022], 1, n=6)
    q = c + P(-.2, 0, 1.38)
    mt.tube([q, q + X * .03], .4, 4, n=16)
    mt.tube([q + X * .03, q + X * .04], .34, 6, n=16)
    q = c + P(.02, .3, .84)
    jug(m, q, FLORAL, Y)
    # cartola em cima da comoda
    q = c + P(.03, -.25, .84)
    cl.tube([q, q + Z * .015], .15, 2, n=12)
    cl.tube([q + Z * .015, q + Z * .06], .096, 4, n=12)
    cl.tube([q + Z * .055, q + Z * .22], [.092, .105], 2, n=12)
    c = P(-2.5, 5.12, 0)
    wd.beam([c, c + Z * 1.85], (.9, .48), 7, up=Y)
    for s in (-1, 1):
        wd.beam([c + P(s * .215, -.245, .14), c + P(s * .215, -.245, 1.72)], (.39, .02), 1, up=Y)
        mt.tube([c + P(s * .05, -.255, .95), c + P(s * .05, -.29, .95)], [.014, .022], 4, n=6)
    wd.beam([c + P(-.5, 0, 1.89), c + P(.5, 0, 1.89)], (.58, .08), 7, up=Z)
    finish_room("abel_sotao", m)
    globals().update(RW=keep[0], RD=keep[1], RH=keep[2])
