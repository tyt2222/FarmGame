"""Gera game/assets/town.glb: os predios da vila. Por enquanto, o estaleiro.
Uso: blender -b --factory-startup -P tools/build_town.py

Origem no meio da frente do piso, na altura do piso; o mar fica em -Y (vira +Z no Godot).
Tudo com o material das pedras (shore.gdshader), cada parte com o seu tom: estaleiro (estrutura), _paredes, _oitao, _piso,
_objetos, _casco, _rampa e _placa em driftwood.png; _telhado, _beiral, _janela e _placa_texto em props.png.
estaleiro_porta tem a origem na dobradica. O barco grande na areia (barco_obra, barco_calcos) tem a origem no chao, embaixo do
meio da quilha, com a proa para o mar; martelo tem a origem no punho e o cabo em +Y.
"""
import math, os, random, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S
import build_menu as M

W, D = 2.8, 6.4                  # meia largura e fundo do galpao
EAVE, RIDGE = 2.35, 3.95         # altura do beiral e da cumeeira, a partir do piso
DOOR = (3.7, 4.7, 2.0)           # porta do lado +X: de y a y, altura
BACK = (-1.5, .6, 1.05, 1.8)     # janela do fundo: meio em x, meia largura, de z a z
SLOPE = (RIDGE - EAVE) / W
P = lambda x, y, z: V((x, y, z))
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
WALL_ROWS = (2, 4, 5, 0, 4, 2)


def split(t0, t1, rnd, long=2.2):
    """Corta um trecho em tabuas de comprimentos diferentes, com as emendas desencontradas."""
    out, t = [], t0
    while t1 - t > .05:
        n = min(t1, t + rnd.uniform(.55, 1.0) * long)
        if t1 - n < .4: n = t1
        out.append((t, n))
        t = n
    return out


def wall(g, rnd, a, b, n, top, holes=()):
    """Tabuas deitadas de a ate b (pontos no chao), viradas para n. top(t) = altura do topo em cada ponto."""
    size = (a - b).length
    k = 0
    while True:
        z = .13 + k * .235
        depth = .03 + .004 * (k % 2)  # fileiras alternam 4 mm: sobrepoem 1,5 cm sem face no mesmo plano (nem fresta)
        k += 1
        if z > RIDGE: break
        cuts = [(0.0, 1.0)]
        for t0, t1, z0, z1 in holes:  # abre a porta e a janela
            if z0 - .1 < z < z1 + .1:
                cuts = [c for p in cuts for c in ((p[0], min(p[1], t0)), (max(p[0], t1), p[1])) if c[1] - c[0] > .01]
        for c0, c1 in cuts:
            # so ate onde o oitao deixa
            ok = [t / 60 for t in range(61) if c0 <= t / 60 <= c1 and top(t / 60) > z + .11]
            if not ok: continue
            trim_end = .006 * (k % 2)  # fileiras impares recuam a ponta: as pontas sobrepostas nao ficam no mesmo plano
            for t0, t1 in split(min(ok) * size + trim_end, max(ok) * size - trim_end, rnd):
                g.beam([a.lerp(b, t0 / size) + Z * z + n * depth, a.lerp(b, t1 / size) + Z * z + n * depth], (.25, .05),
                       rnd.choice(WALL_ROWS), up=n)


def roof_z(x):
    """Altura da face de baixo do telhado em x."""
    return RIDGE + .13 - SLOPE * abs(x)


def panel(g, end0, end1, n, h, row):
    """Tabua com as pontas cortadas como for preciso: cada ponta e um par de cantos (de um lado, do outro)."""
    ring = lambda e: [e[0] - n * h / 2, e[0] + n * h / 2, e[1] + n * h / 2, e[1] - n * h / 2]
    g.loft([ring(end0), ring(end1)], row)


def gable(g, rnd, y, n, k0):
    """Oitao: tabuas deitadas com as pontas no corte do telhado, continuando as fileiras da parede."""
    k = k0
    while True:
        zb, zt = .13 + k * .235 - .125, .13 + k * .235 + .125
        depth = .03 + .004 * (k % 2)  # como na parede: continua a alternancia das fileiras
        k += 1
        xb, xt = min(W, (roof_z(0) - zb) / SLOPE), max(0.0, min(W, (roof_z(0) - zt) / SLOPE))
        if xb < .08: break
        p = lambda x, z: P(x, y, z) + n * depth
        if k % 2:  # recua o corte das pontas na fileira impar (as pontas vizinhas nao ficam no mesmo plano)
            xb, xt = xb - .008, max(0.0, xt - .008)
        panel(g, (p(-xt, zt - .003), p(-xb, zb + .003)), (p(xt, zt - .003), p(xb, zb + .003)), n, .05, rnd.choice(WALL_ROWS))


def window(paint, mid, along, n, half, z0, z1):
    """Moldura branca, peitoril e venezianas verdes abertas."""
    out = lambda d: mid + n * d
    for s in (-1, 1):
        paint.beam([out(.085) + along * s * (half + .05) + Z * (z0 - .094), out(.085) + along * s * (half + .05) + Z * (z1 + .094)], (.10, .05), 0, up=n)  # pontas por dentro das travessas
    for z in (z0 - .05, z1 + .05):
        paint.beam([out(.095) + along * -(half + .11) + Z * z, out(.095) + along * (half + .11) + Z * z], (.10, .05), 0, up=n)  # na frente das laterais e 1 cm alem delas
    paint.beam([out(.05) - along * half + Z * (z0 - .09), out(.05) + along * half + Z * (z0 - .09)], (.06, .14), 0, up=Z)
    zc = (z0 + z1) / 2
    for s in (-1, 1):
        hinge = out(.10) + along * s * (half + .1)
        swing = (along * s * math.cos(1.1) + n * math.sin(1.1)).normalized()
        side = swing.cross(Z) * s
        for k in range(3):
            a = hinge + swing * (.07 + k * .19)
            paint.beam([a + Z * (z0 - .02), a + Z * (z1 + .02)], (.18, .04), 6, up=side)
        paint.beam([hinge + swing * .02 + Z * zc + side * .03, hinge + swing * .58 + Z * zc + side * .03], (.07, .04), 6, up=side)


def shed(g, m, rnd):
    wl, gb, fl, paint, roof, trim, ramp = m['paredes'], m['oitao'], m['piso'], m['janela'], m['telhado'], m['beiral'], m['rampa']
    # estacas, vigas e piso
    for x in (-2.6, 0, 2.6):
        for y in (.15, 3.2, 6.25):
            ramp.tube([P(x, y, -3.2), P(x, y, -.05)], [.135, .12], (3, 6, 1)[int(x + y) % 3], n=7)
    for x in (-2.4, -.8, .8, 2.4):
        g.beam([P(x, 0, -.15), P(x, D, -.15)], (.12, .16), 3)
    for y in (.15, 3.2, 6.25):
        g.beam([P(-W, y, -.27), P(W, y, -.27)], (.14, .12), 3)
    y = 0.0
    while y < D - .01:
        w = min(rnd.uniform(.22, .28), D - y)
        fl.beam([P(-W - rnd.uniform(0, .05), y + w / 2, -.035), P(W + rnd.uniform(0, .05), y + w / 2, -.035)], (w - .012, .07), rnd.choice((0, 1, 2, 4)))
        y += w
    # esqueleto
    for x in (-W + .08, W - .08):
        for y in (.08, 3.2, D - .08):
            g.beam([P(x, y, 0), P(x, y, EAVE)], (.16, .16), 3, up=X)  # mais fino que as vigas: nada de face no mesmo plano
        g.beam([P(x, -.05, EAVE - .08), P(x, D + .05, EAVE - .08)], (.17, .17), 3, up=X)
    g.beam([P(-W, .08, EAVE - .08), P(W, .08, EAVE - .08)], (.17, .19), 3, up=Y)
    for s in (-1, 1):  # maos-francesas da boca do galpao
        g.beam([P(s * (W - .1), .08, EAVE - .75), P(s * (W - .75), .08, EAVE - .12)], (.10, .10), 1, up=Y)
    # paredes
    d0, d1, dz = DOOR
    wall(wl, rnd, P(W, 0, 0), P(W, D, 0), X, lambda t: EAVE, [(d0 / D, d1 / D, -1, dz)])
    wall(wl, rnd, P(-W, D, 0), P(-W, 0, 0), -X, lambda t: EAVE)
    bx, bw, bz0, bz1 = BACK
    wall(wl, rnd, P(-W, D, 0), P(W, D, 0), Y, lambda t: EAVE, [((bx - bw + W) / (2 * W), (bx + bw + W) / (2 * W), bz0, bz1)])
    gable(gb, rnd, D, Y, round((EAVE - .13) / .235))
    for sx in (-1, 1):  # mata-juntas nas quinas do fundo: as tabuas das duas paredes param na quina e deixariam um vao
        g.beam([P(sx * (W + .07), D + .0075, -.02), P(sx * (W + .07), D + .0075, EAVE)], (.155, .03), 3, up=X)
        g.beam([P(sx * (W - .0075), D + .07, -.02), P(sx * (W - .0075), D + .07, EAVE)], (.125, .03), 3, up=Y)
    x, i = -W + .12, 0  # oitao da frente: tabuas em pe, sobrepostas como as da parede
    while x < W - .1:
        a, b = x - .125, x + .125
        f = -.03 - .004 * (i % 2)
        if roof_z(a if abs(a) < abs(b) else b) - EAVE > .12:
            e0, e1 = EAVE + .02 + .006 * (i % 2), .003 + .008 * (i % 2)
            panel(gb, (P(b, f, e0), P(a, f, e0)), (P(b, f, roof_z(b) - e1), P(a, f, roof_z(a) - e1)), -Y, .05, rnd.choice(WALL_ROWS))
        x += .24
        i += 1
    # patamar rente a areia (a porta e uma malha a parte, ver door())
    g.beam([P(W + .55, d0 - .2, -.05), P(W + .55, d1 + .2, -.05)], (1.0, .07), 1, up=Z)
    for y in (d0 - .1, d1 + .1):
        m['rampa'].tube([P(W + 1.0, y, -.05), P(W + 1.0, y, -2.5)], .07, 3, n=6)

    # telhado: fileiras de tabuas azuis, de baixo para cima, cada uma montando na de baixo
    over = .45
    for s in (-1, 1):
        eave = P(s * (W + over), 0, EAVE + .14 - over * (RIDGE - EAVE) / W)
        ridge = P(0, 0, RIDGE + .14)
        up_slope = (ridge - eave).normalized()
        nrm = V((s * -up_slope.z, 0, abs(up_slope.x))).normalized() if s < 0 else V((up_slope.z, 0, abs(up_slope.x))).normalized()
        nrm = V((s * abs(nrm.x), 0, nrm.z))
        length = (ridge - eave).length
        k = 0
        while True:
            c = .15 + k * .26
            if c > length - .08: break
            p = eave + up_slope * c + nrm * .025
            for y0, y1 in split(-.66, D + .66, rnd, 2.6):
                row = 1 if rnd.random() < .08 else 5  # tinta azul desbotada, com um remendo aqui e ali
                roof.beam([p + Y * (y0 + .006), p + Y * (y1 - .006)], (.30, .045), row, up=(nrm - up_slope * .16).normalized())  # a borda de baixo levanta
            k += 1
        for yy in (-.68, D + .68):  # testeiras brancas: cobrem as pontas das telhas
            off = Y * (.005 * s * (1 if yy < 0 else -1))  # as duas testeiras se cruzam na cumeeira: uma fica 5 mm a frente da outra
            trim.beam([eave + Y * yy + off + nrm * .06 - up_slope * .02, ridge + Y * yy + off + nrm * .06 + up_slope * .04], (.20, .05), 0, up=Y)
        trim.beam([eave - up_slope * .02 + Y * -.66, eave - up_slope * .02 + Y * (D + .66)], (.05, .17), 0, up=nrm)
        cap = ridge + nrm * .072 - up_slope * .09  # cumeeira: uma tabua de cada lado, deitada sobre as telhas
        roof.beam([cap + Y * -.66, cap + Y * (D + .66)], (.26, .045), 1, up=nrm)
    # janelas: a do lado e a do fundo
    window(paint, P(bx, D, 0), X, Y, bw, bz0, bz1)
    for y in (d0 - .06, d1 + .06):  # moldura da porta
        paint.beam([P(W + .095, y, 0), P(W + .095, y, dz + .08)], (.11, .05), 0, up=X)
    paint.beam([P(W + .1, d0 - .12, dz + .06), P(W + .1, d1 + .12, dz + .06)], (.12, .05), 0, up=X)  # 5 mm a frente das laterais
    # braco do lampiao no canto da frente
    g.beam([P(-W - .02, .08, EAVE - .45), P(-W - .72, -.05, EAVE - .40)], (.085, .085), 3)
    g.beam([P(-W - .02, .08, EAVE - .95), P(-W - .52, -.03, EAVE - .47)], (.065, .065), 1)
    return P(-W - .62, -.04, EAVE - .44)


def door(rnd):
    """Porta de tabuas em pe, fechada, com a origem na dobradica: abre girando em Z."""
    g = S.Mesh()
    d0, d1, dz = DOOR
    span = d1 - d0 + .04  # passa um pouco por tras da moldura: sem vao
    for k in range(4):
        y = -(.03 + span * (k + .5) / 4)
        g.beam([P(0, y, .04), P(0, y, dz - .04)], (span / 4 - .008, .05), (2, 5, 2, 5)[k], up=X)  # largura ao longo da parede
    for z in (.4, dz - .4):  # travessas e mao-francesa por dentro
        g.beam([P(-.05, -.06, z), P(-.05, -span + .03, z)], (.13, .04), 6, up=X)
    g.beam([P(-.05, -.10, .45), P(-.05, -span + .07, dz - .45)], (.12, .04), 6, up=X)
    for x in (.06, -.10):  # macanetas dos dois lados
        g.beam([P(x, -span + .12, .92), P(x, -span + .12, 1.10)], (.035, .035), 3, up=X)
        g.beam([P(x * .55, -span + .12, .93), P(x, -span + .12, .93)], (.03, .03), 3, up=Z)
        g.beam([P(x * .55, -span + .12, 1.09), P(x, -span + .12, 1.09)], (.03, .03), 3, up=Z)
    S.mark(B.finish(g, "estaleiro_porta")).location = (W + .03, d1 + .02, 0)


    pass


# ---------------------------------------------------------------- barco grande em obra na areia. Ver Shipyard em shipyard.gd
YARD_L, YARD_B, YARD_D, YARD_K = 5.4, .95, .58, .10   # comprimento, meia boca, pontal e altura da quilha sobre o chao


def yard_half(y):
    """Meia boca em y (proa em -Y, popa de espelho em +Y)."""
    u = (YARD_L / 2 - y) / YARD_L                     # 0 na popa, 1 na proa
    return YARD_B * max(0.0, 1 - u ** 2.6) ** .55 * (.62 + .38 * min(1.0, u / .35) ** .7)


def yard_depth(y):
    u = (YARD_L / 2 - y) / YARD_L
    return YARD_D + .22 * u ** 2.2


def yard_point(y, a):
    """Ponto do casco: a de -1 (borda de bombordo) a 1 (boreste), 0 na quilha."""
    return P(yard_half(y) * a, y, YARD_K + yard_depth(y) * abs(a) ** 1.8)


def yard_boat(rnd):
    h, c = S.Mesh(), S.Mesh()
    y0, y1 = -YARD_L / 2, YARD_L / 2
    k = YARD_K
    # quilha, roda de proa e cadaste
    h.beam([P(0, y1, k + .05), P(0, y0 + .45, k + .05), P(0, y0 + .12, k + .22), P(0, y0 - .02, k + .62), P(0, y0 - .04, k + yard_depth(y0) + .2)], (.13, .16), 3, up=X)
    h.beam([P(0, y1 - .02, k + .02), P(0, y1 - .02, k + yard_depth(y1) + .08)], (.12, .14), 3, up=X)
    # espelho de popa: tabuas deitadas, cada uma da largura do casco na sua altura
    def stern_x(z):  # o casco na popa, por fora do tabuado
        return yard_half(y1) * min(1.0, max(0.0, (z - k) / yard_depth(y1)) ** (1 / 1.8)) + .065
    top = k + yard_depth(y1) + .04
    for i in range(5):
        z0, z1 = k + .02 + i * (top - k - .02) / 5, k + .02 + (i + 1) * (top - k - .02) / 5 - .008
        x0, x1 = stern_x(z0), stern_x(z1)
        rings = [[P(x0, y, z0), P(x1, y, z1), P(-x1, y, z1), P(-x0, y, z0)] for y in (y1 - .01, y1 + .035)]
        h.loft(rings, (4, 0, 4, 2, 4)[i])
    # cavernas
    ys = []
    y = y1 - .2
    while y > y0 + .35:
        h.tube([yard_point(y, a / 6) + Z * .02 for a in range(-6, 7)], .035, 6, n=5)
        ys.append(y)
        y -= .38
    ys.reverse()
    # tabuado: completo embaixo; em cima, so o lado de bombordo e ate o meio (e onde o carpinteiro trabalha)
    bands = [.12 + .125 * j for j in range(8)]
    for s in (-1, 1):
        for j in range(7):
            if j >= 4 and s > 0: continue
            run = [y for y in ys + [y1] if j < 4 or y > (.3 if j == 4 else 1.1)]  # o tabuado vai ate o espelho
            if j >= 4: run = [y for y in ys + [y1] if y > (-.5 if j == 4 else .6)]
            if len(run) < 2: continue
            rings = []
            for y in run:
                a, b = yard_point(y, s * bands[j]), yard_point(y, s * bands[j + 1])
                b = a + (b - a) * (1 + .012 / max((b - a).length, .01))  # encosta na tabua de cima
                n = V(((b - a).z, 0, -(b - a).x)).normalized()                # deitada no casco, sem girar
                if n.dot((a + b) / 2 - P(0, y, YARD_K + yard_depth(y))) < 0: n = -n
                a, b = a + n * .035, b + n * .035                                # por fora das cavernas
                rings.append([b, b + n * .03, a + n * .03, a])
            h.loft(rings, (5, 2, 5, 0, 2, 5, 2)[j])
    for s in (-1, 1):  # sarrafo provisorio segurando as cavernas por cima
        h.beam([yard_point(y, s) + Z * .03 for y in ys], (.06, .04), 1)
    # calcos de madeira empilhados sob a quilha e escoras dos lados (entram no chao)
    for y in (y1 - .55, -.1, y0 + 1.2):
        for i, z in enumerate((k - .07, k - .19, k - .31, k - .55)):
            along = i % 2 == 1
            a, b = (P(0, y - .45, z), P(0, y + .45, z)) if along else (P(-.45, y, z), P(.45, y, z))
            c.beam([a, b], (.18, .12), (3, 1, 6, 3)[i], up=Z)
    for y in (-1.4, .9):
        for s in (-1, 1):
            top = yard_point(y, s * .46) + V((s * .02, 0, -.04))   # no tabuado de baixo, que ja esta pronto dos dois lados
            c.tube([top, P(s * (yard_half(y) + .95), y, -.45)], .05, 1, n=6)
    # na areia: cavalete com tabua, pilha de tabuas, caixa de ferramentas e balde de pregos. Cada um e uma peca, para o
    # jogo assentar no chao dele
    horse, pile, tools, nails = (S.Mesh() for _ in range(4))
    for y in (-.9, .2):
        for e in (-1, 1):
            horse.beam([P(-3.3 + e * .22, y, -.3), P(-3.3, y, .58)], (.06, .06), 3)
    horse.beam([P(-3.3, -1.4, .62), P(-3.25, .9, .62)], (.26, .05), 5, up=Z)
    for i in range(5):
        pile.beam([P(-3.2 + (i % 2) * .03, -2.4, .03 + i * .055), P(-3.15, -.9 - rnd.uniform(0, .3), .03 + i * .055)], (.26, .05), (5, 2, 5, 6, 2)[i], up=Z)
    box = P(-1.75, y1 + .35, 0)
    tools.beam([box + V((0, -.32, .13)), box + V((0, .32, .13))], (.34, .26), 4, up=Z)
    tools.beam([box + V((0, -.30, .40)), box + V((0, .30, .40))], (.04, .04), 3, up=Z)
    for e in (-1, 1):
        tools.beam([box + V((0, e * .28, .25)), box + V((0, e * .28, .42))], (.03, .03), 3, up=Y)
    nails.tube([P(-1.6, y1 - .2, z) for z in (-.02, .10, .20)], [.10, .105, .11], 2, n=8)
    S.mark(B.finish(h, "barco_obra", (c,)))
    S.mark(B.finish(c, "barco_calcos", (h,)))
    for name, g in (("obra_cavalete", horse), ("obra_tabuas", pile), ("obra_caixa", tools), ("obra_balde", nails)):
        S.mark(B.finish(g, name))


def hammer():
    g = S.Mesh()
    g.beam([P(0, -.08, 0), P(0, .40, 0)], (.045, .040), 5, up=Z)                    # cabo
    g.beam([P(0, .40, -.10), P(0, .40, .085)], (.085, .085), 1, up=X)                 # cabeca de ferro
    g.beam([P(0, .40, .085), P(0, .40, .105)], (.07, .07), 2, up=X)                   # face de bater
    S.mark(B.finish(g, "martelo"))


def slipway(g, ramp, rnd):
    """Trilhos de lancar barco: comecam la dentro e descem pela praia ate a agua."""
    slope = .2
    for s in (-1, 1):
        x = s * .55
        ramp.beam([P(x, 5.7, .06), P(x, 0, .06), P(x, -4.5, .06 - slope * 4.5), P(x, -12.0, .06 - slope * 12.0)], (.17, .13), 3)
    y = -.6
    while y > -11.8:
        ramp.beam([P(-.95, y, -.04 - slope * -y), P(.95, y, -.04 - slope * -y)], (.16, .10), rnd.choice((1, 3, 6)), up=Z)
        if int(-y / .9) % 2 == 0:
            for s in (-1, 1):
                ramp.tube([P(s * .55, y, -.10 - slope * -y), P(s * .55, y, -3.4)], .085, 3, n=6)
        y -= .9
    for s in (-1, 1):  # calcos no fim dos trilhos, dentro do galpao
        g.beam([P(s * .55, 5.75, .05), P(s * .55, 5.95, .05)], (.2, .2), 1)


def hull(h, g, rnd):
    """Barco em obra no berco: quilha, roda de proa, cavernas e as primeiras tabuas de um lado."""
    k0, k1, kz = .9, 5.4, .62
    def half(y): return .82 * max(0, 1 - ((y - 3.4) / 2.6) ** 2) ** .6 + .05
    h.beam([P(0, k1, kz), P(0, 2.0, kz), P(0, 1.2, kz + .08), P(0, .85, kz + .45), P(0, .78, kz + 1.0)], (.12, .14), 3, up=X)
    h.beam([P(-.45, k1 + .02, kz + .15), P(.45, k1 + .02, kz + .15)], (.7, .05), 4, up=Y)  # espelho de popa
    ribs = []
    y = 1.5
    while y < 5.3:
        b = half(y)
        pts = [P(b * a, y, kz + .05 + .82 * abs(a) ** 2.0) for a in [i / 6 for i in range(-6, 7)]]
        h.tube(pts, .032, 6, n=5)
        ribs.append((y, b))
        y += .42
    for f in (-.38, -.58, -.78):  # tabuado so de um lado: ainda em obra
        path = [P(b * f, y, kz + .06 + .82 * f * f) + V((-.03, 0, 0)) for y, b in ribs[1:-1]]
        h.beam(path, (.15, .025), (5, 2, 6)[int(-f * 10) % 3], up=V((-1, 0, .7)).normalized())
    for y in (2.0, 4.6):  # berco
        g.beam([P(-.8, y, .12), P(.8, y, .12)], (.16, .14), 3, up=Z)
        for s in (-1, 1):
            g.beam([P(s * .62, y, .12), P(s * .22, y, kz + .1)], (.09, .09), 1)
        g.beam([P(-.14, y, kz - .14), P(.14, y, kz - .14)], (.14, .10), 4, up=Z)


def props(g, paint, rnd):  # g aqui sao os objetos soltos
    # bancada no fundo, com tabua e ferramentas
    for x in (-2.3, -.7):
        for y in (D - .3, D - .75):
            g.beam([P(x, y, 0), P(x, y, .82)], (.09, .09), 3, up=X)
    g.beam([P(-2.42, D - .52, .86), P(-.58, D - .52, .86)], (.62, .07), 5, up=Z)
    g.beam([P(-2.3, D - .52, .30), P(-.7, D - .52, .30)], (.5, .04), 1, up=Z)
    g.beam([P(-2.0, D - .45, .92), P(-1.6, D - .58, .92)], (.06, .04), 3, up=Z)   # malho
    paint.beam([P(-1.9, D - .52, .90), P(-1.9, D - .52, 1.00)], (.07, .14), 2, up=Y)
    g.beam([P(-1.2, D - .40, .91), P(-.8, D - .40, .91)], (.10, .03), 6, up=Z)   # plaina
    # tabuas empilhadas e barril
    for k in range(6):
        g.beam([P(2.42 + (k % 2) * .02, .5, .05 + k * .06), P(2.42 + (k % 2) * .02, 2.7 + rnd.uniform(-.2, .1), .05 + k * .06)], (.28, .055), rnd.choice((5, 6, 4)), up=Z)
    c = P(2.30, 6.0, 0)  # barril no canto
    g.tube([c + Z * z for z in (0, .18, .40, .62, .80)], [.25, .29, .30, .29, .25], 2, n=10)
    for z in (.10, .70):
        paint.tube([c + Z * z + V((math.cos(a) * .285, math.sin(a) * .285, 0)) for a in [2 * math.pi * i / 10 for i in range(10)]], .02, 2, n=4, closed=True)
    # remos encostados na parede da janela
    for k in range(2):
        foot = P(-W + .45, 3.4 + k * .32, .02)
        tip = P(-W + .14, 3.7 + k * .32, 2.05)
        g.tube([foot, tip], .028, 6, n=5)
        d = (tip - foot).normalized()
        g.beam([tip - d * .58, tip - d * .05], [(.06, .025), (.13, .02)], 5, up=X)
    # rolo de corda pendurado no esteio
    g.coil(P(W - .26, 3.2, 1.45), X, .16, .024, 4, .045, n=9)


def board_sign():
    for k, v in {"L": "10000 10000 10000 10000 10000 10000 11111", "T": "11111 00100 00100 00100 00100 00100 00100"}.items():
        M.GLYPHS.setdefault(k, v)
    M.sign("estaleiro_placa", "ESTALEIRO", 5)
    for n in ("estaleiro_placa", "estaleiro_placa_texto"):
        ob = bpy.data.objects[n]
        ob.location, ob.scale = (0, -.08, EAVE + .48), (1.25,) * 3


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("town")
    rnd = random.Random(31)
    random.seed(31)
    m = {k: S.Mesh() for k in ("estrutura", "paredes", "oitao", "piso", "objetos", "casco", "rampa", "telhado", "beiral", "janela")}
    g = m["estrutura"]
    lamp = shed(g, m, rnd)
    slipway(g, m["rampa"], rnd)
    hull(m["casco"], g, rnd)
    props(m["objetos"], m["janela"], rnd)
    every = list(m.values())
    for k, mesh in m.items():
        S.mark(B.finish(mesh, "estaleiro" if k == "estrutura" else "estaleiro_" + k, [o for o in every if o is not mesh]))
    door(rnd)
    yard_boat(rnd)
    hammer()
    board_sign()
    print("LAMPIAO", tuple(round(c, 3) for c in lamp))
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "town.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK town")
