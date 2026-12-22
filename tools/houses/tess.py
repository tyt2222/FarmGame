"""Tess Smokewell, da defumacao: casa alta e estreita de pedra bruta, com a chamine grande de um lado, respiro na cumeeira e
um puxadinho aberto do outro, onde os peixes secam.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def ring_course(st, rnd, c, hx, hy, z, h, k):
    """Uma fiada de pedras em volta de um retangulo, trocando a cada fiada quem passa inteiro na quina."""
    rows, z = (0, 2, 4, 6), z + h / 2
    for turn, (u, v, hu, hv) in enumerate(((X, Y, hx, hy), (Y, X, hy, hx))):   # pedras ao longo de v, nas faces +-u
        full = hv if (k + turn) % 2 else hv - .225
        n = max(1, round(2 * full / .48))
        for s in (-1, 1):
            for i in range(n):
                a, b = -full + 2 * full * i / n, -full + 2 * full * (i + 1) / n
                q = c + u * s * (hu - .11 + rnd.uniform(0, .018)) + Z * (z - .003 * turn)
                st.beam([q + v * (a + .005), q + v * (b - .005)], (h - .012, .22), rnd.choice(rows), up=u)


def big_stack(st, rnd):
    """Chamine do defumadouro: larga embaixo, estreitando em degraus ate passar da cumeeira."""
    c = P(-W - .36, STACK, 0)
    z, k, top = -.9, 0, RIDGE + .72
    while z < top:
        hy = max(.37, .7 - max(0, math.ceil((z - 1.0) / .2)) * .085)
        ring_course(st, rnd, c, .42 if hy > .5 else .37, hy, z, .2, k)
        st.beam([c + Z * (z - .02), c + Z * (z + .18)], (.74 if hy > .5 else .64, 2 * hy - .1), 2, up=Y)
        z += .2
        k += 1
    st.beam([c + Z * (z - .03), c + Z * (z + .06)], (.92, .92), 2, up=Y)
    st.beam([c + Z * (z + .055), c + Z * (z + .15)], (.72, .72), 4, up=Y)
    st.tube([c + Z * (z + .14), c + Z * (z + .4)], [.17, .14], 2, n=10)


def tess_body(m, rnd):
    st, paint = m["pedra"], m["janela"]
    d0, d1, dz = DOOR
    rows = (0, 2, 4, 6)
    half = lambda z: min(W, (roof_z(0) - .03 - z) / SLOPE)
    lo, hi = lambda z: -half(z), lambda z: half(z)
    vx, v0, v1 = VENT
    vent = (-vx, vx, v0, v1)
    masonry(st, rnd, P(0, Y0, 0), X, -Y, lo, hi, 9, [(d0, d1, -1, dz), vent] + [(x - h, x + h, z0, z1) for x, h, z0, z1 in WIN_FRONT], rows)
    x, h, z0, z1 = WIN_BACK
    masonry(st, rnd, P(0, Y1, 0), X, Y, lo, hi, 9, [(x - h, x + h, z0, z1), vent], rows)
    window(paint, P(x, Y1, 0), -X, Y, h, z0, z1)
    top = roof_z(W) - .03
    y, h, z0, z1 = WIN_SIDE
    masonry(st, rnd, P(-W, 0, 0), Y, -X, lambda z: Y0, lambda z: Y1, top, [(y - h, y + h, z0, z1)], rows)
    masonry(st, rnd, P(W, 0, 0), Y, X, lambda z: Y0, lambda z: Y1, top, (), rows)
    window(paint, P(-W, y, 0), Y, -X, h, z0, z1)
    for sx in (-1, 1):
        quoins(st, rnd, sx * W, Y0, sx, -1, top - .06)
        quoins(st, rnd, sx * W, Y1, sx, 1, top - .06)
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    # respiros da empena: moldura de madeira e ripas inclinadas por onde a fumaca escapa
    g = m["estrutura"]
    for y, n in ((Y0, -Y), (Y1, Y)):
        c = P(0, y, 0)
        for s in (-1, 1):
            g.beam([c + X * s * (vx + .045) + n * .075 + Z * (v0 - .07), c + X * s * (vx + .045) + n * .075 + Z * (v1 + .07)], (.1, .06), 3, up=n)
        for z in (v0 - .045, v1 + .045):
            g.beam([c - X * (vx + .11) + n * .082 + Z * z, c + X * (vx + .11) + n * .082 + Z * z], (.1, .06), 3, up=n)
        for k in range(4):
            z = v0 + (v1 - v0) * (k + .5) / 4
            g.beam([c - X * (vx - .004) + n * .05 + Z * z, c + X * (vx - .004) + n * .05 + Z * z], (.13, .025), (2, 4)[k % 2], up=(Z + n * .8).normalized())
        paint.beam([c - n * .04 + Z * (v0 - .06), c - n * .04 + Z * (v1 + .06)], (2 * vx + .12, .02), 2, up=n)
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, EAVE)
    door(paint)


def ridge_vent(m):
    """Casinha de ripas em cima da cumeeira, por onde sai a fumaca de dentro."""
    g, rf = m["estrutura"], m["telhado"]
    c = P(0, (Y0 + Y1) / 2, RIDGE)
    hx, hy, z0, z1 = .3, .46, -.42, .74
    g.beam([c + Z * z0, c + Z * (z1 - .01)], (2 * hx - .1, 2 * hy - .1), 2, up=Y)
    for sx in (-1, 1):
        for sy in (-1, 1):
            q = c + P(sx * hx, sy * hy, 0)
            g.beam([q + Z * z0, q + Z * z1], (.1, .1), 3, up=X)
    for k in range(4):
        z = .28 + k * .125
        for s in (-1, 1):
            g.beam([c + P(s * (hx + .01), -hy + .05, z), c + P(s * (hx + .01), hy - .05, z)], (.12, .025), (4, 2)[k % 2], up=(Z + X * s * .8).normalized())
            g.beam([c + P(-hx + .05, s * (hy + .01), z), c + P(hx - .05, s * (hy + .01), z)], (.12, .025), (2, 4)[k % 2], up=(Z + Y * s * .8).normalized())
    ring = lambda a, b, z: [c + P(-a, -b, z), c + P(a, -b, z), c + P(a, b, z), c + P(-a, b, z)]
    rf.loft([ring(.47, .63, .72), ring(.47, .63, .79), ring(.04, .24, 1.1)], ROOF[0])
    rf.tube([c + P(0, -.27, 1.1), c + P(0, .27, 1.1)], .06, ROOF[0], n=8)


def hung_fish(o, top, s, row, d):
    """Peixe defumado pendurado pelo rabo num cordao."""
    o.tube([top, top - Z * .1], .006, 7, n=4)
    dried_fish(o, top - Z * .08, s, row, d)


def logs(g, rnd, c, along_, out, n, layers, length=.46, r=.075):
    """Pilha de lenha encostada: as pontas olham para out."""
    for k in range(layers):
        for i in range(n - k % 2):
            q = c + along_ * ((i - (n - 1) / 2 + .5 * (k % 2)) * r * 2.02) + Z * (r + k * r * 1.76)
            e = rnd.uniform(-.03, .03)
            g.tube([q - out * (length / 2 - e), q + out * (length / 2 + e)], r * rnd.uniform(.93, 1.0), rnd.choice((3, 1, 5, 3)), n=7)


def barrel(g, c, r=.25, h=.66, full=None):
    """Barril de madeira com aros; full: a mesh do liquido, com a salmoura a vista."""
    g.tube([c, c + Z * h * .25, c + Z * h * .5, c + Z * h * .75, c + Z * h], [r * .84, r * .97, r, r * .97, r * .84], 1, n=12)
    for f, k in ((.12, .915), (.36, 1.0), (.64, 1.0), (.88, .915)):
        g.tube([c + Z * (h * f - .022), c + Z * (h * f + .022)], r * k + .012, 3, n=12)
    if full:
        full.tube([c + Z * (h - .01), c + Z * (h + .008)], r * .72, 5, n=12)


def fish_shed(m, rnd):
    """Puxadinho aberto do lado direito: telhado de uma agua por baixo do beiral, travessas com duas fileiras de peixe."""
    g, o, rf, trim = m["estrutura"], m["objetos"], m["telhado"], m["beiral"]
    G = -.45
    x2, y0, y1 = SHED_SIDE
    a, b = P(x2 + .22, 0, 1.44), P(W + .06, 0, 1.93)     # beirada de fora e encosto na parede
    us = (b - a).normalized()
    nrm = V((-us.z, 0, us.x)) if us.x > 0 else V((us.z, 0, -us.x))
    shingles(rf, rnd, a, us, nrm, (b - a).length, axis=Y, span=(y0 - .25, y1 + .25), cross=True)
    trim.beam([a - us * .025 + nrm * .05 + Y * (y0 - .25), a - us * .025 + nrm * .05 + Y * (y1 + .25)], (.05, .2), 0, up=nrm)
    for yy in (y0 - .272, y1 + .272):
        trim.beam([a - us * .05 + nrm * .055 + Y * yy, b + nrm * .055 + Y * yy], (.2, .045), 0, up=Y)
    under = lambda x: a.z + (x - a.x) * us.z / us.x
    for y in (y0, y1):
        g.beam([P(x2, y, G - .4), P(x2, y, under(x2) - .19)], (.14, .14), 3, up=X)
        g.beam([P(x2 - .02, y + (.35 if y == y0 else -.35), under(x2) - .2), P(x2 - .02, y, under(x2) - .58)], (.07, .07), 3, up=X)
        g.beam([P(W + .07, y, 1.16), P(x2 + .06, y, 1.16)], (.1, .08), 3, up=Y)       # travessa que segura as varas
    g.beam([P(x2, y0 - .2, under(x2) - .125), P(x2, y1 + .2, under(x2) - .125)], (.15, .15), 3, up=Z)
    for k in range(4):
        y = y0 + .12 + (y1 - y0 - .24) * k / 3
        g.beam([P(W + .08, y, under(W + .08) - .092), P(x2 + .16, y, under(x2 + .16) - .092)], (.07, .08), 3, up=Y)
    for i, x in enumerate((W + .72, W + 1.32)):
        g.tube([P(x, y0 - .12, 1.235), P(x, y1 + .12, 1.235)], .026, 1, n=6)
        n = 8
        for k in range(n):
            hung_fish(o, P(x, y0 + .2 + (y1 - y0 - .4) * (k + .35 * i) / (n - .65), 1.23), rnd.uniform(1.15, 1.35), (3, 1, 3, 4)[(k + i) % 4], X)


def tess_things(g, o, rnd):
    G = -.45
    x2, y0, y1 = SHED_SIDE
    logs(g, rnd, P(W + .36, (y0 + y1) / 2 + .55, G), Y, X, 9, 4, .42)
    barrel(g, P(x2 - .32, y0 + .5, G), full=o)
    # varal de ganchos ao lado da porta, com a lenha embaixo
    g.beam([P(-1.8, Y0 - .075, 1.72), P(-.82, Y0 - .075, 1.72)], (.1, .05), 3, up=-Y)
    for k in range(4):
        hung_fish(o, P(-1.68 + k * .245, Y0 - .13, 1.72), 1.15, (3, 1, 4, 3)[k], -Y)
        g.tube([P(-1.68 + k * .245, Y0 - .09, 1.73), P(-1.68 + k * .245, Y0 - .15, 1.735)], .013, 2, n=5)
    logs(g, rnd, P(-1.32, Y0 - .33, 0), X, -Y, 6, 3, .4, .072)
    # machado no cepo, do lado da chamine
    c = P(-W - .75, 1.55, G)
    g.tube([c - Z * .1, c + Z * .38], [.22, .2], 3, n=9)
    g.tube([c + P(.02, 0, .44), c + P(.36, -.26, .78)], .02, 1, n=6)
    o.beam([c + P(-.03, .02, .33), c + P(.05, -.04, .52)], (.13, .04), 1, up=P(.6, .8, 0))
    b = P(1.3, Y0 - .26, 0)     # banco embaixo da janela
    for sx in (-1, 1):
        g.beam([b + P(sx * .36, 0, 0), b + P(sx * .36, 0, .4)], (.07, .24), 3, up=Y)
    g.beam([b + P(-.48, 0, .425), b + P(.48, 0, .425)], (.3, .05), 1, up=Z)


def tess_dress(o, rnd):
    x, h, z0, z1 = WIN_FRONT[0]
    flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)
    pot(o, rnd, P(1.68, .36, 0), plant="folhas")


def smoke_hearth(m, rnd, fy):
    """O defumadouro por dentro: bancada de pedra com brasa, pilares, coifa ate o teto e os peixes nas varas sobre a fumaca."""
    st, fu, cl = m["pedra"], m["moveis"], m["pano"]
    x0, w, d = -RW, 1.16, .98
    for k in range(2):           # bancada
        n = 4 - k
        for i in range(n):
            a, b = -w + 2 * w * i / n, -w + 2 * w * (i + 1) / n
            st.beam([P(x0 + d / 2 + .01 * k, fy + a + .006, .1 + k * .2), P(x0 + d / 2 + .01 * k, fy + b - .006, .1 + k * .2)], (.19, d + .02 * k), rnd.choice((0, 2, 4)), up=X)
    for s in (-1, 1):            # pilares
        for k in range(6):
            e = .02 * (k % 2)
            q = P(x0 + d / 2 - .02 + e / 2, fy + s * (w - .16), .4 + k * .215)
            st.beam([q + Z * .006, q + Z * .209], (d - .06 + e, .3 + e), rnd.choice((0, 2, 4, 6)), up=Y)
    cl.beam([P(x0 + .02, fy, 1.05), P(x0 + .06, fy, 1.05)], (2 * w - .6, 1.32), 2, up=Z)   # fundo de fuligem
    fu.beam([P(x0 + d / 2 + .02, fy - w - .06, 1.765), P(x0 + d / 2 + .02, fy + w + .06, 1.765)], (d + .06, .15), 3, up=Z)
    steps = 4                    # coifa em degraus ate o teto
    h = (RH - 1.84) / steps
    for k in range(steps):
        ww, dd = w - .06 - k * .13, d - .06 - k * .1
        n = 3 if k < 2 else 2
        for i in range(n):
            a, b = -ww + 2 * ww * i / n, -ww + 2 * ww * (i + 1) / n
            st.beam([P(x0 + dd / 2, fy + a + .005, 1.845 + h * (k + .5)), P(x0 + dd / 2, fy + b - .005, 1.845 + h * (k + .5))], (dd, h - .008), rnd.choice((0, 2, 4, 6)), up=Z)
    for i, x in enumerate((x0 + .36, x0 + .7)):      # varas e peixes
        fu.tube([P(x, fy - w + .28, 1.6), P(x, fy + w - .28, 1.6)], .018, 1, n=6)
        for k in range(5):
            hung_fish(cl, P(x, fy - .62 + k * .29 + .08 * i, 1.6), 1.15, (3, 4, 3, 1)[(k + 2 * i) % 4], X)
    for k in range(7):           # brasa: lenha em cruz e chamas baixas
        a = k * .9
        q = P(x0 + .52, fy + (k - 3) * .19, .44)
        fu.tube([q + P(-.2 * math.cos(a) - .06, -.12 * math.sin(a), 0), q + P(.2 * math.cos(a) + .06, .12 * math.sin(a), .03)], .042, 3, n=6)
    for dy, dx, hh, row in ((-.45, .06, .2, 4), (-.22, .0, .3, 3), (.02, .07, .24, 4), (.26, .0, .32, 3), (.46, .06, .19, 4)):
        q = P(x0 + .5 + dx, fy + dy, .45)
        cl.tube([q, q + Z * hh * .35, q + Z * hh * .7, q + Z * hh], [.05, .07, .04, .006], row, n=6)


def tess_inside(rnd):
    """Dentro da Tess: o defumadouro na parede da esquerda, bancada de limpar peixe, barris de salmoura, prateleiras e cama."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela", "pedra")}
    fu, cl = m["moveis"], m["pano"]
    room(m, rnd, [(.35, .38)], .95, 1.5)
    smoke_hearth(m, rnd, 3.0)
    logs(fu, rnd, P(-RW + .32, 4.78, 0), Y, X, 6, 4, .5, .078)
    # bancada de limpar peixe no meio
    t = P(.1, 2.55, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .3, sy * .72, 0), t + P(sx * .3, sy * .72, .74)], (.09, .09), 3, up=X)
        fu.beam([t + P(sx * .3, -.72, .2), t + P(sx * .3, .72, .2)], (.07, .05), 3, up=X)
    for k in range(4):
        fu.beam([t + P(-.3 + .2 * k, -.92, .765), t + P(-.3 + .2 * k, .92, .765)], (.192, .055), (1, 4, 0, 5)[k], up=Z)
    top = t + Z * .795
    fu.beam([top + P(-.02, -.42, .015), top + P(-.02, .12, .015)], (.42, .034), 1, up=Z)       # tabua de corte
    for k, (dx, row) in enumerate(((-.12, 1), (.08, 3))):
        q = top + P(dx, .08, .046)
        cl.beam([q, q - Y * .08, q - Y * .14, q - Y * .27, q - Y * .4, q - Y * .46], [(.13, .02), (.07, .02), (.04, .03), (.15, .045), (.11, .045), (.03, .02)], row, up=Z)
    q = top + P(.24, -.3, .02)                                                                 # faca
    cl.beam([q, q + Y * .2], (.035, .012), 0, up=Z)
    fu.beam([q - Y * .12, q + Y * .01], (.03, .028), 3, up=Z)
    b = top + P(.0, .55, 0)                                                                    # tigela de sal
    fu.tube([b, b + Z * .03, b + Z * .11], [.08, .13, .17], 3, n=12)
    cl.tube([b + Z * .1, b + Z * .13, b + Z * .17], [.15, .1, .02], 0, n=10)
    stool(fu, P(.85, 2.3, 0))
    # barris de salmoura e caixote de peixe prontos, no canto da frente
    barrel(fu, P(RW - .42, .42, 0), .29, .78, full=cl)
    barrel(fu, P(RW - 1.08, .4, 0), .25, .66)
    # prateleiras na parede do fundo: potes e macos de peixe amarrado
    for i, z in enumerate((1.25, 1.68)):
        fu.beam([P(-2.05, RD - .14, z), P(-.4, RD - .14, z)], (.26, .035), 1, up=Z)
        for x in (-1.95, -.5):
            fu.beam([P(x, RD - .03, z - .17), P(x, RD - .22, z - .02)], (.035, .035), 3, up=X)
        for k in range(7):
            q = P(-1.88 + k * .22, RD - .14, z + .018)
            if (k + i) % 3 == 2:
                cl.beam([q + Z * .045 - X * .09, q + Z * .045 + X * .09], (.18, .08), 3, up=Z)
                cl.beam([q + Z * .046 - X * .015, q + Z * .046 + X * .015], (.19, .09), 7, up=Z)
            else:
                jar(cl, q, (3, 4, 6, 5)[(k + 2 * i) % 4], 1.25)
    # cama e bau no canto do fundo, a direita; tapete redondo
    bed(fu, cl, RW - 1.3, RW - .06, RD - 2.05, RD - .06, 0, (3, 0, 3, 0, 3))
    ch = P(RW - .68, RD - 2.38, 0)
    fu.beam([ch, ch + Z * .4], (.84, .42), 3, up=Y)
    fu.beam([ch + Z * .4, ch + Z * .48], (.88, .46), 5, up=Y)
    c = P(-1.45, 3.0, 0)
    for r, row, h in ((.78, 3, .006), (.58, 0, .01), (.38, 3, .014)):
        cl.tube([c, c + Z * h], r, row, n=20)
    # avental e panos nos ganchos, ao lado da porta
    fu.beam([P(-1.75, .035, 1.62), P(-.85, .035, 1.62)], (.09, .04), 3, up=Y)
    for x, row, w, h in ((-1.55, 3, .34, .72), (-1.1, 0, .24, .46)):
        cl.beam([P(x, .075, 1.62), P(x, .085, 1.62 - h * .3), P(x, .08, 1.62 - h)], [(w * .45, .02), (w, .03), (w * 1.08, .03)], row, up=Y)
    finish_room("tess", m)
