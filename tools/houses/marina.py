"""Marina Cole.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def marina_things(g, o, rnd):
    """Coisas de pescadora: rede no guarda-corpo, boias penduradas, varas, corda, caixote e balde."""
    # rede secando por fora do guarda-corpo da esquerda
    x = -FW - .02
    ys = [.2 + .11 * i for i in range(10)]   # de esteio a esteio: nao passa do fim do guarda-corpo
    for y in ys:
        sag = .04 * math.sin((y - ys[0]) / (ys[-1] - ys[0]) * math.pi)
        o.tube([P(x, y, .9), P(x - .03, y + .01, .6 - sag), P(x - .02, y, .28 - sag * 2)], .009, 7, n=4)
    for z in (.36, .5, .64, .78):
        o.tube([P(x - .02 - .01 * (z < .5), y, z - .03 * math.sin((y - ys[0]) / (ys[-1] - ys[0]) * math.pi)) for y in ys], .009, 7, n=4)
    for y in ys[::2]:  # boias de cortica na beira de cima
        o.tube([P(x, y - .035, .9), P(x, y + .035, .9)], .028, 3, n=6)
    # boias penduradas na linha da frente, vermelhas e brancas
    for k, xx in enumerate((-1.55, -1.15, 1.78)):  # longe da janela da frente
        top = P(xx, .12, EAVE - .17)
        c = top - Z * (.35 + .08 * k)
        o.tube([top, c + Z * .1], .006, 7, n=4)
        o.tube([c + Z * .1, c + Z * .07, c, c - Z * .07, c - Z * .1], [.03, .09, .11, .09, .03], (4, 0, 4)[k], n=9)
        o.tube([c - Z * .01, c + Z * .01], .112, (0, 4, 0)[k], n=9)
    # duas varas encostadas na parede, ao lado da porta
    for k, fx in enumerate((-.95, -.78)):
        foot = P(fx, Y0 - .16, .02)
        tip = P(fx - .25 - .1 * k, Y0 - .1, 2.0 - .12 * k)
        d = (tip - foot).normalized()
        o.tube([foot, foot + d * .45], .022, 7, n=6)
        o.tube([foot + d * .45, tip], [.016, .006], 2, n=5)
        o.tube([foot + d * .32, foot + d * .32 + V((.05, -.05, 0))], .035, 1, n=6)  # molinete
    # rolo de corda no chao da varanda
    o.coil(P(-1.85, 1.1, .03), Z, .17, .026, 4, .045, n=9)   # no canto, fora do caminho
    # caixote de madeira e balde
    crate(g, P(-1.45, .6, 0))
    b = P(-.95, .45, 0)
    o.tube([b, b + Z * .26], [.12, .15], 5, n=10)
    o.tube([b + Z * .245, b + Z * .25], [.14, .14], 2, n=10)  # agua escura la dentro
    o.tube([b + P(-.15, 0, .26), b + P(0, 0, .42), b + P(.15, 0, .26)], .008, 2, n=4)


def marina_inside(rnd):
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(1.6, .38), (-.4, .38)], 1.9, 3.4)
    # cama no canto do fundo, a esquerda: estrado, colchao, coberta azul e travesseiro
    bx0, bx1, by0, by1 = -RW + .06, -RW + 1.46, RD - 2.05, RD - .06
    for x in (bx0 + .05, bx1 - .05):
        for yy in (by0 + .05, by1 - .05):
            fu.beam([P(x, yy, 0), P(x, yy, .42 if yy < by1 - .1 else .95)], (.09, .09), 3, up=X)
    for x in (bx0 + .05, bx1 - .05):
        fu.beam([P(x, by0, .3), P(x, by1, .3)], (.16, .06), 3, up=X)
    fu.beam([P(bx0, by0 + .05, .3), P(bx1, by0 + .05, .3)], (.14, .06), 3, up=Y)  # mais baixa que as laterais: sem face no mesmo plano
    fu.beam([P(bx0 + .02, by1 - .05, .66), P(bx1 - .02, by1 - .05, .66)], (.5, .05), 1, up=Y)    # cabeceira
    cl.beam([P(bx0 + .1, (by0 + by1) / 2, .44), P(bx1 - .1, (by0 + by1) / 2, .44)], (by1 - by0 - .12, .16), 0, up=Z)
    bedding(cl, tex(m, "colcha_marina"), bx0, bx1, by0, by1, .52)
    # bau no pe da cama
    c = P((bx0 + bx1) / 2, by0 - .35, 0)
    fu.beam([c + Z * .0, c + Z * .44], [(.8, .45), (.8, .45)], 3, up=Y)
    fu.beam([c + Z * .44, c + Z * .52], (.84, .49), 4, up=Y)
    for s in (-1, 1):
        cl.beam([c + X * s * .28 - Y * .232, c + X * s * .28 - Y * .232 + Z * .5], (.05, .012), 2, up=Y)
    # mesa e dois bancos, a direita
    t = P(1.2, 2.3, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .4, sy * .32, 0), t + P(sx * .4, sy * .32, .72)], (.07, .07), 3, up=X)
    fu.beam([t + P(-.52, 0, .745), t + P(.52, 0, .745)], (.84, .05), 0, up=Z)
    for d in (-1, 1):
        s = t + P(0, d * .72, 0)
        for sx in (-1, 1):
            fu.beam([s + P(sx * .18, 0, 0), s + P(sx * .18, 0, .43)], (.06, .2), 3, up=Y)
        fu.beam([s + P(-.25, 0, .455), s + P(.25, 0, .455)], (.26, .05), 1, up=Z)
    cl.tube([t + P(.18, .05, .77), t + P(.18, .05, .9)], [.06, .05], 4, n=8)          # caneca
    cl.beam([t + P(-.3, -.05, .776), t + P(.0, -.05, .776)], (.36, .012), 7, up=Z)    # pano de prato
    fd = tex(m, "comidas")
    q = plate(fd, t + P(-.15, -.05, .783))
    for s in (-1, 1): taco(fd, q + P(.02 + s * .048, s * .012, .012 * (s < 0)), -math.pi / 2 + .12 * s, .105)
    # fogao de ferro no canto do fundo, a direita, com o cano subindo
    st = P(RW - .5, RD - .5, 0)
    cl.beam([st, st + Z * .62], (.62, .52), 2, up=Y)
    cl.beam([st + Z * .62, st + Z * .67], (.68, .58), 1, up=Y)
    cl.tube([st + P(.1, .1, .67), st + P(.1, .1, RH + .2)], .07, 2, n=8)
    cl.beam([st - Y * .262 + Z * .18, st - Y * .262 + Z * .42], (.3, .012), 4, up=Y)  # portinha com brasa
    # prateleira na parede da direita, com potes e livros
    for z in (1.15, 1.6):
        fu.beam([P(RW - .14, 1.2, z), P(RW - .14, 2.4, z)], (.26, .035), 1, up=Z)
    for k in range(5):
        p = P(RW - .14, 1.32 + k * .23, 1.168)
        cl.tube([p, p + Z * (.14 + .04 * (k % 2))], .055, (5, 6, 0, 4, 6)[k], n=8)
    for k in range(4):
        cl.beam([P(RW - .14, 1.3 + k * .07, 1.62), P(RW - .14, 1.3 + k * .07, 1.84 - .03 * k)], (.2, .055), (4, 5, 6, 3)[k], up=Y)
    # varas no suporte da parede da esquerda, perto da porta
    fu.beam([P(-RW + .05, .5, 1.75), P(-RW + .05, 1.4, 1.75)], (.08, .04), 3, up=X)
    for k in range(3):
        y = .62 + k * .3
        foot = P(-RW + .14, y, .02)
        tip = P(-RW + .1, y + .08, 2.45)
        cl.tube([foot, foot + Z * .5], .022, 7, n=6)
        cl.tube([foot + Z * .5, tip], [.016, .006], 2, n=5)
    # boias e rede no canto da frente, a direita
    for k, (x, y) in enumerate(((RW - .35, .4), (RW - .7, .32), (RW - .45, .72))):
        c = P(x, y, .11)
        cl.tube([c - Z * .1, c - Z * .07, c, c + Z * .07, c + Z * .1], [.03, .09, .11, .09, .03], (4, 0, 4)[k], n=9)
    for k in range(7):
        y = .25 + k * .1
        cl.tube([P(RW - .04, y, 1.9), P(RW - .08, y + .02, 1.2), P(RW - .12, y, .5)], .008, 7, n=4)
    for z in (.7, 1.0, 1.3, 1.6):
        cl.tube([P(RW - .06 - .1 * (1.9 - z) / 1.4, .25 + .1 * k, z) for k in range(7)], .008, 7, n=4)
    # tapete listrado no meio
    for k, row in enumerate((4, 0, 4, 0, 4)):
        cl.beam([P(-.9, 1.4 + k * .28, .006), P(.6, 1.4 + k * .28, .006)], (.28, .012), row, up=Z)
    # quadro do trofeu na parede do fundo (o peixe e posto no jogo)
    fu.beam([P(.6, RD - .03, 1.22), P(.6, RD - .03, 1.78)], (1.15, .03), 3, up=-Y)
    finish_room("marina", m)
