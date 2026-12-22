"""Rook: casa de uma agua so, com casco de barco virado na varanda.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


# ------------------------------------------------------------------ casa de uma agua (Rook)
def shed_z(x):
    """Face de baixo do telhado de uma agua em x: alto no lado -X, baixo no +X (o da escada)."""
    return RIDGE + .13 - SLOPE2 * (x + W)


def shed_gable(g, rnd, y, n, k0):
    """Parede da frente ou do fundo acima do beiral: fileiras com a ponta cortada na inclinacao do telhado."""
    k = k0
    while True:
        zb, zt = .13 + k * .235 - .125, .13 + k * .235 + .125
        depth = .03 + .004 * (k % 2)
        k += 1
        xb = min(W, -W + (RIDGE + .13 - zb) / SLOPE2)
        xt = max(-W, min(W, -W + (RIDGE + .13 - zt) / SLOPE2))
        if xb < -W + .08: break
        p = lambda x, z: P(x, y, z) + n * depth
        lx = -W + .006 * (k % 2)  # como as pontas das fileiras da parede
        if k % 2:  # o corte e pouco inclinado: recua mais para as pontas vizinhas ficarem a 1 cm uma da outra
            xb, xt = xb - .045, max(lx, xt - .045)
        T.panel(g, (p(lx, zt - .003), p(lx, zb + .003)), (p(xt, zt - .003), p(xb, zb + .003)), n, .05, rnd.choice(ROWS))


def porthole(paint, mid, along, n, r, zc):
    """Escotilha de navio pregada na parede: chapa, vidro escuro, aro de latao e parafusos."""
    c = mid + Z * zc
    paint.beam([c + n * .075 - Z * (r + .08), c + n * .075 + Z * (r + .08)], (2 * r + .16, .02), 1, up=n)
    paint.tube([c + n * .083, c + n * .095], r - .01, 2, n=14)
    ring = [c + n * .1 + (along * math.cos(k * math.pi / 8) + Z * math.sin(k * math.pi / 8)) * r for k in range(16)]
    paint.tube(ring, .035, 3, n=6, closed=True)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        b = c + (along * math.cos(a) + Z * math.sin(a)) * (r + .055)
        paint.tube([b + n * .08, b + n * .1], .016, 3, n=6)


def shed_frame(g):
    """Esteios da varanda, frechais e a linha da frente, acompanhando a inclinacao do telhado."""
    tie = lambda x: shed_z(x) - .21
    for sx in (-1, 1):
        x = sx * (W - .08)
        g.beam([P(x, .12, 0), P(x, .12, tie(x) - .02)], (.14, .14), 3, up=X)
        g.beam([P(x, -.3, tie(x)), P(x, Y1 + .1, tie(x))], (.15, .15), 3, up=X)
        g.beam([P(sx * (W - .1), .12, tie(x) - .54), P(sx * (W - .55), .12, tie(sx * (W - .55)) - .07)], (.09, .09), 1, up=Y)
    g.beam([P(-W - .05, .12, tie(-W - .05)), P(W + .05, .12, tie(W + .05))], (.17, .15), 3, up=Y)


def shed_body(m, rnd):
    wl, gb, paint, g = m['paredes'], m['oitao'], m['janela'], m['estrutura']
    d0, d1, dz = DOOR
    T.wall(wl, rnd, P(-W, Y0, 0), P(W, Y0, 0), -Y, lambda t: EAVE, [((d0 + W) / (2 * W), (d1 + W) / (2 * W), -1, dz)])
    T.wall(wl, rnd, P(W, Y0, 0), P(W, Y1, 0), X, lambda t: EAVE + .13)
    T.wall(wl, rnd, P(-W, Y1, 0), P(-W, Y0, 0), -X, lambda t: RIDGE + .13)
    T.wall(wl, rnd, P(W, Y1, 0), P(-W, Y1, 0), Y, lambda t: EAVE)
    k0 = round((EAVE - .13) / .235)
    shed_gable(gb, rnd, Y0, -Y, k0)
    shed_gable(gb, rnd, Y1, Y, k0)
    for sx in (-1, 1):
        top = shed_z(sx * W) - .03
        corner(g, sx, Y0, -1, top)
        corner(g, sx, Y1, 1, top)
    front, right, left, back = PORTS
    porthole(paint, P(front[0], Y0, 0), X, -Y, front[1], front[2])
    porthole(paint, P(W, right[0], 0), -Y, X, right[1], right[2])
    porthole(paint, P(-W, left[0], 0), Y, -X, left[1], left[2])
    porthole(paint, P(back[0], Y1, 0), -X, Y, back[1], back[2])
    # tabuas pintadas achadas no mar, pregadas por cima das paredes (de barcos diferentes)
    for wall, a, b, z, row in (("f", -1.5, -.75, .55, 5), ("f", .62, 1.45, .45, 4), ("f", -1.45, -.95, 1.75, 6),
                               ("d", 1.6, 2.3, .8, 1), ("d", 3.2, 3.85, 1.95, 5), ("e", 1.7, 2.45, .5, 4),
                               ("e", 3.05, 3.8, 2.25, 6), ("t", -1.4, -.85, .7, 5), ("t", .3, 1.2, 1.1, 4)):
        if wall == "f": p0, p1, n = P(a, Y0, z), P(b, Y0, z), -Y
        elif wall == "t": p0, p1, n = P(a, Y1, z), P(b, Y1, z), Y
        elif wall == "d": p0, p1, n = P(W, a, z), P(W, b, z), X
        else: p0, p1, n = P(-W, a, z), P(-W, b, z), -X
        paint.beam([p0 + n * .08, p1 + n * .08], (.2, .03), row, up=n)
    h = EAVE + .1
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, h)
    door(paint)


HULL = 1.15  # o telhado da varanda e um pedaco de casco de barco virado, ate aqui


def shed_roof(m, rnd):
    rf, trim = m['telhado'], m['beiral']
    over = .4
    eave = P(W + over, 0, EAVE + .14 - over * SLOPE2)
    top = P(-W - over, 0, RIDGE + .14 + over * SLOPE2)
    up_slope = (top - eave).normalized()
    nrm = V((abs(up_slope.z), 0, abs(up_slope.x))).normalized()
    length = (top - eave).length
    mid = eave + up_slope * (length / 2) - nrm * .045  # forro escuro por baixo das tabuas
    rf.beam([mid + Y * ROOF_Y[0], mid + Y * ROOF_Y[1]], (length + .04, .02), 2, up=nrm)
    rows = math.ceil((length - .25) / .26) + 1  # fileiras por igual: a primeira e a ultima entram nos beirais
    for k in range(rows):
        c = .13 + k * (length - .25) / (rows - 1)
        p = eave + up_slope * c + nrm * .025
        for j, (y0, y1) in enumerate([(ROOF_Y[0], HULL)] + T.split(HULL, ROOF_Y[1], rnd, 2.4)):
            if j == 0:
                row = 0 if k % 6 == 1 else 5  # casco azul com uma faixa branca
            else:
                row = ROOF[1] if rnd.random() < ROOF[2] else ROOF[0]  # tabuas cinzentas, remendos enferrujados
            rf.beam([p + Y * (y0 + .006), p + Y * (y1 - .006)], (.30, .045), row, up=(nrm - up_slope * .16).normalized())
    # quilha do casco por cima, de ponta a ponta, e as chapas de ferro velho pregadas no resto
    ky = (ROOF_Y[0] + HULL) / 2
    rf.beam([eave + Y * ky + nrm * .1 - up_slope * .05, top + Y * ky + nrm * .1 + up_slope * .02], (.1, .08), 2, up=nrm)
    for c0, c1, y0, y1, row in ((.9, 1.7, 2.0, 2.8, 3), (2.2, 2.9, 3.3, 4.1, 3), (.4, 1.0, 3.6, 4.3, 3)):  # ferrugem
        mid = eave + up_slope * ((c0 + c1) / 2) + nrm * .088
        rf.beam([mid + Y * y0, mid + Y * y1], (c1 - c0, .012), row, up=nrm)
        for cc in (c0 + .05, c1 - .05):
            for yy in (y0 + .05, y1 - .05):
                q = eave + up_slope * cc + nrm * .088 + Y * yy
                rf.tube([q, q + nrm * .014], .012, 2, n=5)
    for yy in (ROOF_Y[0] - .022, ROOF_Y[1] + .022):
        trim.beam([eave + Y * yy + nrm * .07 - up_slope * .065, top + Y * yy + nrm * .07 + up_slope * .065], (.22, .05), 1, up=Y)
    for e, d in ((eave, -1), (top, 1)):  # beirais na altura das testeiras, com as pontas escondidas dentro delas
        trim.beam([e + up_slope * .03 * d + nrm * .07 + Y * ROOF_Y[0], e + up_slope * .03 * d + nrm * .07 + Y * ROOF_Y[1]], (.05, .22), 1, up=nrm)


def rook_things(g, o, rnd):
    """Tralha do mergulhador: escafandro velho, ancora com corrente, bau do fundo, escada para o mar, roldana com o saco
    de achados e o sino de navio."""
    # escafandro em cima de um caixote, no canto da frente a esquerda, com o visor olhando o mar
    crate(g, P(-1.5, .5, 0))
    h = P(-1.5, .5, .31)
    o.tube([h, h + Z * .05], [.2, .2], 3, n=12)
    o.tube([h + Z * .05, h + Z * .12, h + Z * .25, h + Z * .38, h + Z * .46, h + Z * .5], [.17, .2, .21, .19, .12, .04], 3, n=12)
    for d, r in ((-Y, .085), (X, .055), (-X, .055)):
        f = h + Z * .26 + d * .19
        o.tube([f, f + d * .045], r + .025, 1, n=10)
        o.tube([f + d * .04, f + d * .05], r, 2, n=10)
    # ancora encostada na parede da frente, com a corrente amontoada no chao
    a, top = P(-1.1, Y0 - .17, .02), P(-1.1, Y0 - .09, 1.15)
    d = (top - a).normalized()
    o.tube([a + d * .04, top], .03, 2, n=6)
    o.tube([top + d * .07 + (X * math.cos(k * math.pi / 4) + d * math.sin(k * math.pi / 4)) * .07 for k in range(8)], .016, 2, n=5, closed=True)
    o.tube([top - d * .14 - X * .26, top - d * .14 + X * .26], .028, 2, n=6)
    o.tube([a + d * .22 - X * .3, a + d * .08 - X * .2, a + d * .03, a + d * .08 + X * .2, a + d * .22 + X * .3], .032, 2, n=6)
    for s in (-1, 1):
        tip = a + d * .22 + X * s * .3
        o.beam([tip - d * .03 - X * s * .02, tip + d * .1 + X * s * .03], (.12, .025), 2, up=-Y)
    chain(o, [top + d * .12, top + d * .12 - Z * .3 + X * .1, P(-1.0, Y0 - .2, .03)])
    # escada de corda e ripa pendurada por fora do guarda-corpo da frente, descendo para a agua
    for s in (-1, 1):
        x = .75 + s * .18
        o.tube([P(x, -.13, .88), P(x, -.12, 1.0), P(x, .02, 1.0), P(x, .1, .93)], .018, 2, n=5)
        g.beam([P(x, -.13, .9), P(x, -.2, -1.7)], (.05, .04), 3, up=Y)
    z = .62
    while z > -1.6:
        y = -.13 - .07 * (.9 - z) / 2.6 - .03
        g.tube([P(.55, y, z), P(.95, y, z)], .02, 3, n=6)
        z -= .3
    # roldana na quina da frente, a esquerda: mastro, braco sobre a agua e o saco de achados pendurado
    m = P(-FW - .12, .3, 0)
    g.tube([m - Z * .9, m + Z * 2.02], .06, 3, n=7)
    for zz in (-.2, .45):
        o.tube([m + Z * zz + X * .07, m + Z * zz + X * .07 + Y * .001], .075, 7, n=8)  # amarras no piso
    g.beam([m + Z * 2.0 + Y * .05, m + Z * 2.0 - Y * 1.25], (.1, .1), 3, up=Z)
    g.beam([m + Z * 1.4, m + Z * 1.96 - Y * .65], (.07, .07), 3, up=X)
    w = m + Z * 1.86 - Y * 1.15
    o.tube([w + (Y * math.cos(k * math.pi / 6) + Z * math.sin(k * math.pi / 6)) * .07 for k in range(12)], .02, 2, n=5, closed=True)
    o.tube([w - X * .03, w + X * .03], .025, 1, n=6)
    o.tube([w - Y * .07, w - Y * .07 - Z * 1.4], .009, 7, n=4)
    o.tube([w + Z * .07, m + Z * 1.93 - Y * .1, m + Z * 1.0 - Y * .07], .009, 7, n=4)
    bag = w - Y * .07 - Z * 1.6
    o.tube([bag + Z * .25, bag + Z * .17, bag + Z * .05, bag - Z * .1, bag - Z * .2], [.02, .1, .17, .15, .06], 7, n=9)
    o.tube([bag + Z * .1 + X * .05, bag + Z * .3 + X * .09], [.04, .02], 6, n=6)  # gargalo de garrafa saindo do saco
    # sino de navio pendurado na linha da frente
    tz = shed_z(-.9) - .21 - .075
    b = P(-.9, .12, tz)
    o.tube([b, b - Z * .1], .01, 2, n=4)
    o.tube([b - Z * .1, b - Z * .13, b - Z * .2, b - Z * .3, b - Z * .33], [.03, .07, .09, .12, .125], 3, n=10)
    o.tube([b - Z * .3, b - Z * .42], .008, 7, n=4)


def rook_inside(rnd):
    """Sala do Rook: rede de dormir, mapa dos naufragios, prateleiras de achados, bau aberto com moedas, bancada com
    lampiao e bussola e um tapete de corda."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(-1.4, .3)], 2.0, 3.3, port=.26)
    # rede de dormir na esquerda, entre um esteio e a parede do fundo
    px = -RW + .65
    fu.beam([P(px, 1.5, 0), P(px, 1.5, 2.0)], (.12, .12), 3, up=X)
    fu.tube([P(px, RD - .02, 1.62), P(px, RD - .12, 1.62)], .025, 2, n=6)
    n = 9
    y0, y1 = 1.95, RD - .45
    for j, (dx, row) in enumerate(zip((-.3, -.15, 0, .15, .3), (5, 0, 5, 0, 5))):
        path = []
        for i in range(n):
            t = i / (n - 1)
            path.append(P(px + dx * (.3 + .7 * math.sin(math.pi * t)), y0 + (y1 - y0) * t, 1.0 - .38 * math.sin(math.pi * t) + .1 * (dx / .3) ** 2))
        cl.beam(path, (.16, .02), row, up=Z)
    for (yh, zh), ye in (((1.5 + .07, 1.6), y0), ((RD - .1, 1.62), y1)):
        for dx in (-.09, .09):
            cl.tube([P(px, yh, zh), P(px + dx, ye, 1.03)], .008, 7, n=4)
    cl.beam([P(px - .2, y1 - .35, .74), P(px + .2, y1 - .35, .74)], (.3, .08), 0, up=Z)  # travesseiro
    # mapa dos naufragios na parede do fundo: costa, rota pontilhada e cruzes vermelhas
    mx, mz = .7, 1.5
    cl.beam([P(mx, RD - .02, mz - .36), P(mx, RD - .02, mz + .36)], (1.15, .01), 3, up=-Y)
    yy = RD - .034
    coast = [P(mx - .45 + .3 * k / 6, yy, mz + .25 - .45 * k / 6 + .05 * math.sin(k * 2.1)) for k in range(7)]
    cl.tube(coast, .007, 2, n=4)
    for k in range(6):
        x = mx - .1 + k * .08
        cl.beam([P(x, yy, mz - .05 + .03 * k), P(x + .04, yy, mz - .05 + .03 * k + .015)], (.012, .008), 2, up=-Y)
    for x, z in ((mx + .38, mz + .14), (mx + .12, mz - .2), (mx - .2, mz + .22)):
        for s in (-1, 1):
            cl.beam([P(x - .04, yy, z - .04 * s), P(x + .04, yy, z + .04 * s)], (.016, .008), 4, up=-Y)
    for x, z in ((mx - .53, mz + .31), (mx + .53, mz + .31), (mx - .53, mz - .31), (mx + .53, mz - .31)):
        cl.tube([P(x, RD - .02, z), P(x, RD - .045, z)], .015, 4, n=5)
    # prateleiras de achados na parede da direita: conchas, garrafas, estrela-do-mar, bussola e um lampiao velho
    sy0, sy1 = 1.0, 2.6
    for z in (.5, 1.0, 1.5):
        fu.beam([P(RW - .17, sy0, z), P(RW - .17, sy1, z)], (.3, .035), 1, up=Z)
    for y in (sy0 + .03, sy1 - .03):
        fu.beam([P(RW - .17, y, 0), P(RW - .17, y, 1.7)], (.32, .04), 3, up=Y)
    for k in range(5):  # conchas
        p = P(RW - .17 + .05 * (k % 2), sy0 + .2 + k * .27, .52)
        cl.tube([p, p + Z * .05, p + Z * .08], [.07, .05, .01], (0, 3, 0, 4, 3)[k], n=7)
    for k in range(5):  # garrafas
        p = P(RW - .17, sy0 + .15 + k * .3, 1.018)
        cl.tube([p, p + Z * .17, p + Z * .24, p + Z * .3], [.055, .055, .02, .018], (6, 5, 6, 0, 5)[k], n=8)
    st = P(RW - .17, sy0 + .4, 1.53)
    for k in range(5):
        a = k * 2 * math.pi / 5
        cl.beam([st + Z * .004 * k, st + Z * .004 * k + P(.0, math.cos(a) * .12, 0) + X * math.sin(a) * .1], (.04, .02), 4, up=Z)
    cp = P(RW - .17, sy0 + .9, 1.518)
    cl.tube([cp, cp + Z * .03], .07, 3, n=12)
    cl.beam([cp + Z * .035 - Y * .05, cp + Z * .035 + Y * .05], (.015, .006), 4, up=Z)
    lp = P(RW - .17, sy0 + 1.3, 1.518)
    cl.tube([lp, lp + Z * .03, lp + Z * .2, lp + Z * .24, lp + Z * .28], [.07, .06, .06, .04, .015], 2, n=8)
    # bau aberto com moedas no canto do fundo, a direita
    ch = P(RW - .55, RD - .45, 0)
    fu.beam([ch, ch + Z * .42], (.8, .5), 3, up=Y)
    for s in (-1, 1):
        fu.beam([ch + X * s * .3 + Z * .004, ch + X * s * .3 + Z * .414], (.05, .52), 2, up=Y)
    fu.beam([ch + Y * .3 + Z * .42, ch + Y * .38 + Z * .9], (.8, .05), 3, up=-Y)  # tampa aberta encostada na parede
    cl.tube([ch + Z * .38, ch + Z * .44, ch + Z * .47], [.36, .26, .05], 3, n=12)
    for k, (x, y) in enumerate(((-.5, -.4), (-.35, -.55), (-.7, -.3), (-.2, -.45))):
        q = ch + P(x, y, .002)
        cl.tube([q, q + Z * .008], .035, 3, n=8)
    # bancada com lampiao, bussola grande e um banquinho
    t = P(.7, 2.3, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .48, sy * .28, 0), t + P(sx * .48, sy * .28, .76)], (.07, .07), 3, up=X)
    fu.beam([t + P(-.6, 0, .785), t + P(.6, 0, .785)], (.7, .05), 1, up=Z)
    lt = t + P(-.3, .1, .81)
    cl.tube([lt, lt + Z * .03, lt + Z * .2, lt + Z * .24, lt + Z * .3], [.08, .07, .07, .05, .02], 2, n=8)
    cl.tube([lt + Z * .05, lt + Z * .18], .06, 0, n=8)
    cl.tube([t + P(.25, -.05, .81), t + P(.25, -.05, .86)], .12, 3, n=14)
    cl.beam([t + P(.25, -.13, .865), t + P(.25, .03, .865)], (.02, .006), 4, up=Z)
    s = t + P(0, -.7, 0)
    fu.tube([s, s + Z * .42], [.05, .04], 3, n=6)
    fu.tube([s + Z * .42, s + Z * .46], [.2, .2], 1, n=12)
    # tapete de corda enrolada no meio
    rc = P(-.5, 1.5, .02)
    cl.tube([rc + P(r * math.cos(a), r * math.sin(a), 0) for a, r in ((i * .35, .05 + .0058 * i) for i in range(160))], .02, 7, n=4)
    finish_room("rook", m)
