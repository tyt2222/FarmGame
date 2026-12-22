"""Familia Barlow.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def barlow_things(g, o, rnd):
    """Varanda da familia: costura da Clara, conchas da Nina, ferramentas do Ross, banco, e a arvore com o balanco."""
    # mesa de costura e banquinho no canto esquerdo
    t = P(-1.8, .9, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            g.beam([t + P(sx * .32, sy * .2, 0), t + P(sx * .32, sy * .2, .7)], (.06, .06), 3, up=X)
    g.beam([t + P(-.4, 0, .725), t + P(.4, 0, .725)], (.5, .05), 1, up=Z)
    for k, row in enumerate((5, 0, 4, 6)):  # pilha de panos dobrados
        o.beam([t + P(-.3, -.05, .762 + k * .026), t + P(-.02, -.05, .762 + k * .026)], (.3, .024), row, up=Z)
    for k, row in enumerate((4, 5, 3, 0)):  # carreteis
        q = t + P(.08 + k * .07, .12, .75)
        o.tube([q, q + Z * .07], [.022, .022], row, n=6)
    mq = t + P(.2, -.06, .75)  # maquina de costura
    o.beam([mq, mq + Z * .1], (.26, .13), 2, up=Y)
    o.beam([mq + P(.09, 0, .1), mq + P(.09, 0, .24)], (.06, .08), 2, up=Y)
    o.beam([mq + P(.14, 0, .24), mq + P(-.11, 0, .24)], (.095, .06), 2, up=Z)
    o.tube([mq + P(.2, -.045, .17), mq + P(.2, .045, .17)], .05, 3, n=8)
    s = P(-1.8, .4, 0)
    o.tube([s, s + Z * .42], [.05, .04], 3, n=6)
    o.tube([s + Z * .42, s + Z * .46], [.17, .17], 4, n=10)
    # vela sendo remendada, pendurada por fora do guarda-corpo da esquerda
    x = -W - .02
    for k in range(5):
        y0 = .2 + k * .27
        o.beam([P(x - .006 * (k % 2), y0 + .13, .93), P(x - .03 - .006 * (k % 2), y0 + .13, .55), P(x - .01 - .006 * (k % 2), y0 + .13, .18)], (.27, .015), 0, up=X)
    for y, z, row in ((.55, .7, 5), (1.05, .45, 4), (.85, .3, 3)):
        o.beam([P(x - .045, y, z - .08), P(x - .045, y, z + .08)], (.16, .008), row, up=X)  # remendos
    # banco embaixo da janela da direita
    b = P(1.45, Y0 - .3, 0)
    for sx in (-1, 1):
        g.beam([b + P(sx * .36, 0, 0), b + P(sx * .36, 0, .4)], (.07, .26), 3, up=Y)
    g.beam([b + P(-.5, 0, .425), b + P(.5, 0, .425)], (.32, .05), 1, up=Z)
    # balde de conchas da Nina perto da escada, e conchas no corrimao da direita
    q = P(1.15, .35, 0)
    o.tube([q, q + Z * .24], [.11, .13], 5, n=10)
    o.tube([q + Z * .2, q + Z * .27], [.12, .06], 2, n=8)
    for k in range(6):
        a = k * 1.05
        c = q + P(math.cos(a) * .06, math.sin(a) * .06, .26 + .015 * (k % 2))
        o.tube([c, c + Z * .03, c + Z * .05], [.035, .025, .006], (0, 3, 4, 0, 3, 0)[k], n=6)
    for k in range(5):
        c = P(W - .06, .3 + k * .28, .929)
        o.tube([c, c + Z * .03, c + Z * .05], [.04, .028, .008], (0, 3, 0, 4, 0)[k], n=6)
    # estacas e macete do Ross encostados na parede, depois da janela
    for k in range(3):
        f = P(2.1 + k * .09, Y0 - .18, .02)
        o.beam([f, f + P(-.04, .06, 1.15 - .1 * k)], (.06, .06), 3, up=X)
    m_ = P(2.38, Y0 - .2, .02)
    o.tube([m_, m_ + P(-.05, .05, .7)], .022, 3, n=6)
    o.tube([m_ + P(-.05 - .1, .05, .7), m_ + P(-.05 + .1, .05, .7)], .065, 2, n=8)
    o.coil(P(1.95, .45, .03), Z, .16, .024, 4, .045, n=9)



def barlow_inside(rnd):
    """Dentro dos Barlow: sala e cozinha na frente (mesa para tres, fogao, louceiro, costura da Clara) e, depois da
    parede do meio, o quarto (cama de casal, caminha da Nina com conchas, bau e a escada do sotao)."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    wl, fu, cl = m["parede"], m["moveis"], m["pano"]
    room(m, rnd, [(-1.8, .38), (1.8, .38)], 1.8, 1.8)
    PY, dx0, dx1 = 3.5, 1.3, 2.3
    # meia-parede entre a sala e o quarto (a camera de cima ve os dois comodos), com a passagem a direita
    for k in range(5):
        z = k * .235 + .125
        th = .1 + .008 * (k % 2)
        e = .006 * (k % 2)  # pontas de fileiras vizinhas a 6 mm uma da outra
        for a, b in ((-RW - .03 - e, dx0 - e), (dx1 + e, RW + .03 + e)):
            wl.beam([P(a, PY, z), P(b, PY, z)], (.25, th), rnd.choice((2, 4, 5, 4, 2)), up=Y)
    for a, b in ((-RW - .02, dx0 + .04), (dx1 - .04, RW + .02)):  # tampa de tabua por cima
        fu.beam([P(a, PY, 1.21), P(b, PY, 1.21)], (.16, .05), 3, up=Z)
    for x in (dx0 - .04, dx1 + .04):  # pilares da passagem
        fu.beam([P(x, PY, -.02), P(x, PY, 1.34)], (.1, .14), 3, up=Y)
        fu.tube([P(x, PY, 1.34), P(x, PY, 1.38), P(x, PY, 1.42)], [.06, .05, .015], 3, n=8)
    # fogao no canto do meio, a esquerda
    st = P(-RW + .5, PY - .45, 0)
    cl.beam([st, st + Z * .62], (.62, .52), 2, up=Y)
    cl.beam([st + Z * .62, st + Z * .67], (.68, .58), 1, up=Y)
    cl.tube([st + P(-.1, .1, .67), st + P(-.1, .1, RH + .2)], .07, 2, n=8)
    cl.beam([st - Y * .262 + Z * .18, st - Y * .262 + Z * .42], (.3, .012), 4, up=Y)
    pan(m, st + P(.14, -.06, .67), .13, .12, COPPER)
    # louceiro com pratos na parede da esquerda
    lc = P(-RW + .24, .9, 0)
    fu.beam([lc, lc + Z * .85], (.82, .42), 3, up=X)
    fu.beam([lc + Z * .85, lc + Z * .9], (.86, .46), 1, up=X)
    for z in (1.25, 1.6, 1.9):
        fu.beam([lc + Z * z - Y * .4, lc + Z * z + Y * .4], (.28, .03), 3, up=Z)
    for z in (1.27, 1.62):
        for k in range(4):
            q = lc + P(.02, -.3 + k * .2, z + .09)
            if k % 2 == 0 or z < 1.5: facing(tex(m, "comidas"), q - X * .05, (X + Z * .2).normalized(), (Z - X * .2).normalized(), lambda: plate(tex(m, "comidas"), P(0, 0, 0), .092))
            else: cup(m, q - Z * .085, (RED, GREEN)[k // 2], None, Y)
    # mesa para tres
    t = P(-.6, 2.0, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .38, sy * .55, 0), t + P(sx * .38, sy * .55, .72)], (.07, .07), 3, up=X)
    fu.beam([t + P(-.5, 0, .745), t + P(.5, 0, .745)], (1.3, .05), 0, up=Z)
    cl.beam([t + P(-.3, 0, .776), t + P(.3, 0, .776)], (.9, .012), 4, up=Z)  # toalha
    fd = tex(m, "comidas")
    pie(fd, t + P(0, -.02, .783), .15)
    loaf(fd, t + P(.02, -.36, .783), .3, .13)
    for x, y in ((-.33, 0), (.33, 0), (0, .4)):
        rolls(fd, plate(fd, t + P(x, y, .783), .11), .05, ((0, 0),))
    for c, f in ((t + P(-.8, 0, 0), X), (t + P(.8, 0, 0), -X), (t + P(0, .9, 0), -Y)):
        for a in (-1, 1):
            for b in (-1, 1):
                side = f.cross(Z)
                fu.beam([c + side * a * .17 + f * b * .17, c + side * a * .17 + f * b * .17 + Z * .43], (.05, .05), 3, up=X)
        fu.beam([c - side * .22 + Z * .445, c + side * .22 + Z * .445], (.44, .05), 1, up=Z)
        fu.beam([c - f * .2 - side * .2 + Z * .8, c - f * .2 + side * .2 + Z * .8], (.18, .04), 3, up=f)  # encosto
        for a in (-1, 1):
            fu.beam([c - f * .2 + side * a * .17 + Z * .45, c - f * .2 + side * a * .17 + Z * .72], (.034, .034), 3, up=X)
    # costura da Clara no canto da frente, a direita: mesa, maquina, manequim e cesto de tecidos
    s = P(RW - .45, .95, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([s + P(sx * .25, sy * .3, 0), s + P(sx * .25, sy * .3, .72)], (.06, .06), 3, up=X)
    fu.beam([s + P(0, -.4, .745), s + P(0, .4, .745)], (.62, .05), 1, up=Z)
    cl.beam([s + P(0, 0, .77), s + P(0, 0, .87)], (.13, .26), 2, up=X)
    cl.beam([s + P(0, .09, .87), s + P(0, .09, 1.0)], (.06, .07), 2, up=X)
    cl.tube([s + P(-.05, .11, .94), s + P(.05, .11, .94)], .05, 3, n=8)
    mn = P(RW - .45, 2.6, 0)
    cl.tube([mn, mn + Z * .04], [.2, .2], 2, n=8)
    cl.tube([mn + Z * .02, mn + Z * .95], .02, 2, n=5)
    cl.tube([mn + Z * .95, mn + Z * 1.05, mn + Z * 1.25, mn + Z * 1.45, mn + Z * 1.55], [.17, .2, .16, .2, .06], 5, n=10)
    bk = P(RW - .4, .32, 0)
    cl.tube([bk, bk + Z * .3], [.18, .22], 7, n=10)
    for k, row in enumerate((4, 5, 6)):
        ball(m, bk + P(.09 * math.cos(k * 2.1), .09 * math.sin(k * 2.1), .32 + .02 * k), .085, row)
    cloths(m, lc + P(.0, -.16, .9), Y, X, .32, .26, (0, 2, 3))
    jug(m, lc + P(.0, .22, .9), FLORAL, -Y)
    for k, row in enumerate((5, 0, 5, 0, 5)):  # tapete
        cl.beam([P(-.6 + k * .3, .5, .006), P(-.6 + k * .3, 1.2, .006)], (.3, .012), row, up=Z)
    # quarto: cama de casal no canto da esquerda
    bx0, bx1, by0, by1 = -RW + .06, -RW + 1.7, RD - 2.1, RD - .06
    for x in (bx0 + .05, bx1 - .05):
        for yy in (by0 + .05, by1 - .05):
            fu.beam([P(x, yy, 0), P(x, yy, .42 if yy < by1 - .1 else 1.0)], (.09, .09), 3, up=X)
        fu.beam([P(x, by0, .3), P(x, by1, .3)], (.16, .06), 3, up=X)
    fu.beam([P(bx0, by0 + .05, .3), P(bx1, by0 + .05, .3)], (.14, .06), 3, up=Y)
    fu.beam([P(bx0 + .02, by1 - .05, .7), P(bx1 - .02, by1 - .05, .7)], (.5, .05), 1, up=Y)
    cl.beam([P(bx0 + .1, (by0 + by1) / 2, .44), P(bx1 - .1, (by0 + by1) / 2, .44)], (by1 - by0 - .12, .16), 0, up=Z)
    bedding(cl, tex(m, "colcha_barlow"), bx0, bx1, by0, by1, .52, 2)
    c = P((bx0 + bx1) / 2, by0 - .35, 0)
    fu.beam([c, c + Z * .44], (.8, .45), 3, up=Y)
    fu.beam([c + Z * .44, c + Z * .52], (.84, .49), 4, up=Y)
    # caminha da Nina, a direita, com coberta vermelha, um bichinho e a prateleira de conchas
    nx0, nx1, ny0, ny1 = RW - 1.0, RW - .06, RD - 1.7, RD - .06
    for x in (nx0 + .04, nx1 - .04):
        for yy in (ny0 + .04, ny1 - .04):
            fu.beam([P(x, yy, 0), P(x, yy, .35 if yy < ny1 - .1 else .8)], (.07, .07), 3, up=X)
        fu.beam([P(x, ny0, .25), P(x, ny1, .25)], (.12, .05), 3, up=X)
    cl.beam([P(nx0 + .08, (ny0 + ny1) / 2, .36), P(nx1 - .08, (ny0 + ny1) / 2, .36)], (ny1 - ny0 - .1, .14), 0, up=Z)
    bedding(cl, tex(m, "colcha_nina"), nx0, nx1, ny0, ny1, .43, hang=.2)
    bb = P(nx0 + .3, ny1 - .62, .475)
    cl.tube([bb, bb + Z * .12, bb + Z * .16], [.07, .06, .0], 3, n=8)
    cl.tube([bb + Z * h for h in (.14, .18, .23, .26)], [.045, .066, .062, .03], 3, n=8)
    for s in (-1, 1): cl.tube([bb + P(s * .045, 0, .24), bb + P(s * .052, 0, .28)], [.024, .012], 3, n=6)
    medal(m, bb + P(0, -.069, .205), -Y, Z, .052, "urso", 10)
    for z in (1.2, 1.55):
        fu.beam([P(RW - .14, 3.75, z), P(RW - .14, 4.55, z)], (.24, .035), 1, up=Z)
        for k in range(5):
            q = P(RW - .14, 3.85 + k * .15, z + .018)
            if (k + (z > 1.4)) % 3 == 1: conch(m, q, .11, Y)
            else: scallop(m, q, .068, math.pi)
    # escada do sotao encostada na parede do fundo
    for sx in (-1, 1):
        fu.beam([P(sx * .22, RD - .55, 0), P(sx * .22, RD - .08, RH + .2)], (.06, .08), 3, up=X)
    for k in range(9):
        f = (k + .5) / 9
        y = RD - .55 + .47 * f
        cl.tube([P(-.22, y, (RH + .2) * f), P(.22, y, (RH + .2) * f)], .02, 3, n=6)
    finish_room("barlow", m)
