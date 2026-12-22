"""Casa de familia no chao: fundacao de pedra, chamine, corpo e varanda.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


# ------------------------------------------------------------------ casa de familia no chao (cottage)
def stones(st, rnd, a, b, out, z0=-1.0, z1=-.075, course=.23):
    """Fiadas de pedra grossa de a ate b, viradas para out: juntas desencontradas e cada pedra um pouco para fora."""
    if abs(out.x) > .5:  # nas quinas as fiadas dos dois lados se cruzam: as de lado ficam 6 mm mais baixas
        z0, z1 = z0 - .006, z1 - .006
    size = (b - a).length
    d = (b - a).normalized()
    # miolo recuado atras das pedras: sem ele da para ver atraves das juntas
    back = -out * .06 + Z * ((z0 + z1 + .07) / 2)
    st.beam([a + d * .19 + back, b - d * .19 + back], (z1 - z0 - .03, .05), 2, up=out)
    z, k = z0, 0
    while z < z1 - .02:
        h = min(course, z1 - z)
        t = -.18 if k % 2 else 0.0
        while t < size - .02:
            w = rnd.uniform(.32, .55)
            t0, t1 = max(t, 0.0), min(t + w, size)
            if t1 - t0 > .08:
                o = out * rnd.uniform(.0, .02)
                c = Z * (z + h / 2)
                st.beam([a + d * (t0 + .006) + o + c, a + d * (t1 - .006) + o + c], (h - .012, .24), rnd.choice((0, 2, 4, 6)), up=out)
            t += w
        z += h
        k += 1


def foundation(st, rnd):
    """Embasamento de pedra em volta da casa e da varanda, com o vao da escada na frente."""
    e = .16  # passa da quina para fechar o canto
    x, y0, y1 = W + .04, -.04, Y1 + .04
    stones(st, rnd, P(-x - e, y0, 0), P(-.78, y0, 0), -Y)
    stones(st, rnd, P(.78, y0, 0), P(x + e, y0, 0), -Y)
    st.beam([P(-.86, y0 + .085, -.5), P(.86, y0 + .085, -.5)], (.9, .07), 2, up=-Y)  # fecha o vao atras da escada
    stones(st, rnd, P(x, y0 - e, 0), P(x, y1 + e, 0), X)
    stones(st, rnd, P(x + e, y1, 0), P(-x - e, y1, 0), Y)
    stones(st, rnd, P(-x, y1 + e, 0), P(-x, y0 - e, 0), -X)


def front_steps(st, rnd, n=3, run=.32, rise=.11):
    """Degraus de pedra no meio da frente. O chao fica em -.45, um espelho abaixo do ultimo degrau."""
    for i in range(n):
        top = -(i + 1) * rise
        w = 1.68 - .03 * i   # mais larga que o vao do embasamento: as pontas entram nas pedras
        st.beam([P(0, -(i + 1) * run + .004, (top - 1.0) / 2), P(0, -i * run - .004, (top - 1.0) / 2)], (w, top + 1.0), rnd.choice((0, 2, 4)), up=Z)


def porch_floor(fl, rnd):
    y = 0.0
    while y < Y0 + .05:
        w = min(rnd.uniform(.20, .26), Y0 + .06 - y)
        fl.beam([P(-W - .02 - rnd.uniform(0, .03), y + w / 2, -.035), P(W + .02 + rnd.uniform(0, .03), y + w / 2, -.035)], (w - .012, .07), rnd.choice((0, 1, 2, 4)))
        y += w


def sill(g):
    """Baldrame de madeira entre a pedra e a primeira tabua da parede."""
    for a, b, out in ((P(-W - .12, Y0, 0), P(W + .12, Y0, 0), -Y), (P(W, Y0 - .12, 0), P(W, Y1 + .12, 0), X),
                      (P(W + .12, Y1, 0), P(-W - .12, Y1, 0), Y), (P(-W, Y1 + .12, 0), P(-W, Y0 - .12, 0), -X)):
        k = .004 if out.y == 0 else 0.0  # os do lado 4 mm mais baixos: as pontas cruzadas nao ficam no mesmo plano
        g.beam([a + out * .03 - Z * (.03 + k), b + out * .03 - Z * (.03 + k)], (.115, .14), 3, up=out)


def chimney(st, rnd, cx, cy):
    """Chamine de pedra saindo do telhado: fiadas de quatro pedras, trocando o sentido a cada fiada."""
    z, k = roof_z(cx) - .35, 0
    base = z + .02
    while z < RIDGE + .5:
        for s in (-1, 1):
            if k % 2:
                st.beam([P(cx + s * .21, cy - .32, z + .1), P(cx + s * .21, cy + .32, z + .1)], (.22, .188), rnd.choice((0, 2, 4)), up=Z)
                st.beam([P(cx - .1, cy + s * .21, z + .1), P(cx + .1, cy + s * .21, z + .1)], (.22, .188), rnd.choice((0, 2, 4)), up=Z)
            else:
                st.beam([P(cx - .32, cy + s * .21, z + .1), P(cx + .32, cy + s * .21, z + .1)], (.22, .188), rnd.choice((0, 2, 4)), up=Z)
                st.beam([P(cx + s * .21, cy - .1, z + .1), P(cx + s * .21, cy + .1, z + .1)], (.22, .188), rnd.choice((0, 2, 4)), up=Z)
        z += .2
        k += 1
    st.beam([P(cx, cy, base), P(cx, cy, z - .004)], (.46, .46), 2, up=Y)  # miolo: fecha as juntas
    st.beam([P(cx, cy - .38, z + .04), P(cx, cy + .38, z + .04)], (.76, .08), 2, up=Z)  # tampa
    st.tube([P(cx + .1, cy, z + .08), P(cx + .1, cy, z + .3)], [.09, .08], 2, n=8)  # cano de barro


def cottage_body(m, rnd):
    wl, gb, paint, g = m['paredes'], m['oitao'], m['janela'], m['estrutura']
    d0, d1, dz = DOOR
    keep = T.WALL_ROWS, ROWS
    T.WALL_ROWS = PLANKS  # tabua pintada: so a fileira creme de props; sem pintura (Ben), as de madeira
    globals()["ROWS"] = PLANKS
    t = lambda x: (x + W) / (2 * W)
    T.wall(wl, rnd, P(-W, Y0, 0), P(W, Y0, 0), -Y, lambda _: EAVE,
           [(t(d0), t(d1), -1, dz)] + [(t(x - h), t(x + h), z0, z1) for x, h, z0, z1 in WIN_FRONT])
    sw, bw = WIN_SIDE, WIN_BACK
    T.wall(wl, rnd, P(W, Y0, 0), P(W, Y1, 0), X, lambda _: EAVE + .13, [((sw[0] - sw[1] - Y0) / (Y1 - Y0), (sw[0] + sw[1] - Y0) / (Y1 - Y0), sw[2], sw[3])])
    T.wall(wl, rnd, P(-W, Y1, 0), P(-W, Y0, 0), -X, lambda _: EAVE + .13, [((Y1 - sw[0] - sw[1]) / (Y1 - Y0), (Y1 - sw[0] + sw[1]) / (Y1 - Y0), sw[2], sw[3])])
    T.wall(wl, rnd, P(W, Y1, 0), P(-W, Y1, 0), Y, lambda _: EAVE, [((W - bw[0] - bw[1]) / (2 * W), (W - bw[0] + bw[1]) / (2 * W), bw[2], bw[3])])
    k0 = round((EAVE - .13) / .235)
    gable(gb, rnd, Y0, -Y, k0, ATTIC)
    gable(gb, rnd, Y1, Y, k0)
    T.WALL_ROWS, globals()["ROWS"] = keep
    for sx in (-1, 1):
        corner(g, sx, Y0, -1)
        corner(g, sx, Y1, 1)
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    window(paint, P(W, sw[0], 0), -Y, X, sw[1], sw[2], sw[3])
    window(paint, P(-W, sw[0], 0), Y, -X, sw[1], sw[2], sw[3])
    window(paint, P(bw[0], Y1, 0), -X, Y, bw[1], bw[2], bw[3])
    if ATTIC:
        window(paint, P(0, Y0, 0), X, -Y, ATTIC[0], ATTIC[1], ATTIC[2])
        paint.beam([P(0, Y0 + .07, ATTIC[1] - .2), P(0, Y0 + .07, ATTIC[2] + .2)], (2 * ATTIC[0] + .4, .02), 2, up=Y)  # escuro do sotao
    h = EAVE + .1
    dark_inside(paint, Y0 + .07, Y1 - .07, W - .07, h)
    door(paint)


def porch(m, rnd):
    """Varanda: esteios, viga, caibros, telhado de telha proprio encostado na parede e guarda-corpo branco."""
    g, rf, trim, paint = m["estrutura"], m["telhado"], m["beiral"], m["janela"]
    zf, zw = PORCH_Z
    yf = -.3
    under = lambda y: zf + (zw - zf) * (y - yf) / (Y0 - yf)  # face de baixo do telhado da varanda
    posts = [P(-(W - .06), .06, 0), P(-.92, .06, 0), P(.92, .06, 0), P(W - .06, .06, 0)]
    for p in posts:
        g.beam([p + Z * .02, p + Z * (under(.06) - .01)], (.15, .15), 3, up=X)
        g.beam([p + Z * .0, p + Z * .12], (.19, .19), 3, up=X)  # sapata
    g.beam([P(-W - .12, .06, under(.06) - .01), P(W + .12, .06, under(.06) - .01)], (.17, .16), 3, up=Y)
    for x in (-1.7, -.5, .5, 1.7):  # caibros, da viga ate a parede
        g.beam([P(x, -.02, under(-.02) + .03), P(x, Y0 - .07, under(Y0 - .07) + .03)], (.07, .09), 3, up=Z)
    eave = P(0, yf, zf + .14)
    top = P(0, Y0 + .1, under(Y0 + .1) + .14)
    up_slope = (top - eave).normalized()
    nrm = V((0, -abs(up_slope.z), abs(up_slope.y))).normalized()
    span = (-W - .12, W + .12)
    shingles(rf, rnd, eave, up_slope, nrm, (top - eave).length, axis=X, span=span, cross=False)
    for xx in (span[0] - .022, span[1] + .022):
        trim.beam([eave + X * xx + nrm * .07 - up_slope * .065, top + X * xx + nrm * .07 - up_slope * .08], (.22, .05), 0, up=X)
    trim.beam([eave - up_slope * .03 + nrm * .07 + X * span[0], eave - up_slope * .03 + nrm * .07 + X * span[1]], (.05, .22), 0, up=nrm)
    # guarda-corpo branco de balaustres, aberto na escada
    runs = [(P(-W + .06, .06, 0), P(-.92, .06, 0), Y), (P(.92, .06, 0), P(W - .06, .06, 0), Y),
            (P(-W + .06, .06, 0), P(-W + .06, Y0 - .12, 0), X), (P(W - .06, .06, 0), P(W - .06, Y0 - .12, 0), X)]
    for j, (a, b, up) in enumerate(runs):
        d = (b - a).normalized()
        lift = Z * (.006 if j > 1 else 0.0)
        paint.beam([a + Z * .9 + lift, b + Z * .9 + lift + d * (.04 if j > 1 else 0)], (.11, .05), 0, up=Z)
        paint.beam([a + Z * .16 + lift, b + Z * .16 + lift], (.08, .05), 0, up=Z)
        n = int((b - a).length / .16)
        for i in range(1, n):
            q = a.lerp(b, i / n)
            paint.beam([q + Z * .18, q + Z * .88], (.045, .045), 0, up=up)
    paint.beam([P(-W + .06, Y0 - .12, 0), P(-W + .06, Y0 - .12, .92)], (.09, .09), 0, up=X)  # pilarzinho junto da parede
    paint.beam([P(W - .06, Y0 - .12, 0), P(W - .06, Y0 - .12, .92)], (.09, .09), 0, up=X)


def tree_swing(g, o, rnd, base):
    """Arvore de copa fofa (blocos de folha) com um balanco de corda num galho baixo."""
    g.tube([base - Z * 1.2, base, base + P(.06, 0, 1.2), base + P(-.05, .05, 2.3), base + P(0, .12, 3.0)], [.28, .25, .2, .17, .1], 2, n=9)
    br = [base + P(0, -.05, 2.15), base + P(-.05, -.9, 2.42), base + P(-.12, -1.7, 2.55)]
    g.tube(br, [.12, .09, .05], 2, n=7)
    g.tube([base + P(.05, .05, 2.4), base + P(.8, .5, 3.1)], [.1, .05], 2, n=7)
    g.tube([base + P(-.03, .1, 2.6), base + P(-.4, .9, 3.3)], [.09, .04], 2, n=7)
    for c, r in ((P(0, .1, 3.35), 1.05), (P(.85, .5, 3.15), .8), (P(-.4, .95, 3.3), .8), (P(-.15, -1.2, 2.95), .75),
                 (P(.6, -.6, 3.0), .7), (P(.3, .4, 3.95), .75), (P(-.35, -.3, 3.75), .7)):
        q = base + c
        o.tube([q - Z * r * .75, q - Z * r * .45, q, q + Z * r * .45, q + Z * r * .75], [r * .35, r * .85, r, r * .8, r * .3], 6, n=10)
    # balanco: duas cordas do galho ate o assento
    for y in (-1.15, -1.6):
        k = base + P(-.1, y, 2.5 if y > -1.3 else 2.53)
        o.tube([k, P(k.x, k.y, .06)], .012, 7, n=4)
        o.tube([k + Z * .04, k + Z * .02], .05, 7, n=6)  # no da corda no galho
    g.beam([base + P(-.1, -1.08, .04), base + P(-.1, -1.67, .04)], (.24, .04), 3, up=Z)
