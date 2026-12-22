"""Palafitas: estacas, corpo, varanda, escada e telhado de duas aguas. Tambem serve de base para portas, janelas e telhas.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def roof_z(x):
    """Altura da face de baixo do telhado em x."""
    return RIDGE + .13 - SLOPE * abs(x)


def gable(g, rnd, y, n, k0, hole=None):
    """Oitao: tabuas deitadas com as pontas no corte do telhado, continuando a alternancia das fileiras da parede.
    hole: (meia largura, z0, z1) de uma janela no meio (o sotao)."""
    k = k0
    while True:
        zb, zt = .13 + k * .235 - .125, .13 + k * .235 + .125
        depth = .03 + .004 * (k % 2)
        k += 1
        xb, xt = min(W, (roof_z(0) - zb) / SLOPE), max(0.0, min(W, (roof_z(0) - zt) / SLOPE))
        if xb < .08: break
        p = lambda x, z: P(x, y, z) + n * depth
        if k % 2:  # recua o corte na fileira impar: as pontas inclinadas de fileiras vizinhas nao ficam no mesmo plano
            xb, xt = xb - .014, max(0.0, xt - .014)
        zc = (zb + zt) / 2
        if hole and hole[1] - .1 < zc < hole[2] + .1:  # abre o vao da janela: um pedaco de cada lado
            hx = hole[0] + .006 * (k % 2)
            for sx in (-1, 1):
                T.panel(g, (p(sx * xt, zt - .003), p(sx * xb, zb + .003)), (p(sx * hx, zt - .003), p(sx * hx, zb + .003)), n, .05, rnd.choice(ROWS))
            continue
        T.panel(g, (p(-xt, zt - .003), p(-xb, zb + .003)), (p(xt, zt - .003), p(xb, zb + .003)), n, .05, rnd.choice(ROWS))


def window(paint, mid, along, n, half, z0, z1):
    """Moldura branca, peitoril e venezianas abertas (na cor da casa). Atras, o escuro de dentro."""
    shutter = PAINT
    out = lambda d: mid + n * d
    for s in (-1, 1):
        paint.beam([out(.085) + along * s * (half + .05) + Z * (z0 - .094), out(.085) + along * s * (half + .05) + Z * (z1 + .094)], (.10, .05), 0, up=n)
    for z in (z0 - .05, z1 + .05):
        paint.beam([out(.095) + along * -(half + .11) + Z * z, out(.095) + along * (half + .11) + Z * z], (.10, .05), 0, up=n)  # passa 1 cm das laterais
    paint.beam([out(.05) - along * half + Z * (z0 - .09), out(.05) + along * half + Z * (z0 - .09)], (.06, .14), 0, up=Z)
    zc = (z0 + z1) / 2
    paint.beam([out(.07) + Z * (z0 + .01), out(.07) + Z * (z1 - .01)], (.035, .03), 0, up=n)          # cruz do vidro
    paint.beam([out(.074) - along * half + Z * zc, out(.074) + along * half + Z * zc], (.035, .03), 0, up=n)
    for s in (-1, 1):
        hinge = out(.10) + along * s * (half + .1)
        swing = (along * s * math.cos(1.1) + n * math.sin(1.1)).normalized()
        side = swing.cross(Z) * s
        for k in range(2):
            a = hinge + swing * (.07 + k * .19)
            paint.beam([a + Z * (z0 - .02), a + Z * (z1 + .02)], (.18, .04), shutter, up=side)
        paint.beam([hinge + swing * .02 + Z * zc + side * .03, hinge + swing * .40 + Z * zc + side * .03], (.07, .04), shutter, up=side)


def corner(g, sx, yc, ny, top=None):
    """Mata-juntas da quina (sx = lado em x, yc = parede da frente ou do fundo, ny = para fora dela)."""
    top = EAVE + .1 if top is None else top
    g.beam([P(sx * (W + .07), yc + ny * .0075, -.02), P(sx * (W + .07), yc + ny * .0075, top)], (.155, .03), 3, up=X)
    g.beam([P(sx * (W - .0075), yc + ny * .07, -.02), P(sx * (W - .0075), yc + ny * .07, top)], (.125, .03), 3, up=Y)


def stilts(g, floor, ramp, rnd):
    xs, ys = (-FW + .12, 0, FW - .12), (.12, FD / 2, FD - .12)
    for x in xs:
        for y in ys:
            ramp.tube([P(x, y, -3.0), P(x, y, -.1)], [.10, .085], (3, 6, 1)[int(abs(x) * 3 + y) % 3], n=7)
        g.beam([P(x, -.05, -.17), P(x, FD + .05, -.17)], (.12, .16), 3)
    for y in ys:
        g.beam([P(-FW - .05, y, -.31), P(FW + .05, y, -.31)], (.14, .12), 3)
    for x in (xs[0], xs[2]):  # maos-francesas nos lados: saem de dentro do esteio e entram na viga
        for y in ys:
            for d in (-1, 1):
                if ys[0] <= y + d * .55 <= ys[2]:
                    ramp.tube([P(x, y, -.75), P(x, y + d * .55, -.19)], .045, 3, n=5)
    y = 0.0
    while y < FD - .01:  # tabuas do piso, de lado a lado, com as frestas do estilo
        w = min(rnd.uniform(.20, .26), FD - y)
        floor.beam([P(-FW - rnd.uniform(0, .04), y + w / 2, -.035), P(FW + rnd.uniform(0, .04), y + w / 2, -.035)], (w - .012, .07), rnd.choice((0, 1, 2, 4)))
        y += w


def frame(g):
    """Esteios da varanda, frechais e linha da frente."""
    for sx in (-1, 1):
        g.beam([P(sx * (W - .08), .12, 0), P(sx * (W - .08), .12, EAVE - .1)], (.14, .14), 3, up=X)  # entra no frechal
        g.beam([P(sx * (W - .08), -.3, EAVE - .08), P(sx * (W - .08), Y1 + .1, EAVE - .08)], (.15, .15), 3, up=X)
        g.beam([P(sx * (W - .1), .12, EAVE - .62), P(sx * (W - .55), .12, EAVE - .15)], (.09, .09), 1, up=Y)  # mao-francesa
    g.beam([P(-W - .05, .12, EAVE - .08), P(W + .05, .12, EAVE - .08)], (.17, .15), 3, up=Y)  # mais alta que o frechal


def railing(g):
    """Guarda-corpo da varanda; aberto onde chega a escada. Nos lados ele volta e acaba na quina da casa (as beiradas
    do piso atras da varanda sao estreitas demais para andar)."""
    back = Y0 - .15  # a volta passa na frente do mata-junta da quina, sem encostar a face nele
    runs = [(P(-FW + .06, .06, 0), P(FW - .06, .06, 0), Y),             # frente
            (P(-FW + .06, .06, 0), P(-FW + .06, back, 0), X),           # esquerda
            (P(FW - .06, STAIR_Y[1] + .1, 0), P(FW - .06, back, 0), X), # direita, depois da escada
            (P(-FW + .06, back, 0), P(-W - .09, back, 0), Y),           # voltas ate as quinas da casa
            (P(FW - .06, back, 0), P(W + .09, back, 0), Y)]
    posts = []
    for j, (a, b, up) in enumerate(runs):
        if (b - a).length < .3: continue  # casa pequena: a escada chega quase na quina, nao sobra lado
        n = max(1, round((b - a).length / .75))
        for i in range(n + 1):
            p = a.lerp(b, i / n)
            if any((p - q).length < .05 for q in posts): continue  # o poste da quina e um so
            posts.append(p)
            g.tube([p, p + Z * .84, p + Z * .95, p + Z * .99], [.048, .048, .04, .012], 3, n=8)  # toras de ponta redonda
        lift = Z * (0, .006, .006, 0, 0)[j]  # nas quinas os corrimaos se cruzam: um fica 6 mm acima do outro
        d = (b - a).normalized()
        g.tube([a + Z * .88 + lift - d * .06, b + Z * .88 + lift + d * .06], .045, 1, n=8)  # corrimao de tora
        g.tube([a + Z * .45 + lift, b + Z * .45 + lift], .028, 3, n=6)  # travessa do meio


def stairs(g):
    """Escada para fora pelo lado +X, das tabuas da varanda ate a areia."""
    y0, y1 = STAIR_Y
    for i in range(STEPS):
        x0 = FW + .02 + i * RUN
        z = -(i + 1) * STEP
        g.beam([P(x0 + RUN / 2, y0 - .01, z - .025), P(x0 + RUN / 2, y1 + .01, z - .025)], (RUN - .01, .05), (0, 2, 4)[i % 3], up=Z)  # pontas entram nos limoes
    # limoes: a linha do meio passa pelo meio dos degraus, um pouco abaixo da pisada (o degrau fica encaixado na metade de cima)
    at = lambda i: P(FW + .02 + RUN / 2 + i * RUN, 0, -(i + 1) * STEP - .045)
    top, bottom = at(-.6), at(STEPS - .25)
    for y in (y0 - .03, y1 + .03):
        g.beam([top + Y * y, bottom + Y * y], (.2, .045), 3, up=Y)


def body(m, rnd):
    wl, gb, paint = m['paredes'], m['oitao'], m['janela']
    d0, d1, dz = DOOR
    # paredes: a da frente com a porta e uma janela, os lados com uma janela, o fundo com uma pequena
    win_front = WIN_FRONT
    wl_h = lambda t: EAVE
    T.wall(wl, rnd, P(-W, Y0, 0), P(W, Y0, 0), -Y, wl_h,
           [((d0 + W) / (2 * W), (d1 + W) / (2 * W), -1, dz), ((win_front[0] - win_front[1] + W) / (2 * W), (win_front[0] + win_front[1] + W) / (2 * W), win_front[2], win_front[3])])
    side_win = WIN_SIDE
    T.wall(wl, rnd, P(W, Y0, 0), P(W, Y1, 0), X, lambda t: EAVE + .13, [((side_win[0] - side_win[1] - Y0) / (Y1 - Y0), (side_win[0] + side_win[1] - Y0) / (Y1 - Y0), side_win[2], side_win[3])])
    T.wall(wl, rnd, P(-W, Y1, 0), P(-W, Y0, 0), -X, lambda t: EAVE + .13, [((Y1 - side_win[0] - side_win[1]) / (Y1 - Y0), (Y1 - side_win[0] + side_win[1]) / (Y1 - Y0), side_win[2], side_win[3])])
    back_win = WIN_BACK
    T.wall(wl, rnd, P(W, Y1, 0), P(-W, Y1, 0), Y, wl_h, [((W - back_win[0] - back_win[1]) / (2 * W), (W - back_win[0] + back_win[1]) / (2 * W), back_win[2], back_win[3])])
    k0 = round((EAVE - .13) / .235)
    gable(gb, rnd, Y0, -Y, k0)
    gable(gb, rnd, Y1, Y, k0)
    g = m['estrutura']
    for sx in (-1, 1):
        corner(g, sx, Y0, -1)
        corner(g, sx, Y1, 1)
    # janelas e o escuro de dentro (as janelas mostram ele, nao o outro lado)
    window(paint, P(win_front[0], Y0, 0), X, -Y, win_front[1], win_front[2], win_front[3])
    window(paint, P(W, side_win[0], 0), -Y, X, side_win[1], side_win[2], side_win[3])
    window(paint, P(-W, side_win[0], 0), Y, -X, side_win[1], side_win[2], side_win[3])
    window(paint, P(back_win[0], Y1, 0), -X, Y, back_win[1], back_win[2], back_win[3])
    h = EAVE + .1
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, h)
    door(paint)


def dark_inside(paint, y0, y1, w, h):
    """O escuro de dentro da casa, com um vao atras da porta para a folha abrir. Peca _escuro: a noite o jogo acende as janelas."""
    paint = DARK
    d0, d1, dz = DOOR
    a, b, ym, t = d0 - .1, d1 + .06, y0 + 1.05, dz + .02
    def box(xa, xb, ya, yb, za, zb):
        paint.beam([P((xa + xb) / 2, ya, (za + zb) / 2), P((xa + xb) / 2, yb, (za + zb) / 2)], (xb - xa, zb - za), 2, up=Z)
    box(-w, w, ym, y1, -.03, h)
    box(-w, a, y0, ym + .01, -.03, h - .006)
    box(b, w, y0, ym + .01, -.03, h - .006)
    box(a - .01, b + .01, y0 + .004, ym + .01, t, h - .012)
    box(a - .03, b + .03, Y0 - .02, ym + .03, -.06, -.006)                # chao do vao
    box(a - .05, a, Y0, y0 - .002, -.02, t)               # fecha entre a parede e o escuro
    box(b, b + .05, Y0, y0 - .002, -.02, t)
    box(a, b, Y0, y0 - .002, t, t + .05)


def door(paint):
    """Porta: folha de tabuas pintadas com travessas e macaneta (LEAF, peca solta que abre no jogo) e a moldura branca."""
    d0, d1, dz = DOOR
    for k in range(4):
        x = d0 + (d1 - d0) * (k + .5) / 4
        LEAF.beam([P(x, Y0 - .02, .01), P(x, Y0 - .02, dz - .01)], ((d1 - d0) / 4 - .008, .04), PAINT, up=-Y)
    for z in (.35, 1.5):
        LEAF.beam([P(d0 + .06, Y0 - .06, z), P(d1 - .06, Y0 - .06, z)], (.11, .035), PAINT, up=-Y)
    LEAF.tube([P(d1 - .13, Y0 - .08, .98), P(d1 - .13, Y0 - .13, .98)], .022, 1, n=6)
    for x in (d0 - .06, d1 + .06):
        paint.beam([P(x, Y0 - .095, 0), P(x, Y0 - .095, dz + .074)], (.11, .05), 0, up=-Y)
    paint.beam([P(d0 - .12, Y0 - .1, dz + .06), P(d1 + .12, Y0 - .1, dz + .06)], (.12, .05), 0, up=-Y)


def shingles(rf, rnd, eave, up_slope, nrm, length, axis=Y, span=None, cross=None):
    """Telhas grossas em fileiras desencontradas (como nas referencias): cada telha e uma peca, a de cima cobre a ponta
    da de baixo e mostra a borda grossa. A cor sai de ROOF: a da casa, com uma telha de remendo aqui e ali."""
    span = ROOF_Y if span is None else span  # de onde ate onde vao as fileiras, ao longo de axis
    tilt = (nrm - up_slope * .2).normalized()
    # forro de tabua escura por baixo: entre as telhas aparece madeira, nao o chao
    mid = eave + up_slope * (length / 2 - .02) - nrm * .05
    e = .006 if (nrm.x > 0 if cross is None else cross) else 0.0  # os forros das duas aguas se cruzam na cumeeira: pontas a 6 mm
    rf.beam([mid + axis * (span[0] + e), mid + axis * (span[1] - e)], (length + .04, .02), LINING, up=nrm)
    rows = math.ceil((length - .24) / .235) + 1  # fileiras espalhadas por igual: a ultima encosta na cumeeira
    step = (length - .24) / (rows - 1)
    for k in range(rows):
        c = .14 + k * step
        p = eave + up_slope * c + nrm * (.028 + .004 * (k % 2))
        y = span[0] - (.15 if k % 2 else 0.0)  # fileiras impares comecam meia telha antes
        while y < span[1] - .01:
            w = rnd.uniform(.26, .34)
            y0, y1 = max(y, span[0]), min(y + w, span[1])
            if y1 - y0 > .05:
                row = ROOF[1] if rnd.random() < ROOF[2] else ROOF[0]
                dz = nrm * rnd.uniform(-.004, .004)  # telhas um pouco desalinhadas
                rf.beam([p + dz + axis * (y0 + .007), p + dz + axis * (y1 - .007)], (.32, .05), row, up=tilt)
            y += w


def roof(m, rnd):
    """Telhado de duas aguas: telhas, cumeeira redonda por cima e testeiras inteiras em V (emendadas no meio)."""
    rf, trim = m['telhado'], m['beiral']
    over = .4
    ridge = P(0, 0, RIDGE + .14)
    sides = []
    for s in (-1, 1):
        eave = P(s * (W + over), 0, EAVE + .14 - over * SLOPE)
        up_slope = (ridge - eave).normalized()
        nrm = V((s * abs(up_slope.z), 0, abs(up_slope.x))).normalized()
        sides.append((eave, up_slope, nrm))
        shingles(rf, rnd, eave, up_slope, nrm, (ridge - eave).length)
        # beiral de baixo: da mesma altura das testeiras, com as pontas escondidas dentro delas
        cuts = [ROOF_Y]
        if KIND == "ben" and s > 0:   # aberto onde o telhado da oficina se junta ao da casa
            cuts = [(ROOF_Y[0], WING[1] - .35), (WING[2] + .35, ROOF_Y[1])]
        for y0, y1 in cuts:
            trim.beam([eave - up_slope * .025 + nrm * .07 + Y * y0, eave - up_slope * .025 + nrm * .07 + Y * y1], (.05, .22), 0, up=nrm)
    cos = abs(sides[0][2].z)  # na cumeeira a tabua corta em esquadria: a secao vertical fica maior
    for yy in (ROOF_Y[0] - .022, ROOF_Y[1] + .022):
        (ea, ua, na), (eb, ub, nb) = sides
        path = [ea + na * .07 - ua * .058 + Y * yy, ridge + Z * (.07 / cos) + Y * yy, eb + nb * .07 - ub * .058 + Y * yy]
        trim.beam(path, [(.22, .05), (.22 / cos, .05), (.22, .05)], 0, up=Y)
    # cumeeira: um rolo de telha por cima das duas aguas, com as pontas dentro das testeiras
    rf.tube([ridge + Z * .09 + Y * (ROOF_Y[0] - .03), ridge + Z * .09 + Y * (ROOF_Y[1] + .03)], .095, ROOF[0], n=8)
