"""Lorraine Pike, a peixeira: sobrado com a loja de pedra embaixo (balcoes de peixe e toldo listrado) e a casa de tabua azul em
cima, avancando sobre a loja, com temperos nas janelas.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def fish(o, c, d, n, s=1.0, row=1, belly=0, thick=.09):
    """Peixe deitado: d aponta para a cabeca, n para quem olha."""
    side = n.cross(d).normalized()
    q = lambda t, u=0.0, h=0.0: c + d * t * s + side * u * s + n * h * s
    o.beam([q(t) for t in (-.34, -.2, 0, .18, .32, .38)], [(w * s, thick * s * k) for w, k in ((.07, .4), (.2, .8), (.29, 1), (.25, 1), (.12, .7), (.03, .4))], row, up=n)
    o.beam([q(t, u) for t, u in ((-.2, -.055), (0, -.09), (.16, -.08), (.27, -.05))], [(w * s, thick * s * k + .02) for w, k in ((.03, .7), (.1, .9), (.09, .9), (.03, .7))], belly, up=n)
    o.beam([q(-.3), q(-.4), q(-.52)], [(.05 * s, thick * .4 * s), (.14 * s, thick * .3 * s), (.27 * s, thick * .2 * s)], row, up=n)
    o.beam([q(.1, .13), q(-.04, .18), q(-.14, .13)], [(.03 * s, .02 * s), (.09 * s, .02 * s), (.02 * s, .02 * s)], row, up=n)
    o.tube([q(.25, .025, thick * .3), q(.25, .025, thick * .56)], .02 * s, 2, n=6)


def lorraine_body(m, rnd):
    st, paint, g, up_ = m["pedra"], m["janela"], m["estrutura"], m["paredes"]
    d0, d1, dz = DOOR
    rows = (0, 0, 4, 2)
    half = lambda z: min(W, (roof_z(0) - .03 - z) / SLOPE)
    lo, hi = lambda z: -half(z), lambda z: half(z)
    # terreo de pedra, recuado
    masonry(st, rnd, P(0, Y0, 0), X, -Y, lo, hi, FLOOR2 - .16, [(d0, d1, -1, dz)] + [(x - h, x + h, z0, z1) for x, h, z0, z1 in WIN_FRONT], rows)
    x, h, z0, z1 = WIN_BACK
    masonry(st, rnd, P(0, Y1, 0), X, Y, lo, hi, FLOOR2 - .16, [(x - h, x + h, z0, z1)], rows)
    window(paint, P(x, Y1, 0), -X, Y, h, z0, z1)
    y, h, z0, z1 = WIN_SIDE
    for sx in (-1, 1):
        masonry(st, rnd, P(sx * W, 0, 0), Y, X * sx, lambda z: Y0, lambda z: Y1, FLOOR2 - .16, [(y - h, y + h, z0, z1)], rows)
        window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
        quoins(st, rnd, sx * W, Y0, sx, -1, FLOOR2 - .17)
        quoins(st, rnd, sx * W, Y1, sx, 1, FLOOR2 - .17)
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, FLOOR2 - .2)
    door(paint)
    # andar de cima, de tabua azul, a frente da loja
    keep = ROWS
    globals()["ROWS"] = (5,)
    boards(up_, rnd, P(0, YU, 0), X, -Y, lo, hi, 11, 99, [(x - h, x + h, z0, z1) for x, h, z0, z1 in WIN_UP + (WIN_LOFT,)])
    x, h, z0, z1 = WIN_BACK_UP
    boards(up_, rnd, P(0, Y1, 0), X, Y, lo, hi, 11, 99, [(x - h, x + h, z0, z1)])
    window(paint, P(x, Y1, 0), -X, Y, h, z0, z1)
    y, h, z0, z1 = WIN_SIDE_UP
    for sx in (-1, 1):
        boards(up_, rnd, P(sx * W, 0, 0), Y, X * sx, lambda z: YU, lambda z: Y1, 11, roof_z(W) - .03, [(y - h, y + h, z0, z1)])
        window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
        for yc, ny in ((YU, -1), (Y1, 1)):   # quinas brancas
            paint.beam([P(sx * (W + .07), yc + ny * .0075, FLOOR2 - .02), P(sx * (W + .07), yc + ny * .0075, EAVE + .06)], (.155, .03), 0, up=X)
            paint.beam([P(sx * (W - .0075), yc + ny * .07, FLOOR2 - .02), P(sx * (W - .0075), yc + ny * .07, EAVE + .06)], (.125, .03), 0, up=Y)
        paint.beam([P(sx * (W + .045), YU - .02, EAVE + .02), P(sx * (W + .045), Y1 + .02, EAVE + .02)], (.18, .062), 0, up=X)
        g.beam([P(sx * (W + .01), YU + .12, FLOOR2 - .1), P(sx * (W + .01), Y1 + .08, FLOOR2 - .1)], (.2, .16), 3, up=X)
    globals()["ROWS"] = keep
    for x, h, z0, z1 in WIN_UP + (WIN_LOFT,):
        window(paint, P(x, YU, 0), X, -Y, h, z0, z1)
    paint.beam([P(0, YU + .08, WIN_LOFT[2] - .15), P(0, YU + .08, WIN_LOFT[3] + .15)], (2 * WIN_LOFT[1] + .3, .02), 2, up=Y)
    paint.beam([P(0, YU + .06, (FLOOR2 + EAVE) / 2 + .01), P(0, Y1 - .06, (FLOOR2 + EAVE) / 2 + .01)], (2 * W - .12, EAVE - FLOOR2 - .04), 2, up=Z)
    g.beam([P(-W - .1, Y1 + .01, FLOOR2 - .106), P(W + .1, Y1 + .01, FLOOR2 - .106)], (.2, .16), 3, up=Y)
    # o balanco: viga da frente, forro, barrotes e esteios com maos-francesas
    g.beam([P(-W - .1, YU, FLOOR2 - .1), P(W + .1, YU, FLOOR2 - .1)], (.21, .2), 3, up=Y)
    g.beam([P(0, YU + .06, FLOOR2 - .05), P(0, Y0 + .06, FLOOR2 - .05)], (2 * W - .1, .05), 1, up=Z)
    for k in range(8):
        x = -W + .4 + (2 * W - .8) * k / 7
        g.beam([P(x, YU + .05, FLOOR2 - .13), P(x, Y0 - .03, FLOOR2 - .13)], (.09, .11), 3, up=Z)
    for x in (-(W - .1), -.95, .95, W - .1):
        g.beam([P(x, YU, .02), P(x, YU, FLOOR2 - .18)], (.16, .16), 3, up=X)
        g.beam([P(x, YU, 0), P(x, YU, .12)], (.2, .2), 3, up=X)
    for sx in (-1, 1):       # lados da varanda: tres tabuas
        e = sx * (W - .06)
        g.beam([P(e, Y0 - .1, 0), P(e, Y0 - .1, .92)], (.1, .1), 3, up=X)
        for k in range(3):
            g.beam([P(e, YU, .2 + k * .25), P(e, Y0 - .1, .2 + k * .25)], (.2, .045), (2, 4, 5)[k], up=X)


def awning(o):
    """Toldo listrado de vermelho e branco em cima dos balcoes, com a beirada em bicos."""
    a, b = P(0, YU - .1, FLOOR2 - .08), P(0, -.74, 2.1)
    n = X.cross(a - b).normalized()
    if n.z < 0: n = -n
    num = 15
    w = (2 * W + .3) / num
    for k in range(num):
        x, row = X * (-W - .15 + w * (k + .5)), (4, 0)[k % 2]
        o.beam([a + x, b + x], (w - .002, .035), row, up=n)
        q = b + x + P(0, -.012, .01)
        o.beam([q, q - Z * .13, q - Z * .21], [(w - .002, .025), (w - .002, .025), (w * .45, .025)], row, up=Y)
    for sx in (-1, 1):       # bracos de ferro
        o.beam([P(sx * (W - .1), YU - .07, 1.72), P(sx * (W - .1), -.68, 2.07)], (.045, .045), 2, up=X)


def fish_counter(g, o, rnd, x0, x1, kinds):
    """Balcao de tabuas com a cama de gelo inclinada para a rua e os peixes em fila."""
    for k in range(3):
        g.beam([P(x0, -.06, .14 + k * .24), P(x1, -.06, .14 + k * .24)], (.23, .04), (4, 1, 5)[k], up=Y)
        for x in (x0 + .02, x1 - .02):
            g.beam([P(x, -.036, .137 + k * .24), P(x, .46, .137 + k * .24)], (.224, .04), 2, up=X)
    a, b = P(0, .5, .87), P(0, -.1, .75)
    n = X.cross(a - b).normalized()
    if n.z < 0: n = -n
    m = (a + b) / 2
    o.beam([m + X * (x0 - .02), m + X * (x1 + .02)], ((a - b).length, .05), 1, up=n)
    o.beam([m + n * .05 + X * (x0 + .03), m + n * .05 + X * (x1 - .03)], ((a - b).length - .08, .06), 0, up=n)
    down = (b - a).normalized()
    for q in (a, b):         # beiradas
        o.beam([q + n * .035 + X * (x0 - .03), q + n * .035 + X * (x1 + .03)], (.13, .035), 5, up=down)
    for k in range(9):       # pedras de gelo
        q = m + n * .08 + X * (x0 + .1 + (x1 - x0 - .2) * k / 8) + down * rnd.choice((-.2, .21))
        o.beam([q - X * .035, q + X * .035], (.07, .05), 0, up=(n + X * rnd.uniform(-.4, .4)).normalized())
    for k, (row, belly) in enumerate(kinds):
        x = x0 + .17 + (x1 - x0 - .34) * k / (len(kinds) - 1)
        fish(o, m + n * .105 + X * x + down * (.02 + .03 * (k % 2)), (down + X * .12).normalized(), n, .62, row, belly)


def cleaning_counter(g, o, rnd, x0, x1, top=.72, c=1.9):
    """Balcao reto onde a peixeira trabalha (Fishmonger, no jogo): tabua de corte, caixote com gelo e bacia. top e c: as medidas
    que ela espera."""
    for k in range(3):
        g.beam([P(x0, .0, .12 + k * .225), P(x1, .0, .12 + k * .225)], (.215, .04), (4, 1, 5)[k], up=Y)
        for x in (x0 + .02, x1 - .02):
            g.beam([P(x, .024, .117 + k * .225), P(x, .46, .117 + k * .225)], (.21, .04), 2, up=X)
    for k in range(3):
        g.beam([P(x0 - .03, .045 + k * .165, top), P(x1 + .03, .045 + k * .165, top)], (.16, .045), (5, 0, 2)[k], up=Z)
    z = top + .022
    g.beam([P(c - .4, .33, z), P(c + .1, .33, z)], (.24, .03), 3, up=Z)
    q = P(c + .38, .31, z)
    crate(g, q, .34, .26, .1)
    for k in range(8):
        a = q + P(rnd.uniform(-.12, .12), rnd.uniform(-.08, .08), .05 + .003 * k)
        o.beam([a - X * .025, a + X * .025], (.05, .045), 0, up=(Z + X * rnd.uniform(-.5, .5)).normalized())
    for k, row in enumerate((4, 1)):
        fish(o, q + P(0, -.05 + .1 * k, .115), X, Z, .36, row, 0, .05)
    q = P(c - .66, .31, z)
    o.tube([q, q + Z * .09], [.13, .16], 5, n=12)
    o.tube([q + Z * .065, q + Z * .07], .145, 0, n=12)


def scale(o, top, drop):
    """Balanca de mostrador pendurada: o prato embaixo e o ponteiro vermelho."""
    chain(o, [top, top - Z * drop])
    c = top - Z * (drop + .13)
    o.tube([c + Y * .035, c - Y * .035], .14, 3, n=14)
    o.tube([c - Y * .034, c - Y * .042], .118, 0, n=14)
    o.beam([c - Y * .048, c - Y * .048 + P(.05, 0, .08)], (.016, .008), 4, up=Y)
    o.tube([c - Z * .13, c - Z * .2], .012, 2, n=5)
    p = c - Z * .44
    for a in (.5, 2.6, 4.7):
        o.tube([c - Z * .2, p + P(math.cos(a) * .17, math.sin(a) * .17, .03)], .006, 2, n=4)
    o.tube([p, p + Z * .035], [.12, .18], 1, n=12)
    return p + Z * .035


def slate(g, o, c, f, w=.5, h=.62):
    """Lousa dos precos num cavalete: c no chao, virada para f."""
    s = Z.cross(f).normalized()
    lean = (Z - f * .22).normalized()
    n = s.cross(lean).normalized()
    if n.dot(f) < 0: n = -n
    for k in (-1, 1):
        g.beam([c + s * k * w * .42 + f * .1, c + s * k * w * .42 + f * .1 + lean * (h + .3)], (.05, .045), 3, up=n)
        g.beam([c + s * k * w * .3 - f * .3, c + s * k * w * .3 - f * .07 + Z * (h + .16)], (.045, .04), 3, up=n)
    m = c + f * .1 + lean * (.24 + h / 2) + n * .035
    o.beam([m - lean * h / 2, m + lean * h / 2], (w, .03), 2, up=n)
    for k in (-1, 1):
        o.beam([m + s * k * w / 2 - lean * (h / 2 + .02), m + s * k * w / 2 + lean * (h / 2 + .02)], (.05, .05), 3, up=n)
        o.beam([m + lean * k * h / 2 - s * (w / 2 - .02), m + lean * k * h / 2 + s * (w / 2 - .02)], (.05, .045), 3, up=n)
    prices(o, m + n * .018, s, lean, n, w, h)


def prices(o, m, s, up, n, w, h):
    """Na lousa: tres linhas de giz, cada uma com um peixinho e o preco."""
    for k, row in enumerate((4, 5, 1)):
        q = m + up * h * (.29 - .28 * k)
        fish(o, q - s * w * .2, s, n, w * .5, row, 0, .02)
        for i in range(2 + (k == 1)):
            o.beam([q + s * w * (.15 + .1 * i) - up * h * .06, q + s * w * (.15 + .1 * i) + up * h * .06], (w * .05, .006), 0, up=n)


def lorraine_things(g, o, rnd):
    G = -.45
    awning(o)
    fish_counter(g, o, rnd, -2.5, -1.06, ((1, 0), (4, 0), (1, 0), (5, 0), (1, 0)))
    cleaning_counter(g, o, rnd, 1.06, 2.5)
    scale(o, P(-1.25, .52, FLOOR2 - .19), .3)
    for k in range(3):
        hung_fish(o, P(-2.2 + .32 * k, .62, FLOOR2 - .19), 1.0, (1, 5, 1)[k], X)
    lantern(o, P(0, .78, FLOOR2 - .19), .06)
    # a placa: peixe branco na tabua ocre, em cima do toldo
    c = P(0, YU - .088, FLOOR2 + .34)
    o.beam([c - X * .78, c + X * .78], (.44, .05), 3, up=Y)
    for s in (-1, 1):
        o.beam([c + Z * s * .23 - X * .82, c + Z * s * .23 + X * .82], (.05, .07), 2, up=Y)
        o.beam([c + X * s * .8 - Z * .21, c + X * s * .8 + Z * .21], (.05, .062), 2, up=Y)
    fish(o, c + P(.05, -.04, 0), X, -Y, 1.2, 0, 0, .04)
    # lousa dos precos, caixotes de peixe e barril de salmoura
    slate(g, o, P(-1.5, -1.0, G), (-Y + X * .25).normalized())
    for k, (p, turn) in enumerate(((P(W + .55, .75, G), 0), (P(W + .53, .78, G + .31), .05))):
        crate(g, p, .62, .46, .3)
        if k:
            o.beam([p + P(-.27, 0, .2), p + P(.27, 0, .2)], (.4, .06), 0, up=Z)
            for i in range(3):
                fish(o, p + P(-.18 + .18 * i, .01, .26), (Y * (-1) ** i + X * .1).normalized(), Z, .66, (5, 1, 4)[i])
    barrel(g, P(W + .5, 1.45, G), .27, .72, full=o)


def herb_box(o, rnd, mid, along_, n, half, z):
    """Floreira de temperos: caixa de tabua com tufos verdes e uma ou outra flor."""
    c = mid + n * .17 + Z * z
    o.beam([c - along_ * (half + .08), c + along_ * (half + .08)], (.2, .16), 3, up=Z)
    o.beam([c - along_ * (half + .06) + Z * .085, c + along_ * (half + .06) + Z * .085], (.16, .02), 2, up=Z)
    for s in (-1, 1):
        b = mid + along_ * s * (half - .05)
        o.beam([b + n * .065 + Z * (z - .3), b + n * .2 + Z * (z - .085)], (.04, .04), 3, up=along_)
    for i, (kind, size) in enumerate((("folhagem", .27), ("muda_0", 1.0), ("folhagem", .22), ("flores_%d" % rnd.randrange(5), .5), ("folhagem", .27))):
        sprout(c + along_ * (half * .85 * (i / 2 - 1)) + Z * .097, kind, size)
    for k in range(3):
        hang(o, rnd, c + along_ * rnd.uniform(-half, half) + n * .09 + Z * .07, rnd.uniform(.14, .28), along_)


def lorraine_dress(o, rnd):
    for x, h, z0, z1 in WIN_UP:
        herb_box(o, rnd, P(x, YU, 0), X, -Y, h, z0 - .27)
    pot(o, rnd, P(W - .35, Y0 - .32, 0), .3, "folhagem")
    pot(o, rnd, P(-W + .35, Y0 - .32, 0), .26)


def lorraine_inside(rnd):
    """A loja: balcao com gelo e balanca, lousa dos precos e potes na parede; do outro lado a cozinha dela e a escada."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela", "pedra")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(2.5, .36)], .62, 1.6)
    stair_up(m, rnd)
    # balcao virado para a porta e para a sala: tabuas de pe, tampo grosso
    x, y0, y1 = -1.6, 1.05, 3.15
    n = 9
    for k in range(n):
        y = y0 + (y1 - y0) * (k + .5) / n
        fu.beam([P(x + .3, y, 0), P(x + .3, y, .86)], ((y1 - y0) / n - .006, .05), (1, 4, 5)[k % 3], up=X)
    for y in (y0 + .02, y1 - .02):
        for k in range(3):
            fu.beam([P(x - .28 + .2 * k + .08, y, 0), P(x - .28 + .2 * k + .08, y, .855)], (.194, .05), 4, up=Y)
    fu.beam([P(x, y0 - .06, .89), P(x, y1 + .06, .89)], (.76, .07), 3, up=Z)
    c = P(x, 1.72, .925)     # bandeja de gelo
    cl.beam([c - Y * .56 + Z * .03, c + Y * .56 + Z * .03], (.62, .06), 5, up=Z)
    cl.beam([c - Y * .52 + Z * .065, c + Y * .52 + Z * .065], (.54, .05), 0, up=Z)
    for k, row in enumerate((4, 1, 3, 5)):
        fish(cl, c + P(0, -.39 + .26 * k, .115), (X + Y * .12).normalized(), Z, .74, row)
    b = P(x - .05, 2.78, .925)     # balanca de dois pratos
    cl.beam([b + X * -.12 + Z * .02, b + X * .12 + Z * .02], (.2, .04), 2, up=Z)
    cl.tube([b + Z * .03, b + Z * .42], [.03, .018], 3, n=8)
    cl.beam([b + P(0, -.24, .38), b + P(0, .24, .38)], (.03, .03), 3, up=Z)
    for s in (-1, 1):
        p = b + P(0, s * .23, .12)
        for a in (0, 2.09, 4.19):
            cl.tube([b + P(0, s * .23, .37), p + P(math.cos(a) * .1, math.sin(a) * .1, .02)], .005, 2, n=4)
        cl.tube([p, p + Z * .025], [.07, .115], 3, n=12)
    # atras do balcao: lousa e prateleiras de potes
    c = P(-RW + .03, 2.35, 1.72)
    fu.beam([c - Y * .56, c + Y * .56], (.86, .04), 3, up=X)
    cl.beam([c - Y * .5 + X * .022, c + Y * .5 + X * .022], (.74, .012), 2, up=X)
    prices(cl, c + X * .03, Y, Z, X, .95, .74)
    for z in (.42, .98):
        fu.beam([P(-RW + .16, 1.4, z), P(-RW + .16, 3.3, z)], (.28, .04), 3, up=Z)
        for k in range(6):
            jar(cl, P(-RW + .17, 1.6 + k * .3, z + .02), (5, 3, 6, 4, 0, 3)[(k + (z > .5) * 2) % 6], 1.0)
    for y in (1.42, 3.28):
        fu.beam([P(-RW + .16, y, 0), P(-RW + .16, y, .994)], (.05, .27), 3, up=Y)
    iron_stove(m, P(-RW + .55, 4.3, 0))
    # mesa de duas cadeiras junto da janela da direita, com o almoco
    t = P(2.5, 1.65, 0)
    fu.tube([t + Z * .7, t + Z * .76], .52, 1, n=14)
    fu.tube([t + Z * .06, t + Z * .7], [.09, .07], 3, n=8)
    fu.tube([t, t + Z * .06], [.3, .26], 3, n=10)
    cl.tube([t + Z * .762, t + Z * .785], [.17, .24], 0, n=14)
    fish(cl, t + Z * .81, (X + Y * .3).normalized(), Z, .46, 3)
    cl.tube([t + P(.3, .2, .762), t + P(.3, .2, .87)], .05, 5, n=8)
    chair(fu, t + P(0, -.82, 0), Y)
    chair(fu, t + P(0, .82, 0), -Y)
    # aparador com temperos e panela na parede da direita
    x, y0, y1 = RW - .3, 3.0, 4.3
    fu.beam([P(x, y0, .43), P(x, y1, .43)], (.5, .82), 4, up=Z)
    fu.beam([P(x - .01, y0 - .03, .87), P(x - .01, y1 + .03, .87)], (.56, .06), 1, up=Z)
    for k in range(3):
        y = y0 + (y1 - y0) * (k + .5) / 3
        fu.beam([P(x - .262, y, .1), P(x - .262, y, .76)], (.39, .03), 3, up=X)
        cl.tube([P(x - .275, y + .13, .45), P(x - .31, y + .13, .45)], [.018, .026], 3, n=6)
    for k in range(4):
        jar(cl, P(x + .08, y0 + .16 + k * .2, .9), (6, 4, 3, 6)[k], .9)
    q = P(x - .02, y1 - .3, .9)
    cl.tube([q, q + Z * .17], [.15, .16], 2, n=12)
    cl.tube([q + Z * .17, q + Z * .2, q + Z * .22], [.17, .1, .02], 1, n=12)
    fu.beam([P(RW - .04, y0, 1.72), P(RW - .04, y1, 1.72)], (.1, .05), 3, up=X)      # frigideiras e concha
    for k, r in enumerate((.13, .16, .11)):
        c = P(RW - .085, y0 + .25 + k * .4, 1.36)
        cl.tube([c + X * .02, c - X * .015], [r, r * .9], (2, 3, 2)[k], n=12)
        cl.beam([c + Z * r * .9, c + Z * (.33 + .02 * k)], (.035, .02), 2, up=X)
    # tapete da entrada e um barril de sal
    for k, row in enumerate((5, 0, 5, 0, 5)):
        cl.beam([P(-.6 + k * .3, .55, .006), P(-.6 + k * .3, 1.35, .006)], (.3, .012), row, up=Z)
    barrel(fu, P(-RW + .4, 1.0, 0), .22, .55)
    finish_room("lorraine", m)


def lorraine_upstairs(rnd):
    """O quarto dela: duas janelas para o mercado, mesa das contas, cama, guarda-roupa e o quadro dos peixes."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    wl, fu, cl, li = m["parede"], m["moveis"], m["pano"], m["janela"]
    keep = RW, RD, RH
    w, dep = 3.0, 5.4
    globals().update(RW=w, RD=dep, RH=2.585)
    fr = (-1.35, 1.35)
    inner_wall(wl, rnd, P(-w, 0, 0), P(w, 0, 0), Y, [((w + x - .42) / (2 * w), (w + x + .42) / (2 * w), 1.02, 1.80) for x in fr])
    for x in fr:
        inner_window(cl, li, P(x, 0, 0), X, Y, .42, 1.02, 1.80)
    room_windows(wl, cl, li, rnd, [(-2.1, .36)], 1.7, 1.7, (1.02, 1.80))
    stair_hole(m, rnd, w, dep)
    # mesa das contas na janela da esquerda: livro, moedas, vela
    t = P(-1.35, .38, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .55, sy * .2, 0), t + P(sx * .55, sy * .2, .71)], (.07, .07), 3, up=X)
    fu.beam([t + P(-.64, 0, .74), t + P(.64, 0, .74)], (.54, .06), 1, up=Z)
    fu.beam([t + P(-.52, .2, .62), t + P(.52, .2, .62)], (.16, .04), 4, up=Y)
    for s in (-1, 1):
        cl.beam([t + P(s * .1 - .1, -.12, .785 + .004 * s), t + P(s * .1 - .1, .14, .785 + .004 * s)], (.19, .024), 0, up=(Z + X * .12 * -s).normalized())
    for k, h in enumerate((.05, .09, .03, .07)):
        q = t + P(.24 + .08 * (k % 2), -.08 + .07 * k, .77)
        cl.tube([q, q + Z * h], .032, 3, n=8)
    q = t + P(.5, -.12, .77)
    cl.tube([q, q + Z * .02], .07, 3, n=9)
    cl.tube([q + Z * .02, q + Z * .16], .025, 0, n=7)
    cl.tube([q + Z * .16, q + Z * .19, q + Z * .22], [.012, .018, .003], 3, n=5)
    chair(fu, t + P(0, .62, 0), -Y)
    # comoda com jarro na outra janela
    t = P(1.35, .3, 0)
    fu.beam([t, t + Z * .78], (1.1, .46), 4, up=Y)
    fu.beam([t + P(-.6, .01, .81), t + P(.6, .01, .81)], (.52, .06), 1, up=Z)
    for z in (.2, .57):
        for s in (-1, 1):
            fu.beam([t + P(s * .265 - .24, .24, z), t + P(s * .265 + .24, .24, z)], (.32, .03), 3, up=Y)
            cl.tube([t + P(s * .265, .25, z), t + P(s * .265, .29, z)], [.018, .026], 3, n=6)
    q = t + P(-.25, 0, .84)
    cl.tube([q, q + Z * .02], [.13, .19], 0, n=12)
    cl.tube([q + Z * h for h in (.02, .08, .18, .25)], [.06, .1, .06, .07], 5, n=10)
    # cama de colcha listrada, bau, tapete redondo
    bed(fu, cl, w - 1.35, w - .06, 3.0, 5.2, 0, (4, 0, 5, 0, 4, 0, 5), 2)
    c = P(w - .7, 2.68, 0)
    fu.beam([c, c + Z * .4], (.9, .42), 3, up=Y)
    fu.beam([c + Z * .4, c + Z * .48], (.94, .46), 5, up=Y)
    c = P(.1, 1.95, 0)
    for r, row, h in ((.95, 5, .006), (.75, 0, .01), (.55, 4, .014), (.3, 0, .018)):
        cl.tube([c, c + Z * h], r, row, n=20)
    # guarda-roupa no fundo
    c = P(-.35, dep - .3, 0)
    fu.beam([c + Z * .06, c + Z * 1.85], (1.25, .5), 4, up=Y)
    fu.beam([c + P(-.68, -.01, 1.88), c + P(.68, -.01, 1.88)], (.58, .08), 3, up=Z)
    for s in (-1, 1):
        fu.beam([c + P(s * .3, -.262, .16), c + P(s * .3, -.262, 1.76)], (.54, .03), 1, up=Y)
        cl.tube([c + P(s * .07, -.275, .95), c + P(s * .07, -.31, .95)], [.018, .026], 3, n=6)
    # quadro dos peixes, na parede da esquerda
    c = P(-w + .02, 3.75, 1.5)
    fu.beam([c - Y * .62, c + Y * .62], (.98, .03), 3, up=X)
    cl.beam([c - Y * .56 + X * .02, c + Y * .56 + X * .02], (.86, .012), 0, up=X)
    for k, row in enumerate((4, 5, 3)):
        fish(cl, c + P(.035, 0, .27 - .27 * k), Y * (1 if k % 2 else -1), X, .8, row, 1 if row == 3 else 0, .03)
    finish_room("lorraine_sotao", m)
    globals().update(RW=keep[0], RD=keep[1], RH=keep[2])
