"""Grandpa Jonah.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def jonah_things(g, o, rnd):
    """Coisas do pescador velho: banco na frente da casa, covos de caranguejo, remos velhos, lampiao e uma boia."""
    # banco comprido encostado na parede, a esquerda da porta
    for x in (-1.4, -.7):
        g.beam([P(x, Y0 - .32, 0), P(x, Y0 - .32, .4)], (.07, .3), 3, up=Y)
    g.beam([P(-1.52, Y0 - .32, .42), P(-.58, Y0 - .32, .42)], (.34, .05), 1, up=Z)
    o.tube([P(-.85, Y0 - .3, .45), P(-.85, Y0 - .22, .47)], [.012, .02], 2, n=5)      # cachimbo esquecido no banco
    o.tube([P(-.85, Y0 - .22, .47), P(-.85, Y0 - .22, .52)], .026, 2, n=6)
    # dois covos de caranguejo empilhados no canto da frente, a esquerda (fora do caminho da porta para a escada)
    for k, (c, h) in enumerate(((P(-1.45, .42, 0), .32), (P(-1.43, .45, .33), .28))):
        for z in (.01, h - .02):
            for s in (-1, 1):
                g.beam([c + P(-.3, s * .22, z), c + P(.3, s * .22, z)], (.035, .03), 3, up=Y)
                g.beam([c + P(s * .3, -.22, z + .004), c + P(s * .3, .22, z + .004)], (.035, .03), 3, up=X)
        for sx in (-1, 0, 1):
            for sy in (-1, 1):
                o.tube([c + P(sx * .29, sy * .21, .02), c + P(sx * .29, sy * .21, h - .02)], .007, 7, n=4)
    # remos cruzados na parede, a direita da janela
    for k, (a, b) in enumerate(((P(1.42, Y0 - .06, .3), P(1.18, Y0 - .06, 1.85)), (P(1.18, Y0 - .1, .3), P(1.45, Y0 - .1, 1.85)))):
        d = (b - a).normalized()
        g.tube([a, b - d * .45], .025, 3, n=6)
        g.beam([b - d * .47, b], [(.08, .02), (.14, .02)], 1, up=-Y)
    # lampiao pendurado na linha da frente e uma boia velha
    top = P(-.9, .12, EAVE - .17)
    o.tube([top, top - Z * .25], .006, 2, n=4)
    lamp = top - Z * .38
    o.tube([lamp - Z * .12, lamp - Z * .1, lamp + Z * .08, lamp + Z * .12], [.06, .08, .07, .03], 2, n=8)
    o.tube([lamp - Z * .09, lamp + Z * .07], .065, 3, n=8)
    top = P(1.35, .12, EAVE - .17)
    c = top - Z * .45
    o.tube([top, c + Z * .1], .006, 7, n=4)
    o.tube([c + Z * .1, c + Z * .07, c, c - Z * .07, c - Z * .1], [.03, .09, .11, .09, .03], 0, n=9)
    o.tube([c - Z * .01, c + Z * .01], .112, 6, n=9)
    # uma vara so
    foot, tip = P(-.72, Y0 - .11, .02), P(-.66, Y0 - .14, 1.9)   # de pe, ao lado do batente
    d = (tip - foot).normalized()
    o.tube([foot, foot + d * .45], .022, 7, n=6)
    o.tube([foot + d * .45, tip], [.016, .006], 2, n=5)


def jonah_inside(rnd):
    """Sala do Jonah: cama de coberta xadrez, cadeira de balanco junto do fogao, mesa com um barco na garrafa, roda de leme
    na parede, bau velho, cabide com capa e chapeu, garrafas na prateleira e tapete azul."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(-1.3, .34)], 2.2, 3.0)
    # cama no canto do fundo, a direita
    bx0, bx1, by0, by1 = RW - 1.4, RW - .06, RD - 2.0, RD - .06
    for x in (bx0 + .05, bx1 - .05):
        for yy in (by0 + .05, by1 - .05):
            fu.beam([P(x, yy, 0), P(x, yy, .42 if yy < by1 - .1 else .9)], (.09, .09), 3, up=X)
        fu.beam([P(x, by0, .3), P(x, by1, .3)], (.16, .06), 3, up=X)
    fu.beam([P(bx0, by0 + .05, .3), P(bx1, by0 + .05, .3)], (.14, .06), 3, up=Y)
    fu.beam([P(bx0 + .02, by1 - .05, .64), P(bx1 - .02, by1 - .05, .64)], (.44, .05), 1, up=Y)
    cl.beam([P(bx0 + .1, (by0 + by1) / 2, .44), P(bx1 - .1, (by0 + by1) / 2, .44)], (by1 - by0 - .12, .16), 0, up=Z)
    bedding(cl, tex(m, "colcha_jonah"), bx0, bx1, by0, by1, .52)
    # fogao no canto do fundo, a esquerda, e a cadeira de balanco virada para ele
    st = P(-RW + .5, RD - .5, 0)
    cl.beam([st, st + Z * .62], (.62, .52), 2, up=Y)
    cl.beam([st + Z * .62, st + Z * .67], (.68, .58), 1, up=Y)
    cl.tube([st + P(-.1, .1, .67), st + P(-.1, .1, RH + .2)], .07, 2, n=8)
    cl.beam([st - Y * .262 + Z * .18, st - Y * .262 + Z * .42], (.3, .012), 4, up=Y)
    kettle(m, st + P(.14, -.06, .67), ENAMEL, X * .8 - Y * .6)
    ch = P(-RW + .9, RD - 1.75, 0)
    for sx in (-1, 1):  # balanco: dois arcos no chao
        cl.tube([ch + P(sx * .22, -.32 + .64 * i / 6, .03 + .05 * ((i - 3) / 3) ** 2) for i in range(7)], .022, 2, n=5)
        fu.beam([ch + P(sx * .22, -.18, .06), ch + P(sx * .22, -.18, .45)], (.05, .05), 3, up=X)
        fu.beam([ch + P(sx * .22, .2, .06), ch + P(sx * .22, .25, 1.0)], (.05, .05), 3, up=X)
    fu.beam([ch + P(-.26, .0, .46), ch + P(.26, .0, .46)], (.44, .04), 1, up=Z)
    fu.beam([ch + P(-.24, .24, .75), ch + P(.24, .24, .75)], (.48, .03), 1, up=(Y * 1 + Z * -.2).normalized())
    cl.beam([ch + P(-.2, .0, .49), ch + P(.2, .0, .49)], (.36, .03), 4, up=Z)        # almofada
    # mesa redonda com um banco, garrafa com barquinho dentro
    t = P(.6, 2.0, 0)
    fu.tube([t, t + Z * .7], [.06, .05], 3, n=8)
    fu.tube([t + Z * .02, t + Z * .05], [.3, .3], 3, n=10)
    fu.tube([t + Z * .7, t + Z * .75], [.48, .48], 1, n=16)
    s = t + P(0, -.7, 0)
    fu.tube([s, s + Z * .42], [.05, .04], 3, n=6)
    fu.tube([s + Z * .42, s + Z * .46], [.2, .2], 1, n=12)
    fd = tex(m, "comidas")
    stew(fd, t + P(.02, -.24, .751), .12)
    loaf(fd, t + P(.27, .1, .751), 1.2, .11)
    bot = t + P(-.12, .14, .824)
    gl = m.setdefault("copo", S.Mesh())
    gl.tube([bot + X * x for x in (-.17, -.16, .10, .15, .24, .25)], [.05, .07, .07, .03, .027, .034], 0, n=10)
    cl.tube([bot + X * .235, bot + X * .28], [.021, .025], 7, n=7)
    toy_boat(cl, bot + P(-.05, 0, -.035), X, .5, 4)      # o barquinho dentro da garrafa
    for x in (-.12, .06): fu.beam([bot + P(x, -.07, -.036), bot + P(x, .07, -.036)], (.03, .026), 3, up=Z)
    # roda de leme na parede do fundo, a direita da janela
    wh = P(.55, RD - .05, 1.5)
    cl.tube([wh + P(.33 * math.cos(a * math.pi / 8), 0, .33 * math.sin(a * math.pi / 8)) for a in range(17)], .025, 3, n=5)
    for k in range(8):
        a = k * math.pi / 4
        d = P(math.cos(a), 0, math.sin(a))
        cl.tube([wh, wh + d * .45], [.022, .018], 3, n=5)
    cl.tube([wh - Y * .02, wh + Y * .02], .07, 2, n=8)
    # bau velho perto da cama
    c = P(RW - .45, 2.3, 0)
    fu.beam([c, c + Z * .45], (.5, .75), 3, up=Y)
    fu.beam([c + Z * .45, c + Z * .515], (.54, .79), 4, up=Y)
    # cabide perto da porta, com capa amarela e chapeu
    hk = P(-RW + .05, .9, 1.7)
    fu.beam([hk - Y * .35, hk + Y * .35], (.08, .03), 3, up=X)
    cl.beam([hk + P(.07, -.15, -.45), hk + P(.07, -.15, -.02)], [(.3, .08), (.22, .06)], 3, up=X)   # capa de chuva
    cl.tube([hk + P(.1, .18, -.12), hk + P(.1, .18, -.05), hk + P(.1, .18, .0)], [.17, .1, .05], 3, n=10)  # chapeu
    # prateleira com garrafas na parede da esquerda
    for z in (1.2, 1.6):
        fu.beam([P(-RW + .14, 2.9, z), P(-RW + .14, 3.9, z)], (.26, .035), 1, up=Z)
    for k in range(3):
        bottle(m, P(-RW + .14, 3.05 + k * .19, 1.218), (.27, .31, .28)[k], (6, 5, 4)[k], .7)
    jar(m, P(-RW + .14, 3.72, 1.218), 3, 1.2)
    books(m, rnd, P(-RW + .14, 2.95, 0), P(-RW + .14, 3.4, 0), 1.618, .2, X)
    conch(m, P(-RW + .14, 3.65, 1.618), .16, Y)
    # tapete azul no meio
    for k, row in enumerate((5, 0, 5, 0, 5)):
        cl.beam([P(-1.1, 1.0 + k * .26, .006), P(.2, 1.0 + k * .26, .006)], (.26, .012), row, up=Z)
    finish_room("jonah", m)
