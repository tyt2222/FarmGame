"""Gera game/assets/houses.glb: as casas dos moradores (ver docs/npcs.md): as palafitas da Marina Cole, do Grandpa Jonah e do Rook,
e as casas no chao dos Barlow e da Granny Cecily com o Jake.
Uso: blender -b --factory-startup -P tools/build_houses.py

Cada casa tem a origem no meio da frente do piso, na altura do piso; o mar fica em -Y (+Z no Godot) e a casa em +Y.
<nome> (estrutura, driftwood), <nome>_paredes, _oitao, _piso, _estacas (driftwood), _telhado, _beiral, _janela e _objetos
(props). Ver Houses em houses.gd. <nome>_int_* e o interior (outra dimensao, maior que a casa): origem na soleira da porta,
sala em +Y. As medidas de cada casa estao em HOMES; use() as poe nas variaveis do modulo antes de montar.
"""
import math, os, random, sys
import bmesh
import bpy
from mathutils import Matrix, Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S
import build_town as T

P = lambda x, y, z: V((x, y, z))
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))

STEP, RUN, STEPS = .2, .27, 6     # escada do lado +X, descendo para fora
STAIR_Y = (.2, .95)
ROWS = (2, 4, 5, 0, 4, 2)          # fileiras de madeira das paredes
HOMES = {
    # FW, FD: meia largura e fundo do piso; W, Y0, Y1: meia largura do corpo, parede da frente e do fundo (a frente e a
    # varanda); EAVE, RIDGE: beiral e cumeeira; DOOR: de x a x e altura; janelas (meio, meia largura, de z a z);
    # cores (fileiras de props.png) da porta, venezianas e telhado; LEAN: a casa entorta para o lado (m por m de altura).
    "marina": dict(FW=2.2, FD=4.4, W=1.85, Y0=1.45, Y1=4.3, EAVE=2.05, RIDGE=3.0, DOOR=(-.45, .45, 1.9),
                   WIN_FRONT=(1.05, .32, 1.0, 1.6), WIN_SIDE=(2.85, .34, 1.0, 1.6), WIN_BACK=(-.6, .26, 1.0, 1.6),
                   PAINT=5, ROOF=(4, 1, .07), LEAN=0.0, RW=2.8, RD=5.0, RH=2.6, CURTAIN=5),
    "jonah": dict(FW=1.95, FD=3.9, W=1.6, Y0=1.25, Y1=3.8, EAVE=1.95, RIDGE=2.75, DOOR=(-.42, .42, 1.85),
                  WIN_FRONT=(.98, .26, 1.0, 1.55), WIN_SIDE=(2.55, .3, 1.0, 1.55), WIN_BACK=(.5, .24, 1.0, 1.55),
                  PAINT=6, ROOF=(1, 4, .12), LEAN=.03, RW=2.6, RD=4.6, RH=2.5, CURTAIN=4),
    # Rook: telhado de uma agua so (SHED, alto do lado -X), escotilhas redondas (meio, raio, altura) no lugar das janelas
    "rook": dict(FW=2.1, FD=4.2, W=1.7, Y0=1.35, Y1=4.0, EAVE=1.95, RIDGE=2.85, DOOR=(-.42, .42, 1.85), SHED=True,
                 PORTS=((1.0, .2, 1.35), (2.7, .2, 1.45), (2.7, .22, 1.6), (-.5, .2, 1.4)),
                 PAINT=3, ROOF=(1, 3, .15), RW=2.7, RD=4.8, RH=2.6, CURTAIN=5),
    # Barlow: casa de familia no chao (KIND cottage): fundacao de pedra, varanda com telhado proprio, paredes de tabua
    # pintada (creme), telhado de telha com janela de sotao no oitao da frente e chamine de pedra
    "barlow": dict(KIND="cottage", FW=2.5, FD=6.4, W=2.5, Y0=1.7, Y1=6.4, EAVE=2.55, RIDGE=4.45, DOOR=(-.5, .5, 2.0),
                   ROOF_Y=(1.3, 6.8), WIN_FRONT=((-1.45, .36, 1.0, 1.6), (1.45, .36, 1.0, 1.6)), WIN_SIDE=(4.0, .38, 1.0, 1.6),
                   WIN_BACK=(1.2, .3, 1.0, 1.6), ATTIC=(.3, 3.1, 3.7), PAINT=5, ROOF=(4, 3, .06), RW=3.6, RD=6.4, RH=2.7,
                   CURTAIN=4, PORCH_Z=(1.8, 2.05)),
    # Granny Cecily e Jake: cumeeira de lado a lado (RIDGE_Y), a agua da frente desce por cima da varanda e tem o sotao do
    # Jake saindo dela (DORMER: meio, meia largura, y da frente, altura da parede, inclinacao); WIN_RIGHT/LEFT sao dos oitoes
    "cecily": dict(KIND="cecily", FW=2.6, FD=5.6, W=2.6, Y0=1.55, Y1=5.6, EAVE=2.55, RIDGE=4.5, DOOR=(-.5, .5, 2.0), RIDGE_Y=3.2,
                   PITCH=.75, OVER=.4, DORMER=(-.95, .68, .95, 3.9, .8), WIN_FRONT=((-1.5, .38, 1.0, 1.6), (1.5, .38, 1.0, 1.6)),
                   WIN_RIGHT=((2.6, .36, 1.0, 1.6), (3.05, .27, 3.1, 3.5)), WIN_LEFT=((4.2, .36, 1.0, 1.6),),
                   WIN_BACK=(.9, .34, 1.0, 1.6), PAINT=3, ROOF=(6, 2, .02), RW=3.6, RD=6.2, RH=2.7, CURTAIN=0),
}


def use(name):
    """Poe as medidas da casa nas variaveis do modulo (as funcoes abaixo leem delas)."""
    h = HOMES[name]
    globals().update(SHED=False, LEAN=0.0, KIND="palafita")
    globals().update(h)
    globals().update(SLOPE=(h["RIDGE"] - h["EAVE"]) / h["W"], SLOPE2=(h["RIDGE"] - h["EAVE"]) / (2 * h["W"]),
                     ROOF_Y=h.get("ROOF_Y", (-.35, h["Y1"] + .45)))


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
    """O escuro de dentro da casa, com um vao atras da porta para a folha abrir."""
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
    rf.beam([mid + axis * (span[0] + e), mid + axis * (span[1] - e)], (length + .04, .02), 2, up=nrm)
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
        trim.beam([eave - up_slope * .025 + nrm * .07 + Y * ROOF_Y[0], eave - up_slope * .025 + nrm * .07 + Y * ROOF_Y[1]], (.05, .22), 0, up=nrm)
    cos = abs(sides[0][2].z)  # na cumeeira a tabua corta em esquadria: a secao vertical fica maior
    for yy in (ROOF_Y[0] - .022, ROOF_Y[1] + .022):
        (ea, ua, na), (eb, ub, nb) = sides
        path = [ea + na * .07 - ua * .058 + Y * yy, ridge + Z * (.07 / cos) + Y * yy, eb + nb * .07 - ub * .058 + Y * yy]
        trim.beam(path, [(.22, .05), (.22 / cos, .05), (.22, .05)], 0, up=Y)
    # cumeeira: um rolo de telha por cima das duas aguas, com as pontas dentro das testeiras
    rf.tube([ridge + Z * .09 + Y * (ROOF_Y[0] - .03), ridge + Z * .09 + Y * (ROOF_Y[1] + .03)], .095, ROOF[0], n=8)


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


# ------------------------------------------------------------------ estilo: plantas e enfeites (fazenda cozy)
def along(path, step):
    """Pontos a cada step ao longo de path."""
    pts, left = [path[0]], 0.0
    for a, b in zip(path, path[1:]):
        d = (b - a).length
        t = step - left
        while t <= d:
            pts.append(a.lerp(b, t / d))
            t += step
        left = d - (t - step)
    return pts


def vine(o, rnd, path, leaves=.85, size=1.0):
    """Trepadeira: cipo fino com folhas em losango alternadas, viradas para fora em angulos sorteados."""
    o.tube(path, .009, 6, n=4)
    pts = along(path, .065)
    for i, q in enumerate(pts[1:], 1):
        if rnd.random() > leaves: continue
        d = (q - pts[i - 1]).normalized()
        side = d.cross(Z if abs(d.z) < .9 else X).normalized() * (1 if i % 2 else -1)
        out = (side * .8 + d * rnd.uniform(-.2, .5) + Z * rnd.uniform(-.6, .1)).normalized()
        up = (d.cross(out) + V((rnd.uniform(-.3, .3), rnd.uniform(-.3, .3), .4))).normalized()
        if abs(up.dot(out)) > .9: up = Z if abs(out.z) < .9 else X
        s = size * rnd.uniform(.8, 1.2)
        o.beam([q, q + out * .05 * s, q + out * .1 * s], [(.02 * s, .012), (.07 * s, .012), (.012 * s, .012)], 6, up=up)


def climb(o, rnd, base, top, r=.1, turns=1.6):
    """Trepadeira subindo enrolada num poste, de base ate top."""
    n = 18
    path = []
    for i in range(n + 1):
        t = i / n
        a = turns * 2 * math.pi * t + rnd.uniform(-.2, .2)
        path.append(base.lerp(top, t) + P(math.cos(a) * r, math.sin(a) * r, 0))
    vine(o, rnd, path)


def hang(o, rnd, start, length, sway=X):
    """Trepadeira caindo de start, balancando um pouco para o lado sway."""
    path = [start + Z * -length * t + sway * .04 * math.sin(t * 5 + rnd.random() * 3) for t in (i / 6 for i in range(7))]
    vine(o, rnd, path, leaves=.95, size=.9)


def flowers(o, rnd, c, spread, n, rows=(4, 0, 3, 5)):
    """Tufo de flores: talos verdes, folhas e flores redondas coloridas."""
    for k in range(n):
        b = c + P(rnd.uniform(-spread[0], spread[0]), rnd.uniform(-spread[1], spread[1]), 0)
        h = rnd.uniform(.12, .2)
        tip = b + P(rnd.uniform(-.03, .03), rnd.uniform(-.03, .03), h)
        o.tube([b, tip], .016, 6, n=4)
        o.tube([tip - Z * .03, tip, tip + Z * .03], [.04, .065, .035], rnd.choice(rows), n=6)
        o.tube([tip + Z * .029, tip + Z * .042], .025, 3, n=5)  # miolo
    for k in range(max(2, n // 2)):  # folhas em volta
        b = c + P(rnd.uniform(-spread[0], spread[0]), rnd.uniform(-spread[1], spread[1]), .02)
        a = rnd.uniform(0, 2 * math.pi)
        out = V((math.cos(a), math.sin(a), .5)).normalized()
        o.beam([b, b + out * .08, b + out * .16], [(.03, .016), (.1, .016), (.02, .016)], 6, up=Z.cross(out).cross(out).normalized() * -1)


def flower_box(o, rnd, mid, along_, n, half, z):
    """Floreira embaixo da janela: caixa de tabua, terra e flores caindo pela frente."""
    c = mid + n * .17 + Z * z
    o.beam([c - along_ * (half + .08), c + along_ * (half + .08)], (.2, .16), 3, up=Z)
    o.beam([c - along_ * (half + .06) + Z * .085, c + along_ * (half + .06) + Z * .085], (.16, .02), 2, up=Z)  # terra acima da borda
    for s in (-1, 1):  # maos-francesas
        b = mid + along_ * s * (half - .05)
        o.beam([b + n * .065 + Z * (z - .3), b + n * .2 + Z * (z - .085)], (.04, .04), 3, up=along_)
    k = max(2, int(half * 5))
    for i in range(k):  # as mesmas flores do gramado, em miniatura
        sprout(c + along_ * (half * .8 * (2 * i / (k - 1) - 1)) + Z * .097, "flores_%d" % rnd.randrange(5), rnd.uniform(.48, .56))
    for k in range(int(half * 3) + 1):  # folhas caindo pela frente
        b = c + along_ * rnd.uniform(-half, half) + n * .09 + Z * .07
        hang(o, rnd, b, rnd.uniform(.12, .3), along_)


PLANTS, SPECIES, SOIL = [], {}, []   # vasos e floreiras: (onde, especie, escala); as malhas vem do gramado (build_shore.meadow)


def sprout(c, kind, scale, out=Z):
    PLANTS.append((c.copy(), kind, scale, out))


def load_species():
    before = set(bpy.data.objects)
    S.meadow()
    for ob in set(bpy.data.objects) - before:
        if ob.name.startswith(("flores_", "folhagem", "muda_")):
            SPECIES[ob.name] = ob.data.copy()
        bpy.data.objects.remove(ob)


def potted(name):
    """Junta as plantas dos vasos numa peca so, com a textura da vegetacao."""
    if not PLANTS: return
    bm = bmesh.new()
    for k, (c, kind, scale, out) in enumerate(PLANTS):
        me = SPECIES[kind].copy()
        tall = max(.001, max(v.co.z for v in me.vertices))
        col = me.color_attributes["Col"].data
        for poly in me.polygons:   # no vaso a base fica presa: so o alto balanca
            for l in poly.loop_indices:
                z = me.vertices[me.loops[l].vertex_index].co.z
                col[l].color = (col[l].color[0], .7 * max(0, (z / tall - .3) / .7) ** 2, col[l].color[2], 1)
        for v in me.vertices:      # folha caida nao atravessa a terra
            v.co.z = max(v.co.z, 0)
        me.transform(Matrix.Translation(c) @ Z.rotation_difference(out).to_matrix().to_4x4() @ Matrix.Rotation(k * 2.4, 4, "Z") @ Matrix.Scale(scale, 4))
        if LEAN:
            for v in me.vertices:
                if v.co.z > 0: v.co.x += LEAN * v.co.z
        bm.from_mesh(me)
    out = bpy.data.meshes.new(name + "_plantas")
    bm.to_mesh(out)
    bm.free()
    out.materials.clear()
    out.materials.append(B.MAT)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(out.name, out))


def pot(o, rnd, c, h=.28, plant="flores"):
    """Vaso de barro com planta."""
    o.tube([c, c + Z * .04, c + Z * (h - .04), c + Z * h], [.1, .11, .15, .16], 4, n=10)
    o.tube([c + Z * (h - .02), c + Z * (h + .01)], [.165, .165], 4, n=10)
    o.tube([c + Z * (h - .03), c + Z * (h - .025)], [.14, .14], 2, n=10)  # terra
    SOIL.append(c + Z * (h + .006))
    if plant == "flores":
        sprout(c + Z * (h + .012), "flores_%d" % rnd.randrange(5), .55)
    else:  # folhagem grande
        sprout(c + Z * (h + .02), "folhagem", .45)


def lantern(o, top, drop=.25):
    """Lampiao de latao pendurado: corrente, tampa, vidro claro e base."""
    o.tube([top, top - Z * drop], .008, 2, n=4)
    c = top - Z * (drop + .14)
    o.tube([c + Z * .14, c + Z * .1, c + Z * .07], [.02, .07, .09], 3, n=8)
    o.tube([c - Z * .07, c + Z * .07], .065, 0, n=8)  # vidro com a luz
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        q = c + P(math.cos(a) * .072, math.sin(a) * .072, 0)
        o.tube([q - Z * .075, q + Z * .075], .011, 3, n=4)
    o.tube([c - Z * .1, c - Z * .07], [.08, .08], 3, n=8)


def dress(name, g, o, rnd):
    """A passada de estilo de cada palafita: trepadeiras nos esteios e caindo do telhado, floreira, vasos e lampiao."""
    tie = (lambda x: shed_z(x) - .21) if SHED else (lambda x: EAVE - .08)
    over = .4
    eave_x = W + over
    front = ROOF_Y[0] - .03
    if name == "marina":
        climb(o, rnd, P(-(W - .08), .12, .02), P(-(W - .08), .12, tie(-W) - .1))
        vine(o, rnd, [P(-(W - .08), .04, tie(-W) - .02), P(-.9, .04, tie(-W) - .1), P(-.5, .04, tie(-W) - .03)])
        for x in (-1.9, -1.7, -1.35):
            hang(o, rnd, P(x, .04, tie(x) - .08), rnd.uniform(.2, .45))
        flower_box(o, rnd, P(WIN_FRONT[0], Y0, 0), X, -Y, WIN_FRONT[1], WIN_FRONT[2] - .27)
        pot(o, rnd, P(1.6, Y0 - .22, 0))
        lantern(o, P(.75, .12, tie(.75) - .075))
    elif name == "jonah":
        for sx in (-1, 1):
            climb(o, rnd, P(sx * (W - .08), .12, .02), P(sx * (W - .08), .12, tie(0) - .1), turns=2.0)
        vine(o, rnd, [P(-(W - .08), .04, tie(0) - .03), P(-.3, .04, tie(0) - .12), P(.4, .04, tie(0) - .05), P(W - .08, .04, tie(0) - .02)])
        for x in (-1.3, -.6, .1, .7, 1.3):
            hang(o, rnd, P(x, .04, tie(0) - .1), rnd.uniform(.2, .6))
        flower_box(o, rnd, P(WIN_FRONT[0], Y0, 0), X, -Y, WIN_FRONT[1], WIN_FRONT[2] - .27)
        pot(o, rnd, P(-1.73, Y0 - .23, 0), plant="folhas")   # na ponta do banco, fora do caminho
        lantern(o, P(-1.2, .12, tie(0) - .075), .2)
    elif name == "barlow":
        for x, h, z0, z1 in WIN_FRONT:
            flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)
        for sx in (-1, 1):
            climb(o, rnd, P(sx * (W - .06), .06, .14), P(sx * (W - .06), .06, PORCH_Z[0] - .05), r=.11, turns=1.8)
        for x in (-2.2, -1.5, 1.6, 2.3):
            hang(o, rnd, P(x, -.2, PORCH_Z[0] + .05), rnd.uniform(.2, .45))
        lantern(o, P(.5, Y0 - .3, PORCH_Z[0] + (PORCH_Z[1] - PORCH_Z[0]) * (Y0 - .3 + .3) / (Y0 + .3) - .015), .12)  # no caibro
    else:  # rook: so o mar trouxe plantas; a trepadeira sobe o mastro da roldana e cai do casco
        climb(o, rnd, P(-FW - .12, .3, -.4), P(-FW - .12, .3, 1.7), r=.08, turns=2.2)
        climb(o, rnd, P(W - .08, .12, .02), P(W - .08, .12, tie(W) - .1), turns=1.4)
        pot(o, rnd, P(-1.84, 1.1, 0), plant="folhas")   # no canto, fora do caminho da escada
        lantern(o, P(.7, .12, tie(.7) - .075), .2)


def chain(o, path, row=2, step=.055):
    """Corrente de ferro: elos alternando o plano, ao longo de path."""
    pts, left = [path[0]], 0.0
    for a, b in zip(path, path[1:]):
        d = (b - a).length
        t = step - left
        while t <= d:
            pts.append(a.lerp(b, t / d))
            t += step
        left = d - (t - step)
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        d = (b - a).normalized()
        side = d.cross(Z if abs(d.z) < .9 else X).normalized()
        if i % 2:
            side = d.cross(side).normalized()
        c = (a + b) / 2
        o.tube([c + d * math.cos(k * math.pi / 4) * .042 + side * math.sin(k * math.pi / 4) * .022 for k in range(8)], .007, row, n=4, closed=True)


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


def crate(g, c, w=.55, d=.4, h=.3):
    """Caixote de ripas: as cabeceiras entram entre as laterais, o fundo por dentro."""
    g.beam([c + P(-w / 2 + .01, 0, .014), c + P(w / 2 - .01, 0, .014)], (d - .02, .024), 2, up=Z)
    for s in (-1, 1):
        g.beam([c + P(-w / 2 - .01, s * d / 2, h / 2), c + P(w / 2 + .01, s * d / 2, h / 2)], (h, .02), 3, up=Y)
        g.beam([c + P(s * w / 2, -d / 2 + .01, h / 2 - .003), c + P(s * w / 2, d / 2 - .01, h / 2 - .003)], (h - .006, .02), 3, up=X)


# ------------------------------------------------------------------ interiores
# Outra dimensao, maior que a casa por fora (como em Harvest Moon). Origem na soleira da porta, no piso; a sala fica em +Y.
# Paredes, janelas e porta sao faces de um lado so, viradas para dentro: a parede do lado da camera some sozinha.
# RW, RD, RH (meia largura, fundo e altura da sala) vem de HOMES, por use().


def tv(row, f):
    return 1 - (row + .03 + .94 * f) / 8


def quad(g, pts, uvs, n):
    """Face de um lado so, virada para n."""
    g.solid(pts, [(0, 1, 2, 3)], [uvs])
    g.bm.faces.ensure_lookup_table()
    f = g.bm.faces[-1]
    f.normal_update()
    if f.normal.dot(n) < 0:
        f.normal_flip()


def inner_wall(g, rnd, a, b, n, holes=()):
    """Parede de tabuas deitadas vista de dentro. holes: (t0, t1, z0, z1) ao longo de a->b."""
    size = (b - a).length
    k = 0
    while k * .235 < RH - .01:
        z0, z1 = k * .235, min(RH, (k + 1) * .235)
        k += 1
        cuts = [(0.0, 1.0)]
        for t0, t1, h0, h1 in holes:
            if z1 > h0 + .01 and z0 < h1 - .01:
                cuts = [c for p in cuts for c in ((p[0], min(p[1], t0)), (max(p[0], t1), p[1])) if c[1] - c[0] > .01]
        for c0, c1 in cuts:
            for s0, s1 in T.split(c0 * size, c1 * size, rnd, 1.8):
                row = rnd.choice((2, 4, 5, 4, 2))  # sem a tabua clara: perto das janelas parecia um painel solto
                p0, p1 = a.lerp(b, s0 / size), a.lerp(b, s1 / size)
                u0, u1 = s0 / B.TILE + k * .37, s1 / B.TILE + k * .37
                quad(g, [p0 + Z * z0, p1 + Z * z0, p1 + Z * z1, p0 + Z * z1],
                     [(u0, tv(row, 1)), (u1, tv(row, 1)), (u1, tv(row, 0)), (u0, tv(row, 0))], n)


def inner_flat(g, c, along, n, half, z0, z1, inset, row, f0=0, f1=1):
    """Quadro chapado na parede (moldura, vidro, porta), um pouco para dentro."""
    p = c + n * inset
    quad(g, [p - along * half + Z * z0, p + along * half + Z * z0, p + along * half + Z * z1, p - along * half + Z * z1],
         [(0, tv(row, f0)), (half * 2 / B.TILE, tv(row, f0)), (half * 2 / B.TILE, tv(row, f1)), (0, tv(row, f1))], n)


def inner_window(cloth, light, c, along, n, half, z0, z1):
    inner_flat(cloth, c, along, n, half + .08, z0 - .08, z1 + .08, .006, 0)          # moldura branca
    inner_flat(light, c, along, n, half, z0, z1, .012, 0)                            # claridade de fora
    inner_flat(cloth, c, along, n, .025, z0, z1, .018, 0)                            # cruz
    inner_flat(cloth, c, along, n, half, (z0 + z1) / 2 - .025, (z0 + z1) / 2 + .025, .022, 0)
    for s in (-1, 1):  # cortinas presas dos lados, na cor da casa
        inner_flat(cloth, c + along * s * (half - .06), along, n, .13, z0 - .02, z1 + .06, .03, CURTAIN)
    inner_flat(cloth, c, along, n, half + .12, z0 - .14, z0 - .07, .04, 0)           # peitoril


def inner_port(cloth, light, c, along, n, r, zc):
    """Escotilha vista de dentro: chapa escura, a claridade redonda, aro de latao e parafusos (sem furo na parede)."""
    inner_flat(cloth, c, along, n, r + .09, zc - r - .09, zc + r + .09, .006, 2)
    ring = [c + Z * zc + (along * math.cos(k * math.pi / 8) + Z * math.sin(k * math.pi / 8)) * r for k in range(16)]
    light.solid([q + n * .012 for q in ring], [tuple(range(16))], [[(0, 0)] * 16])
    light.bm.faces.ensure_lookup_table()
    f = light.bm.faces[-1]
    f.normal_update()
    if f.normal.dot(n) < 0:
        f.normal_flip()
    cloth.tube([q + n * .03 for q in ring], .03, 3, n=6, closed=True)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        b = c + Z * zc + (along * math.cos(a) + Z * math.sin(a)) * (r + .055)
        cloth.tube([b + n * .006, b + n * .026], .016, 3, n=6)


def room(m, rnd, back, left_y, right_y, port=0.0):
    """Paredes, janelas, porta, rodape e piso da sala. back: janelas do fundo (meio, meia largura); left_y, right_y:
    meio da janela de cada lado. port: escotilhas desse raio no lugar das janelas."""
    wl, fl, cl, li = m["parede"], m["piso"], m["pano"], m["janela"]
    door_t = ((RW - .45) / (2 * RW), (RW + .45) / (2 * RW))
    win = (1.02, 1.80)  # janelas: de z a z; com a moldura (8 cm) fecha certinho o vao das fileiras (.94 a 1.88)
    inner_wall(wl, rnd, P(-RW, 0, 0), P(RW, 0, 0), Y, [(door_t[0], door_t[1], 0, 1.86)])  # vao ate 1.88, a moldura cobre ate 2.05
    if port:
        inner_wall(wl, rnd, P(RW, RD, 0), P(-RW, RD, 0), -Y)
        inner_wall(wl, rnd, P(-RW, RD, 0), P(-RW, 0, 0), X)
        inner_wall(wl, rnd, P(RW, 0, 0), P(RW, RD, 0), -X)
        for x, h in back:
            inner_port(cl, li, P(x, RD, 0), X, -Y, port, 1.45)
        inner_port(cl, li, P(-RW, left_y, 0), Y, X, port, 1.45)
        inner_port(cl, li, P(RW, right_y, 0), Y, -X, port, 1.45)
    else:
        room_windows(wl, cl, li, rnd, back, left_y, right_y, win)
    door_inside(cl)
    floor_inside(m, rnd)


def room_windows(wl, cl, li, rnd, back, left_y, right_y, win):
    inner_wall(wl, rnd, P(RW, RD, 0), P(-RW, RD, 0), -Y, [((RW - x - h) / (2 * RW), (RW - x + h) / (2 * RW), win[0], win[1]) for x, h in back])
    inner_wall(wl, rnd, P(-RW, RD, 0), P(-RW, 0, 0), X, [((RD - left_y - .38) / RD, (RD - left_y + .38) / RD, win[0], win[1])])
    inner_wall(wl, rnd, P(RW, 0, 0), P(RW, RD, 0), -X, [((right_y - .38) / RD, (right_y + .38) / RD, win[0], win[1])])
    for x, h in back:
        inner_window(cl, li, P(x, RD, 0), X, -Y, h, win[0], win[1])
    inner_window(cl, li, P(-RW, left_y, 0), Y, X, .38, win[0], win[1])
    inner_window(cl, li, P(RW, right_y, 0), Y, -X, .38, win[0], win[1])


def door_inside(cl):
    """Porta por dentro: tabuas pintadas e moldura branca."""
    for k in range(4):
        x = -.45 + .9 * (k + .5) / 4
        inner_flat(cl, P(x, 0, 0), X, Y, .9 / 8 - .006, .0, 1.93, .01, PAINT)
    for s in (-1, 1):
        inner_flat(cl, P(s * .51, 0, 0), X, Y, .06, 0, 2.03, .016, 0)
    inner_flat(cl, P(0, 0, 0), X, Y, .57, 1.95, 2.05, .02, 0)


def floor_inside(m, rnd):
    """Rodape escuro em volta e o piso de tabuas."""
    wl, fl = m["parede"], m["piso"]
    # rodape escuro em volta
    for a, b, n in ((P(-RW, RD, 0), P(RW, RD, 0), -Y), (P(-RW, 0, 0), P(-RW, RD, 0), X), (P(RW, 0, 0), P(RW, RD, 0), -X),
                    (P(-RW, 0, 0), P(-.57, 0, 0), Y), (P(.57, 0, 0), P(RW, 0, 0), Y)):
        mid, half = (a + b) / 2, (b - a).length / 2
        inner_flat(wl, mid, (b - a).normalized(), n, half, 0, .1, .012, 2)
    # piso de tabuas, um pouco alem das paredes
    y = -.05
    while y < RD + .04:
        w = min(rnd.uniform(.2, .26), RD + .05 - y)
        fl.beam([P(-RW - .05, y + w / 2, -.035), P(RW + .05, y + w / 2, -.035)], (w - .01, .07), rnd.choice((0, 1, 2, 4)))
        y += w


def finish_room(name, m):
    every = list(m.values())
    for k, mesh in m.items():
        ob = B.finish(mesh, name + "_int_" + k, [o for o in every if o is not mesh])
        for c in ob.data.color_attributes["Col"].data:  # verde = 1: o shore.gdshader pinta de craca onde ele e baixo
            c.color = (c.color[0], 1.0, c.color[2], 1.0)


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
    cl.beam([P(bx0 + .08, by0 + .62, .535), P(bx1 - .08, by0 + .62, .535)], (1.1, .03), 5, up=Z)  # coberta
    cl.beam([P(bx0 + .25, by1 - .3, .57), P(bx1 - .25, by1 - .3, .57)], (.32, .1), 0, up=Z)       # travesseiro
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
    for k in range(4):  # coberta xadrez: faixas verdes e vermelhas
        y = by0 + .1 + k * .27
        cl.beam([P(bx0 + .08, y + .135, .535 + .004 * (k % 2)), P(bx1 - .08, y + .135, .535 + .004 * (k % 2))], (.27, .03), (6, 4)[k % 2], up=Z)
    cl.beam([P(bx0 + .25, by1 - .3, .57), P(bx1 - .25, by1 - .3, .57)], (.32, .1), 0, up=Z)
    # fogao no canto do fundo, a esquerda, e a cadeira de balanco virada para ele
    st = P(-RW + .5, RD - .5, 0)
    cl.beam([st, st + Z * .62], (.62, .52), 2, up=Y)
    cl.beam([st + Z * .62, st + Z * .67], (.68, .58), 1, up=Y)
    cl.tube([st + P(-.1, .1, .67), st + P(-.1, .1, RH + .2)], .07, 2, n=8)
    cl.beam([st - Y * .262 + Z * .18, st - Y * .262 + Z * .42], (.3, .012), 4, up=Y)
    cl.tube([st + P(.12, -.05, .67), st + P(.12, -.05, .82)], [.1, .07], 1, n=8)       # chaleira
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
    bot = t + P(-.1, .05, .8)
    cl.tube([bot + X * -.14, bot + X * .12, bot + X * .16, bot + X * .22], [.05, .05, .025, .02], 6, n=8)
    cl.beam([bot + X * -.06 - Z * .02, bot + X * .04 - Z * .02], (.04, .02), 0, up=Z)  # o barquinho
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
    for k in range(6):
        p = P(-RW + .14, 2.98 + k * .16, 1.218 + .4 * (k % 2))
        cl.tube([p, p + Z * .14, p + Z * .2, p + Z * .25], [.05, .05, .02, .018], (6, 5, 0, 6, 3, 5)[k], n=8)
    # tapete azul no meio
    for k, row in enumerate((5, 0, 5, 0, 5)):
        cl.beam([P(-1.1, 1.0 + k * .26, .006), P(.2, 1.0 + k * .26, .006)], (.26, .012), row, up=Z)
    finish_room("jonah", m)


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


def front_steps(st, rnd, n=3, run=.32, rise=.15):
    """Degraus de pedra da varanda ate o chao, no meio da frente."""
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
    T.WALL_ROWS = (0,)  # tabua pintada: so a fileira creme de props
    globals()["ROWS"] = (0,)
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
    cl.tube([st + P(.12, -.05, .67), st + P(.12, -.05, .8)], [.12, .1], 1, n=10)  # panela
    # louceiro com pratos na parede da esquerda
    lc = P(-RW + .24, .9, 0)
    fu.beam([lc, lc + Z * .85], (.42, .82), 3, up=X)
    fu.beam([lc + Z * .85, lc + Z * .9], (.46, .86), 1, up=X)
    for z in (1.25, 1.6, 1.9):
        fu.beam([lc + Z * z - Y * .4, lc + Z * z + Y * .4], (.28, .03), 3, up=Z)
    for z in (1.27, 1.62):
        for k in range(4):
            q = lc + P(.02, -.3 + k * .2, z + .09)
            cl.tube([q - X * .01, q + X * .01], .085, (0, 5, 0, 4)[k], n=10)
    # mesa para tres
    t = P(-.6, 2.0, 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            fu.beam([t + P(sx * .38, sy * .55, 0), t + P(sx * .38, sy * .55, .72)], (.07, .07), 3, up=X)
    fu.beam([t + P(-.5, 0, .745), t + P(.5, 0, .745)], (1.3, .05), 0, up=Y)
    cl.beam([t + P(-.3, 0, .776), t + P(.3, 0, .776)], (.9, .012), 4, up=Y)  # toalha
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
    for k, row in enumerate((4, 6, 0)):
        cl.tube([bk + P(-.08 + k * .08, 0, .25 + .02 * k), bk + P(-.08 + k * .08, 0, .38 + .02 * k)], .06, row, n=8)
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
    cl.beam([P(bx0 + .08, by0 + .7, .535), P(bx1 - .08, by0 + .7, .535)], (1.25, .03), 6, up=Z)
    for x in (bx0 + .45, bx1 - .45):
        cl.beam([P(x - .25, by1 - .3, .57), P(x + .25, by1 - .3, .57)], (.32, .1), 0, up=Z)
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
    cl.beam([P(nx0 + .06, ny0 + .55, .445), P(nx1 - .06, ny0 + .55, .445)], (1.0, .03), 4, up=Z)
    cl.beam([P(nx0 + .2, ny1 - .25, .47), P(nx1 - .2, ny1 - .25, .47)], (.26, .08), 0, up=Z)
    bb = P(nx0 + .3, ny1 - .5, .46)
    cl.tube([bb, bb + Z * .12, bb + Z * .16], [.07, .06, .0], 3, n=8)
    cl.tube([bb + Z * .17, bb + Z * .24], [.05, .045], 3, n=8)
    for z in (1.2, 1.55):
        fu.beam([P(RW - .14, 3.75, z), P(RW - .14, 4.55, z)], (.24, .035), 1, up=Z)
        for k in range(5):
            q = P(RW - .14, 3.85 + k * .15, z + .018)
            cl.tube([q, q + Z * .03, q + Z * .05], [.045, .03, .008], (0, 3, 4, 0, 5)[k], n=6)
    # escada do sotao encostada na parede do fundo
    for sx in (-1, 1):
        fu.beam([P(sx * .22, RD - .55, 0), P(sx * .22, RD - .08, RH + .2)], (.06, .08), 3, up=X)
    for k in range(9):
        f = (k + .5) / 9
        y = RD - .55 + .47 * f
        cl.tube([P(-.22, y, (RH + .2) * f), P(.22, y, (RH + .2) * f)], .02, 3, n=6)
    finish_room("barlow", m)


# ------------------------------------------------------------------ casa da Granny Cecily e do Jake (cumeeira de lado a lado)
def cz(y):
    """Face de baixo do telhado em y: uma agua comprida desce por cima da varanda, a outra e curta, atras."""
    return RIDGE + .13 - PITCH * abs(y - RIDGE_Y)


def boards(g, rnd, base, along_, n, lo, hi, k0, top, holes=()):
    """Parede de tabuas deitadas com as pontas cortadas: lo(z) e hi(z) dizem de onde ate onde vai a fileira na altura z.
    holes: (t0, t1, z0, z1) ao longo de along_."""
    k = k0
    while True:
        z = .13 + k * .235
        zb, zt = z - .125, z + .125
        depth, e = .03 + .004 * (k % 2), .03 * (k % 2)
        k += 1
        if z > top or hi(zb) - lo(zb) < .16: break
        lb, lt, hb, ht = lo(zb) + e, lo(zt) + e, hi(zb) - e, hi(zt) - e
        if ht - lt < .02: lt = ht = (lt + ht) / 2
        cuts = [(lb, hb)]
        for t0, t1, z0, z1 in holes:
            if z0 - .1 < z < z1 + .1:
                cuts = [c for p in cuts for c in ((p[0], min(p[1], t0 - e / 5)), (max(p[0], t1 + e / 5), p[1])) if c[1] - c[0] > .02]
        for c0, c1 in cuts:
            for a, b in T.split(c0, c1, rnd):
                a1 = min(lt, b - .01) if a == lb else a
                b1 = max(ht, a + .01) if b == hb else b
                p = lambda t, h: base + along_ * t + n * depth + Z * h
                T.panel(g, (p(a1, zt - .003), p(a, zb + .003)), (p(b1, zt - .003), p(b, zb + .003)), n, .05, rnd.choice(ROWS))


def cecily_body(m, rnd):
    wl, paint, g = m["paredes"], m["janela"], m["estrutura"]
    d0, d1, dz = DOOR
    keep = T.WALL_ROWS, ROWS, T.RIDGE
    T.WALL_ROWS, T.RIDGE = (0,), 9.0
    globals()["ROWS"] = (0,)
    t = lambda x: (x + W) / (2 * W)
    T.wall(wl, rnd, P(-W, Y0, 0), P(W, Y0, 0), -Y, lambda _: cz(Y0) - .02,
           [(t(d0), t(d1), -1, dz)] + [(t(x - h), t(x + h), z0, z1) for x, h, z0, z1 in WIN_FRONT])
    bx, bh, bz0, bz1 = WIN_BACK
    T.wall(wl, rnd, P(W, Y1, 0), P(-W, Y1, 0), Y, lambda _: cz(Y1) - .02, [(t(-bx - bh), t(-bx + bh), bz0, bz1)])
    lo = lambda z: max(Y0, RIDGE_Y - (RIDGE + .13 - z) / PITCH)
    hi = lambda z: min(Y1, RIDGE_Y + (RIDGE + .13 - z) / PITCH)
    for sx, wins in ((1, WIN_RIGHT), (-1, WIN_LEFT)):
        boards(m["oitao"], rnd, P(sx * W, 0, 0), Y, X * sx, lo, hi, 0, 9, [(y - h, y + h, z0, z1) for y, h, z0, z1 in wins])
        for y, h, z0, z1 in wins:
            window(paint, P(sx * W, y, 0), Y * -sx, X * sx, h, z0, z1)
            paint.beam([P(sx * (W - .06), y, z0 - .15), P(sx * (W - .06), y, z1 + .15)], (2 * h + .3, .02), 2, up=X)
        corner(g, sx, Y0, -1, cz(Y0) - .16)
        corner(g, sx, Y1, 1, cz(Y1) - .16)
    T.WALL_ROWS, globals()["ROWS"], T.RIDGE = keep
    for x, h, z0, z1 in WIN_FRONT:
        window(paint, P(x, Y0, 0), X, -Y, h, z0, z1)
    window(paint, P(bx, Y1, 0), -X, Y, bh, bz0, bz1)
    dark_inside(paint, Y0 + .09, Y1 - .09, W - .1, 2.58)
    door(paint)


def cecily_slope(rf, trim, rnd, eave, ridge, cross):
    up_slope = (ridge - eave).normalized()
    nrm = V((0, (1 if cross else -1) * abs(up_slope.z), abs(up_slope.y))).normalized()
    x0, x1 = -W - OVER, W + OVER
    shingles(rf, rnd, eave, up_slope, nrm, (ridge - eave).length, axis=X, span=(x0, x1), cross=cross)
    trim.beam([eave - up_slope * .025 + nrm * .07 + X * x0, eave - up_slope * .025 + nrm * .07 + X * x1], (.05, .22), 0, up=nrm)
    return eave + nrm * .07 - up_slope * .058, abs(nrm.z)


def cecily_roof(m, rnd):
    rf, trim = m["telhado"], m["beiral"]
    y0, y1 = -.4, Y1 + .4
    ridge = P(0, RIDGE_Y, RIDGE + .14)
    a, cos = cecily_slope(rf, trim, rnd, P(0, y0, cz(y0) + .01), ridge, False)
    b, _ = cecily_slope(rf, trim, rnd, P(0, y1, cz(y1) + .01), ridge, True)
    for xx in (-W - OVER - .022, W + OVER + .022):
        trim.beam([a + X * xx, ridge + Z * (.07 / cos) + X * xx, b + X * xx], [(.22, .05), (.22 / cos, .05), (.22, .05)], 0, up=X)
    rf.tube([ridge + Z * .09 - X * (W + OVER + .03), ridge + Z * .09 + X * (W + OVER + .03)], .095, ROOF[0], n=8)


def dormer(m, rnd):
    """O sotao do Jake: janela saindo da agua da frente, com paredinhas dos lados e telhadinho de duas aguas."""
    wl, g, paint, rf, trim = m["paredes"], m["estrutura"], m["janela"], m["telhado"], m["beiral"]
    cx, half, yf, zw, sl = DORMER
    top = zw + sl * half                                  # face de baixo na cumeeira dela
    meet = lambda z: RIDGE_Y - (RIDGE + .13 - z) / PITCH  # onde o telhado grande chega a altura z
    z0, z1, h = zw - .59, zw - .16, .27
    keep = ROWS
    globals()["ROWS"] = (0,)
    side = lambda z: min(half, max(0, (top - z) / sl))
    boards(wl, rnd, P(cx, yf, 0), X, -Y, lambda z: -side(z), side, 11, 9, [(-h, h, z0, z1)])
    for sx in (-1, 1):
        boards(wl, rnd, P(cx + sx * half, 0, 0), Y, X * sx, lambda z: yf + .01, lambda z: max(meet(z) + .12, yf + .3), 11, zw - .1)
        g.beam([P(cx + sx * (half + .035), yf + .03, zw - .115), P(cx + sx * (half + .035), meet(zw - .1) + .1, zw - .115)], (.2, .062), 3, up=X)  # friso
        g.beam([P(cx + sx * (half + .02), yf - .02, cz(yf) - .05), P(cx + sx * (half + .02), yf - .02, zw - .05)], (.13, .13), 3, up=Y)
    globals()["ROWS"] = keep
    window(paint, P(cx, yf, 0), X, -Y, h, z0, z1)
    paint.beam([P(cx, yf + .07, z0 - .1), P(cx, yf + .07, z1 + .15)], (2 * h + .3, .02), 2, up=Y)
    ridge, over, s0, s1 = P(cx, 0, top + .01), .17, yf - .24, meet(top) + .02
    ends = []
    for s in (-1, 1):
        eave = P(cx + s * (half + over), 0, zw + .01 - over * sl)
        us = (ridge - eave).normalized()
        nrm = V((s * abs(us.z), 0, abs(us.x))).normalized()
        shingles(rf, rnd, eave, us, nrm, (ridge - eave).length, span=(s0, s1))
        e = eave - us * .02 + nrm * .055
        trim.beam([e + Y * s0, e + Y * (meet(eave.z) - .02)], (.045, .17), 0, up=nrm)
        ends.append(eave + nrm * .055 - us * .046)
    c = abs(nrm.z)
    yy = Y * (s0 - .02)
    trim.beam([ends[0] + yy, ridge + Z * (.055 / c) + yy, ends[1] + yy], [(.17, .045), (.17 / c, .045), (.17, .045)], 0, up=Y)
    rf.tube([ridge + Z * .075 + Y * (s0 - .028), ridge + Z * .075 + Y * (s1 + .05)], .075, ROOF[0], n=8)


def stone_stack(st, rnd, yc):
    """Chamine de pedra por fora da parede +X: larga embaixo, estreita no ombro e passa do telhado."""
    k, z, top = 0, -1.0, RIDGE + .75
    wide = lambda z: .56 if z < 2.0 else max(.33, .56 - .4 * (z - 2.0))
    xc = W + .34
    while z < top:
        h = wide(z)
        w = .6 + .012 * (k % 2)
        cuts = [-h, -h * .3, h * .38, h] if k % 2 else [-h, h * .1, h]
        if h > .5: cuts = [-h, -h * .45, h * .2, h] if k % 2 else [-h, -h * .1, h * .55, h]
        for a, b in zip(cuts, cuts[1:]):
            o = X * rnd.uniform(0, .02)
            st.beam([P(xc, yc + a + .006, z + .1) + o, P(xc, yc + b - .006, z + .1) + o], (w, .188), rnd.choice((0, 2, 4, 6)), up=Z)
        z += .2
        k += 1
    st.beam([P(xc, yc, -.9), P(xc, yc, z - .02)], (.52, .52), 2, up=Y)
    st.beam([P(xc, yc - .42, z + .04), P(xc, yc + .42, z + .04)], (.76, .08), 2, up=Z)
    for d in (-.17, .17):
        st.tube([P(xc, yc + d, z + .08), P(xc, yc + d, z + .3)], [.09, .075], 2, n=8)


def cecily_porch(m, rnd):
    """Varanda debaixo do telhado grande: esteios com maos-francesas, renda de madeira na viga e guarda-corpo em X."""
    g, paint = m["estrutura"], m["janela"]
    zb = cz(.06) - .1
    for x in (-(W - .06), -.92, .92, W - .06):
        g.beam([P(x, .06, .02), P(x, .06, zb)], (.15, .15), 3, up=X)
        g.beam([P(x, .06, 0), P(x, .06, .12)], (.19, .19), 3, up=X)
        for s in (-1, 1):
            if abs(x + s * .3) < W:
                g.beam([P(x, .06 + .008 * s, zb - .42), P(x + s * .3, .06 + .008 * s, zb - .06)], (.07, .07), 3, up=Y)
    g.beam([P(-W - .2, .06, zb), P(W + .2, .06, zb)], (.17, .16), 3, up=Y)
    for x in (-2.2, -1.4, -.5, .5, 1.4, 2.2):
        g.beam([P(x, -.02, cz(-.02) - .1), P(x, Y0 - .06, cz(Y0 - .06) - .1)], (.07, .09), 3, up=Z)
    n = 34
    for i in range(n):  # renda: bicos brancos pendurados na frente da viga
        x = -W - .12 + (2 * W + .24) * (i + .5) / n
        long = .15 if i % 2 else .1
        paint.beam([P(x, -.04, zb + .02), P(x, -.04, zb - .08), P(x, -.04, zb - .08 - long)], [(.15, .02), (.15, .02), (.03, .02)], 0, up=Y)
    paint.beam([P(-W - .16, -.042, zb + .03), P(W + .16, -.042, zb + .03)], (.06, .045), 0, up=Y)
    runs = [(P(-W + .06, .06, 0), P(-.92, .06, 0)), (P(.92, .06, 0), P(W - .06, .06, 0)),
            (P(-W + .06, .06, 0), P(-W + .06, Y0 - .12, 0)), (P(W - .06, .06, 0), P(W - .06, Y0 - .12, 0))]
    for j, (a, b) in enumerate(runs):
        d = (b - a).normalized()
        out = d.cross(Z)
        lift = Z * (.006 if j > 1 else 0.0)
        paint.beam([a + Z * .9 + lift, b + Z * .9 + lift + d * (.04 if j > 1 else 0)], (.11, .05), 0, up=Z)
        paint.beam([a + Z * .16 + lift, b + Z * .16 + lift], (.08, .05), 0, up=Z)
        for i in range(2):
            p, q = a.lerp(b, i / 2), a.lerp(b, (i + 1) / 2)
            paint.beam([p + out * .018 + Z * .18, q + out * .018 + Z * .88], (.05, .03), 0, up=out)
            paint.beam([p - out * .018 + Z * .88, q - out * .018 + Z * .18], (.05, .03), 0, up=out)
        c = (a + b) / 2
        paint.beam([c + Z * .17, c + Z * .89], (.07, .092), 0, up=out)
    for sx in (-1, 1):
        paint.beam([P(sx * (W - .06), Y0 - .12, 0), P(sx * (W - .06), Y0 - .12, .92)], (.09, .09), 0, up=X)


def picket(paint, a, b, end=True):
    """Cerquinha branca de ripas pontudas, na altura da cintura, com um pilar em cada ponta."""
    d = (b - a).normalized()
    out = d.cross(Z)
    low = .006 if abs(d.y) > .5 else 0.0   # na quina as travessas dos dois lados nao ficam no mesmo plano
    for z in (.28, .72):
        paint.beam([a + Z * (z - low), b + Z * (z - low)], (.08, .035), 0, up=out)
    n = max(2, round((b - a).length / .2))
    for i in range(1, n):
        q = a.lerp(b, i / n) + out * .036
        paint.beam([q - Z * .1, q + Z * .87, q + Z * .97], [(.115, .03), (.115, .03), (.015, .03)], 0, up=out)
    for q in (a, b)[:2 if end else 1]:
        if any((q - k).length < .05 for k in POSTS): continue
        POSTS.append(q.copy())
        paint.beam([q - Z * .3, q + Z * 1.02], (.13, .13), 0, up=X)
        paint.tube([q + Z * 1.02, q + Z * 1.06, q + Z * 1.12, q + Z * 1.17], [.095, .095, .07, .01], 0, n=8)


POSTS = []


def rocker(g, o, c, f, row):
    """Cadeira de balanco virada para f, com almofada."""
    s = f.cross(Z)
    q = lambda a, b, z: c + s * a + f * b + Z * z
    for a in (-.24, .24):
        o.tube([q(a, -.36 + .72 * i / 6, .03 + .05 * ((i - 3) / 3) ** 2) for i in range(7)], .022, 2, n=5)
        g.beam([q(a, .2, .05), q(a, .2, .66)], (.05, .05), 3, up=f)
        g.beam([q(a, -.2, .05), q(a, -.22, .5), q(a, -.32, 1.12)], (.05, .05), 3, up=s)
        g.beam([q(a, .25, .68), q(a, -.25, .68)], (.07, .04), 1, up=Z)
    g.beam([q(-.27, 0, .44), q(.27, 0, .44)], (.46, .04), 1, up=Z)
    for k in range(4):
        a = -.15 + .1 * k
        g.beam([q(a, -.225, .5), q(a, -.31, 1.05)], (.045, .025), 1, up=f)
    g.beam([q(-.27, -.315, 1.08), q(.27, -.315, 1.08)], (.12, .04), 3, up=f)
    o.beam([q(-.21, .01, .485), q(.21, .01, .485)], (.38, .05), row, up=Z)
    o.beam([q(-.18, -.225, .72), q(.18, -.225, .72)], (.3, .05), row, up=(f + Z * .15).normalized())


def yarn(o, c, r, row):
    o.tube([c + Z * (r * h) for h in (-.95, -.6, 0, .6, .95)], [r * .3, r * .8, r, r * .8, r * .3], row, n=9)


def toy_boat(o, c, along_, size=1.0, row=4):
    side = along_.cross(Z)
    o.beam([c - along_ * .14 * size, c + along_ * .08 * size, c + along_ * .17 * size], [(.09 * size, .06 * size), (.09 * size, .06 * size), (.015, .05 * size)], row, up=Z)
    o.tube([c + Z * .02, c + Z * .27 * size], .008, 3, n=4)
    o.beam([c - along_ * .06 * size + Z * .06 * size, c - along_ * .025 * size + Z * .25 * size], [(.12 * size, .008), (.02, .008)], 0, up=side)


def cecily_things(g, o, rnd):
    """Varanda da Cecily (balanco, almofada de renda, novelos), as coisas do Jake do lado, jardim com cerquinha."""
    rocker(g, o, P(-1.75, .82, 0), -Y, 4)
    t = P(-1.1, 1.12, 0)   # banquinha com a almofada de renda e os bilros
    g.tube([t, t + Z * .5], [.05, .04], 3, n=6)
    g.tube([t + Z * .5, t + Z * .54], [.22, .22], 1, n=12)
    o.tube([t + P(-.15, 0, .63), t + P(.15, 0, .63)], .085, 5, n=9)
    o.beam([t + P(0, -.05, .725), t + P(0, -.1, .62), t + P(0, -.125, .5)], (.13, .008), 0, up=-Y)
    for k in range(4):
        q = t + P(-.05 + .034 * k, -.13, .5)
        o.tube([q, q - Z * .07], [.006, .011], 3, n=4)
    b = P(-2.35, 1.18, 0)  # cesto de novelos
    o.tube([b, b + Z * .22], [.15, .19], 7, n=10)
    for k, row in enumerate((4, 5, 0, 3)):
        yarn(o, b + P(.08 * math.cos(k * 1.6), .08 * math.sin(k * 1.6), .25 + .02 * (k % 2)), .075, row)
    s = P(1.62, Y0 - .3, 0)  # banco da direita, com uma manta dobrada
    for sx in (-1, 1):
        g.beam([s + P(sx * .4, 0, 0), s + P(sx * .4, 0, .4)], (.07, .26), 3, up=Y)
    g.beam([s + P(-.52, 0, .425), s + P(.52, 0, .425)], (.32, .05), 1, up=Z)
    for k, row in enumerate((6, 0, 4)):
        o.beam([s + P(.12, 0, .465 + .03 * k), s + P(.42, 0, .465 + .03 * k)], (.27, .028), row, up=Z)
    # Jake, na parede da direita: remo encostado, caixa de ferramentas e um barquinho por acabar
    G = -.45
    f = P(W + .62, 3.5, G)
    o.tube([f, f + P(-.44, .02, 1.75)], .028, 3, n=6)
    o.beam([f + P(-.42, .02, 1.68), f + P(-.47, .02, 1.88), f + P(-.56, .02, 2.25)], [(.05, .03), (.17, .03), (.14, .02)], 5, up=X)
    c = P(W + .52, 2.85, G)
    o.beam([c + Z * .0, c + Z * .2], (.28, .5), 4, up=Y)
    o.tube([c + P(0, -.2, .2), c + P(0, -.2, .32), c + P(0, .2, .32), c + P(0, .2, .2)], .014, 2, n=5)
    c = P(W + .55, 2.1, G)
    for d in (-.18, .18):
        g.beam([c + P(-.18, d, .16), c + P(.18, d, .16)], (.06, .32), 3, up=Z)
    toy_boat(o, c + Z * .36, Y, 1.9, 0)
    for k in range(5):  # lenha entre a chamine e a quina
        y = 5.13 + .17 * (k % 3) + .085 * (k // 3)
        g.tube([P(W + .24, y, G + .08 + .145 * (k // 3)), P(W + .68, y, G + .08 + .145 * (k // 3))], .078, (3, 1)[k % 2], n=7)
    # barquinho no peitoril do sotao
    cx, half, yf, zw, _ = DORMER
    g.beam([P(cx - .4, yf - .2, zw - .8), P(cx + .4, yf - .2, zw - .8)], (.22, .04), 3, up=Z)
    toy_boat(o, P(cx + .02, yf - .21, zw - .745), X, 1.0, 4)


def cecily_dress(paint, g, o, rnd):
    G = -.45
    for x, h, z0, z1 in WIN_FRONT:
        flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)
    y, h, z0, z1 = WIN_RIGHT[0]
    flower_box(o, rnd, P(W, y, 0), Y, X, h, z0 - .27)
    def rose(q, n, s=1.0):
        row = rnd.choice((4, 4, 0))
        u = n.cross(Z if abs(n.z) < .8 else X).normalized()
        v = n.cross(u)
        for r, lift, num, turn in ((.095, .0, 5, 0), (.06, .025, 4, .6)):   # duas voltas de petalas abertas e o miolo
            for k in range(num):
                a = 2 * math.pi * k / num + turn
                d = u * math.cos(a) + v * math.sin(a)
                c = q + n * lift * s
                o.beam([c + d * .01 * s, c + d * r * .6 * s + n * .012 * s, c + d * r * s + n * .035 * s],
                       [(.03 * s, .01), (r * .95 * s, .01), (r * .5 * s, .01)], row, up=(n - d * .35).normalized())
        o.tube([q, q + n * .045 * s, q + n * .065 * s], [.025 * s, .032 * s, .012 * s], row, n=6)
    zb = cz(.06) - .1
    for sx in (-1, 1):  # roseiras subindo nos esteios das pontas
        climb(o, rnd, P(sx * (W - .06), .06, .14), P(sx * (W - .06), .06, zb - .1), r=.12, turns=1.8)
        for k in range(7):
            a = k * 2.3
            n = P(math.cos(a), -abs(math.sin(a)), .2).normalized()
            q = P(sx * (W - .06), .06, .35 + k * .24)
            sprout(q + n * .08, "muda_1", .34, n)
            if k % 2: rose(q + n * .17 + Z * .06, n, .8)
    for x in (-2.3, -1.6, 1.3, 2.0):
        hang(o, rnd, P(x, -.1, zb - .02), rnd.uniform(.25, .4))
    lantern(o, P(.5, .8, cz(.8) - .14), .16)
    # roseira grande na parede da esquerda: trelica alta, tronco grosso e folhas largas cobrindo quase tudo
    x = -W - .1
    for k in range(5):
        g.beam([P(x, 1.85 + k * .38, G), P(x, 1.85 + k * .38, 3.0)], (.05, .035), 3, up=X)
    for k in range(8):
        g.beam([P(x - .034, 1.75, .05 + k * .4), P(x - .034, 3.47, .05 + k * .4)], (.05, .03), 3, up=X)
    for k in range(3):
        y = 2.15 + k * .46
        o.tube([P(x - .06, 2.6 + (y - 2.6) * min(1, i / 3) + .1 * math.sin(i * 1.4 + k * 2), G - .05 + i * .46) for i in range(8)],
               [.055 - .006 * i for i in range(8)], 3, n=6)
    for i in range(12):      # em fileiras desencontradas, mais cheia no meio e com pontas soltas em cima
        for j in range(5):
            if i == 11 and j in (0, 1, 4): continue
            q = P(x - .05, 1.88 + j * .34 + .17 * (i % 2) + rnd.uniform(-.07, .07), -.24 + i * .28 + rnd.uniform(-.05, .05))
            if q.y > 3.4: continue
            n = P(-1, rnd.uniform(-.35, .35), rnd.uniform(-.1, .45)).normalized()
            sprout(q, "muda_%d" % ((i + j) % 2), rnd.uniform(.8, 1.05), n)
            if (i * 2 + j) % 4 == 0: rose(q + n * .19 + P(0, .1, .1), n, 1.3)
    # canteiros dos dois lados da escada e cerquinha em volta
    for sx in (-1, 1):
        a, b = sx * 1.12, sx * (W + .1)
        o.beam([P(a, -.52, G - .02), P(b, -.52, G - .02)], (.6, .16), 2, up=Z)
        for i in range(8):
            q = P(a + (b - a) * (i + .5) / 8, -.86 + .02 * (i % 2), G + .02)
            o.beam([q - X * .1, q + X * .1], (.13, .16 + .02 * (i % 3)), 1, up=Z)
        for i in range(6):
            q = P(a + (b - a) * (i + .5) / 6, -.42 - .2 * (i % 2), G + .062)
            if i in (1, 4): sprout(q, "folhagem", .55)
            else: sprout(q, "flores_%d" % ((i + (0 if sx < 0 else 2)) % 5), rnd.uniform(.75, .95))
        x0, x1 = sx * 1.0, sx * (W + .55)   # a cerca sai do arco, da a volta no jardim e encosta na pedra da casa
        picket(paint, P(x0, -1.7, G), P(x1, -1.7, G))
        picket(paint, P(x1, -1.7, G), P(x1, .5, G))
        picket(paint, P(x1, .5, G), P(sx * (W + .17), .5, G), end=False)
        # arco de rosas na entrada
        for y in (-1.98, -1.42):
            paint.beam([P(x0, y, G - .2), P(x0, y, 1.75)], (.09, .09), 0, up=X)
        for z in (.35, .75, 1.15, 1.5):
            paint.beam([P(x0, -1.98, z), P(x0, -1.42, z)], (.05, .04), 0, up=X)
        for i in range(6):
            q = P(x0 + sx * .06, -1.7 + .14 * (-1) ** i, -.1 + i * .33)
            sprout(q, "muda_%d" % (i % 2), .5, P(sx, .2 * (-1) ** i, .3).normalized())
            if i % 2: rose(q + P(sx * .1, .08, .1), P(sx, 0, .3).normalized())
    for y in (-1.98, -1.42):
        paint.beam([P(-1.2, y, 1.79), P(1.2, y, 1.79)], (.09, .1), 0, up=Z)
    for k in range(7):
        paint.beam([P(-1.05 + .35 * k, -2.14, 1.87), P(-1.05 + .35 * k, -1.26, 1.87)], (.07, .07), 0, up=Z)
    for k in range(9):
        q = P(-1.1 + .275 * k, -1.7 + .2 * (-1) ** k, 1.9)
        sprout(q, "muda_%d" % (k % 2), .55, P(0, .25 * (-1) ** k, 1).normalized())
        if k % 2 == 0: rose(q + P(.1, 0, .09), Z)
    pot(o, rnd, P(1.12, .42, 0))
    pot(o, rnd, P(2.38, 1.2, 0), plant="folhas")


def bed(fu, cl, x0, x1, y0, y1, z, rows, pillows=1):
    """Cama com a cabeceira em y1, no piso de altura z. rows: listras da colcha."""
    for x in (x0 + .05, x1 - .05):
        for yy in (y0 + .05, y1 - .05):
            fu.beam([P(x, yy, z), P(x, yy, z + (.42 if yy < y1 - .1 else .95))], (.09, .09), 3, up=X)
        fu.beam([P(x, y0, z + .3), P(x, y1, z + .3)], (.16, .06), 3, up=X)
    fu.beam([P(x0, y0 + .05, z + .3), P(x1, y0 + .05, z + .3)], (.14, .06), 3, up=Y)
    fu.beam([P(x0 + .02, y1 - .05, z + .68), P(x1 - .02, y1 - .05, z + .68)], (.46, .05), 1, up=Y)
    cl.beam([P(x0 + .1, (y0 + y1) / 2, z + .44), P(x1 - .1, (y0 + y1) / 2, z + .44)], (y1 - y0 - .12, .16), 0, up=Z)
    w = (y1 - y0 - .62) / len(rows)
    for k, row in enumerate(rows):
        yy = y0 + .08 + w * (k + .5)
        cl.beam([P(x0 + .07, yy, z + .535 + .004 * (k % 2)), P(x1 - .07, yy, z + .535 + .004 * (k % 2))], (w, .03), row, up=Z)
    for i in range(pillows):
        c = x0 + (x1 - x0) * (i + .5) / pillows
        cl.beam([P(c - .22, y1 - .29, z + .57), P(c + .22, y1 - .29, z + .57)], (.3, .1), 0, up=Z)


UP = (14, .193, .235, 1.5)   # escada para o quarto do Jake: degraus, espelho, pisada, x do pe (ver ramp em houses.gd)


def cecily_inside(rnd):
    """Dentro: lareira de pedra com o balanco da Cecily, bastidor, novelos, mesa para dois e a cama dela com colcha de
    listras, roca e estante; no fundo, a escada para o quarto do Jake (cecily_attic)."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    wl, fl, fu, cl = m["parede"], m["piso"], m["moveis"], m["pano"]
    room(m, rnd, [(2.5, .36)], .8, 1.5)
    # lareira na parede da esquerda
    fy, x0 = 2.2, -RW
    for s in (-1, 1):
        for k in range(5):
            cl.beam([P(x0, fy + s * .56, .1 + k * .2), P(x0 + .5 + .012 * (k % 2), fy + s * .56, .1 + k * .2)], (.32 + .012 * (k % 2), .188), 1, up=Z)
    cl.beam([P(x0 + .02, fy, .5), P(x0 + .06, fy, .5)], (.9, 1.0), 2, up=Z)
    cl.beam([P(x0 + .24, fy - .4, .02), P(x0 + .24, fy + .4, .02)], (.46, .06), 2, up=Z)
    cl.beam([P(x0 + .74, fy - .75, .025), P(x0 + .74, fy + .75, .025)], (.44, .05), 1, up=Z)
    fu.beam([P(x0 + .3, fy - .9, 1.09), P(x0 + .3, fy + .9, 1.09)], (.62, .14), 3, up=Z)
    k, z = 0, 1.17
    while z < RH:
        h, e = min(.2, RH - z), .012 * (k % 2)
        for a, b in (((-.6, -.05), (-.05, .6)) if k % 2 else ((-.6, -.25), (-.25, .3), (.3, .6))):
            cl.beam([P(x0 + .19, fy + a + .006 + e, z + h / 2), P(x0 + .19, fy + b - .006 - e, z + h / 2)], (.38 + e, h - .012), 1, up=Z)
        z += .2
        k += 1
    cl.beam([P(x0 + .18, fy, 1.17), P(x0 + .18, fy, RH - .01)], (1.1, .3), 2, up=X)
    for s in (-1, 1):  # lenha e fogo
        fu.tube([P(x0 + .24, fy + s * .24, .09), P(x0 + .3, fy - s * .2, .13 + .03 * s)], .05, 3, n=6)
    for dy, h, row in ((-.13, .3, 4), (.0, .42, 3), (.13, .27, 4), (.05, .22, 0)):
        q = P(x0 + .27 + .03 * (row == 0), fy + dy, .12)
        cl.tube([q, q + Z * h * .35, q + Z * h * .7, q + Z * h], [.05, .075, .045, .006], row, n=6)
    cl.tube([P(x0 + .27, fy, 1.02), P(x0 + .27, fy, .78)], .01, 2, n=4)   # panela pendurada
    cl.tube([P(x0 + .27, fy, h) for h in (.56, .6, .7, .78)], [.08, .13, .14, .11], 2, n=10)
    top = P(x0 + .36, fy, 1.16)
    cl.beam([top + Y * -.72 + Z * .005, top + Y * .72 + Z * .005], (.3, .01), 0, up=Z)       # paninho de renda na prateleira
    for i in range(12):
        q = P(x0 + .618, fy - .66 + .12 * i, 1.16)
        cl.beam([q, q - Z * .1], [(.11, .008), (.02, .008)], 0, up=X)
    cl.beam([top + Z * .01, top + Z * .28], (.2, .12), 3, up=X)                                # relogio
    cl.tube([top + P(.062, 0, .18), top + P(.07, 0, .18)], .07, 0, n=12)
    for s in (-1, 1):
        cl.tube([top + P(0, s * .4, .01), top + P(0, s * .4, .05)], [.05, .02], 3, n=8)
        cl.tube([top + P(0, s * .4, .05), top + P(0, s * .4, .2)], .02, 0, n=6)
    ring = P(x0 + .41, fy, 1.95)                                                               # bordado no aro
    cl.tube([ring, ring + X * .012], .27, 0, n=16)
    cl.tube([ring + X * .015 + Y * .27 * math.cos(a * math.pi / 8) + Z * .27 * math.sin(a * math.pi / 8) for a in range(16)], .02, 3, n=5, closed=True)
    for a in range(5):
        q = ring + X * .014 + Y * .1 * math.cos(a * 1.257) + Z * .1 * math.sin(a * 1.257)
        cl.tube([q, q + X * .01], .05, 4, n=7)
    cl.tube([ring + X * .014, ring + X * .03], .045, 3, n=7)
    # tapete redondo, balanco virado para o fogo, cesto e bastidor
    c = P(-1.75, 2.2, 0)
    for r, row, h in ((.95, 4, .006), (.75, 0, .01), (.55, 5, .014), (.3, 0, .018)):
        cl.tube([c, c + Z * h], r, row, n=20)
    rocker(fu, cl, P(-1.75, 1.95, .018), (-X + Y * .15).normalized(), 5)
    b = P(-1.95, 2.95, 0)
    cl.tube([b, b + Z * .26], [.17, .22], 7, n=10)
    for k, row in enumerate((4, 5, 0, 3, 6)):
        yarn(cl, b + P(.1 * math.cos(k * 1.3), .1 * math.sin(k * 1.3), .29 + .02 * (k % 2)), .085, row)
    e = P(-.55, 3.3, 0)  # bastidor de pe com o bordado
    for s in (-1, 1):
        fu.beam([e + P(s * .42, 0, 0), e + P(s * .42, 0, 1.15)], (.05, .05), 3, up=Y)
        fu.beam([e + P(s * .42, -.22, .03), e + P(s * .42, .22, .03)], (.06, .06), 3, up=Z)
    for h in (.5, 1.1):
        fu.beam([e + P(-.46, -.01, h), e + P(.46, -.01, h)], (.06, .06), 3, up=Y)
    cl.beam([e + P(-.38, 0, .8), e + P(.38, 0, .8)], (.56, .012), 0, up=Y)
    for i, (dx, dz, row) in enumerate(((-.22, .72, 5), (-.05, .7, 5), (.12, .72, 5), (.0, .9, 4), (.24, .92, 3), (-.22, .93, 6))):
        for s in (-1, 1):
            q = e + P(dx, s * .009, dz)
            cl.tube([q, q + Y * s * .008], .06, row, n=7)
    # mesa para dois junto da janela da direita
    t = P(2.45, 1.5, 0)
    fu.tube([t, t + Z * .7], [.07, .06], 3, n=8)
    fu.tube([t + Z * .02, t + Z * .06], [.32, .3], 3, n=10)
    fu.tube([t + Z * .7, t + Z * .75], [.55, .55], 1, n=16)
    cl.tube([t + Z * .75, t + Z * .76], .42, 0, n=16)
    cl.tube([t + Z * h for h in (.76, .8, .9, .94)], [.07, .1, .09, .04], 5, n=9)        # bule
    cl.tube([t + P(.08, 0, .83), t + P(.17, 0, .92)], [.025, .015], 5, n=5)
    for s in (-1, 1):
        cl.tube([t + P(-.1, s * .28, .76), t + P(-.1, s * .28, .83)], [.035, .05], 0, n=8)
        ch, f = t + P(0, s * .85, 0), Y * -s
        for a in (-1, 1):
            for d in (-1, 1):
                fu.beam([ch + X * a * .17 + f * d * .17, ch + X * a * .17 + f * d * .17 + Z * (.43 if d > 0 else .92)], (.05, .05), 3, up=X)
        fu.beam([ch - X * .22 + Z * .445, ch + X * .22 + Z * .445], (.44, .05), 1, up=Z)
        cl.beam([ch - X * .17 + Z * .485, ch + X * .17 + Z * .485], (.34, .035), 4, up=Z)
        fu.beam([ch - f * .17 - X * .22 + Z * .82, ch - f * .17 + X * .22 + Z * .82], (.18, .035), 3, up=f)
    # cama da Cecily e a mesinha, na direita do fundo
    bed(fu, cl, RW - 1.25, RW - .06, 2.95, 4.95, 0, (0, 4, 0, 5, 0, 4))
    n = P(RW - .35, 5.35, 0)
    fu.beam([n, n + Z * .5], (.42, .42), 3, up=Y)
    fu.beam([n + Z * .5, n + Z * .55], (.48, .48), 1, up=Y)
    cl.tube([n + Z * .55, n + Z * .58, n + Z * .7], [.07, .03, .02], 3, n=8)
    cl.tube([n + Z * .68, n + Z * .88], [.13, .08], 0, n=10)
    # guarda-louca na parede da frente, a direita da porta
    h = P(1.35, .22, 0)
    fu.beam([h, h + Z * .85], (.95, .4), 3, up=Y)
    fu.beam([h + Z * .85, h + Z * .9], (1.0, .44), 1, up=Y)
    for zz in (1.25, 1.6):
        fu.beam([h + P(-.46, -.06, zz), h + P(.46, -.06, zz)], (.26, .03), 3, up=Z)
        for k in range(4):
            q = h + P(-.33 + k * .22, -.03, zz + .015)
            cl.tube([q, q + Z * (.13 + .03 * (k % 2))], .06, (5, 0, 4, 6)[(k + (zz > 1.3)) % 4], n=8)
    for s in (-1, 1):
        fu.beam([h + P(s * .47, -.06, .9), h + P(s * .47, -.06, 1.75)], (.04, .28), 3, up=Y)
    # escada para cima, encostada na parede do fundo, fechada de tabuas em pe por baixo, com um armario
    n, rise, run, foot = UP
    for i in range(n):
        x, tp = foot - run * (i + .5), rise * (i + 1)
        wl.beam([P(x, 5.17 + .004 * (i % 2), (tp - .03) / 2), P(x, RD + .02, (tp - .03) / 2)], (run - .004, tp - .03), rnd.choice((2, 4, 5)), up=Z)
        fu.beam([P(x + .015, 5.12, tp - .015), P(x + .015, RD - .01, tp - .015)], (run + .03, .03), 1, up=Z)
    x = foot - run * n
    k = 0
    while x > -RW + .01:
        w = min(.3, x + RW)
        wl.beam([P(x - w / 2, 5.17 + .004 * (k % 2), RH / 2), P(x - w / 2, RD + .02, RH / 2)], (w - .004, RH - .02), rnd.choice((2, 4, 5)), up=Z)
        x -= w
        k += 1
    slope = rise / run
    line = lambda x: (foot - x) * slope
    for i in range(0, n - 3, 3):
        x = foot - run * (i + .5)
        fu.beam([P(x, 5.2, rise * (i + 1)), P(x, 5.2, line(x) + .95)], (.06, .06), 3, up=X)
    fu.beam([P(foot - .1, 5.2, line(foot - .1) + .95), P(foot - run * 9.8, 5.2, line(foot - run * 9.8) + .95)], (.08, .07), 3, up=Y)
    c = P(-1.45, 5.15, 0)
    fu.beam([c + Z * .08, c + Z * 1.75], (.8, .05), 1, up=Y)
    for z in (.4, 1.4):
        fu.beam([c + P(-.36, -.035, z), c + P(.36, -.035, z)], (.1, .03), 3, up=Y)
    cl.tube([c + P(.3, -.02, .95), c + P(.3, -.07, .95)], [.02, .03], 3, n=6)
    # estante de livros e rendas na parede da esquerda
    s = P(-RW + .17, 4.2, 0)
    for d in (-.6, .6):
        fu.beam([s + Y * d, s + Y * d + Z * 1.8], (.05, .32), 3, up=X)
    for z in (.1, .62, 1.14, 1.77):
        fu.beam([s + P(0, -.575, z), s + P(0, .575, z)], (.3, .04), 3, up=Z)
    for j, z in enumerate((.12, .64, 1.16)):
        y = -.52
        while y < (.2 if j == 1 else .45):
            w, h = rnd.uniform(.05, .08), rnd.uniform(.26, .38)
            cl.beam([s + P(.02, y + w / 2, z), s + P(.02, y + w / 2, z + h)], (w - .006, .22), rnd.choice((4, 5, 6, 3, 0)), up=X)
            y += w
    yarn(cl, s + P(.02, .36, .74), .09, 4)
    # roca de fiar
    r = P(-2.2, 4.35, 0)
    for a, b in (((-.3, -.12), (-.2, -.05)), ((-.3, .12), (-.2, .05)), ((.42, 0), (.3, 0))):
        fu.beam([r + P(a[0], a[1], 0), r + P(b[0], b[1], .42)], (.05, .05), 3, up=Y)
    fu.beam([r + P(-.38, 0, .45), r + P(.48, 0, .45)], (.2, .06), 1, up=Z)
    hub = r + P(.2, 0, .85)
    for d in (-.09, .09):
        fu.beam([r + P(.2, d, .46), hub + Y * d], (.05, .035), 3, up=Y)
    fu.tube([hub + P(.34 * math.cos(a * math.pi / 8), 0, .34 * math.sin(a * math.pi / 8)) for a in range(16)], .026, 3, n=5, closed=True)
    for k in range(4):
        a = k * math.pi / 4
        d = P(math.cos(a), 0, math.sin(a)) * .33
        fu.tube([hub - d, hub + d], .013, 1, n=5)
    fu.tube([r + P(-.28, 0, .47), r + P(-.28, 0, .95)], .018, 3, n=5)
    cl.tube([r + P(-.28, 0, z) for z in (.85, .92, 1.05, 1.16)], [.03, .085, .075, .015], 0, n=8)
    finish_room("cecily", m)


def cecily_attic(rnd):
    """O quarto do Jake, no segundo andar (outra sala no jogo): teto inclinado, vao da escada no piso, janela do sotao com a
    bancada de barquinhos, mapa do mundo com a rota, luneta apontada para fora, cama e mala pronta."""
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    wl, fl, fu, cl, li = m["parede"], m["piso"], m["moveis"], m["pano"], m["janela"]
    keep = RW, RD, RH
    w, dep, knee, sl = 3.0, 5.4, .94, 1.04
    globals().update(RW=w, RD=dep, RH=knee)
    HX0, HX1, HY0, HY1 = -1.5, 1.1, 3.3, 4.3   # o vao da escada
    mid = dep / 2
    inner_wall(wl, rnd, P(-w, 0, 0), P(w, 0, 0), Y)
    inner_wall(wl, rnd, P(w, dep, 0), P(-w, dep, 0), -Y)
    # oitoes: fileiras cortadas na inclinacao do teto, com a janela
    edge = lambda z: max(0.0, (z - knee) / sl)
    for sx, wy in ((-1, 1.35), (1, 2.2)):
        n, k = X * -sx, 0
        while k * .235 < knee + mid * sl - .02:
            z0, z1 = k * .235, min((k + 1) * .235, knee + mid * sl)
            k += 1
            row = rnd.choice((2, 4, 5))
            a0, a1 = edge(z0), min(edge(z1), mid)
            segs = [((a0, a1), (dep - a0, dep - a1))]
            if z1 > 1.03 and z0 < 1.79:
                segs = [((a0, a1), (wy - .38,) * 2), ((wy + .38,) * 2, (dep - a0, dep - a1))]
            for (b0, t0), (b1, t1) in segs:
                u = lambda y: y / B.TILE + k * .37
                quad(wl, [P(sx * w, b0, z0), P(sx * w, b1, z0), P(sx * w, t1, z1), P(sx * w, t0, z1)],
                     [(u(b0), tv(row, 1)), (u(b1), tv(row, 1)), (u(t1), tv(row, 0)), (u(t0), tv(row, 0))], n)
        inner_window(cl, li, P(sx * w, wy, 0), Y, n, .38, 1.02, 1.80)
    # teto inclinado (some quando a camera olha de cima) e o nicho da janela do sotao
    NX, NZ = .75, 2.0
    for front in (True, False):
        k = 0
        while k * .235 * sl < mid * sl - .01:
            y0, y1 = k * .235, min((k + 1) * .235, mid)
            k += 1
            f = (lambda y: y) if front else (lambda y: dep - y)
            for xa, xb in (((-w, -NX), (NX, w)) if front and y0 < (NZ - knee) / sl else ((-w, w),)):
                row = rnd.choice((2, 4, 5))
                quad(wl, [P(xa, f(y0), knee + y0 * sl), P(xb, f(y0), knee + y0 * sl), P(xb, f(y1), knee + y1 * sl), P(xa, f(y1), knee + y1 * sl)],
                     [(xa / B.TILE, tv(row, 1)), (xb / B.TILE, tv(row, 1)), (xb / B.TILE, tv(row, 0)), (xa / B.TILE, tv(row, 0))], P(0, 1 if front else -1, -1))
    for k in range(5):
        z0, z1 = knee + k * .212, knee + (k + 1) * .212
        for xa, xb in (((-NX, -.42), (.42, NX)) if z0 < 1.76 else ((-NX, NX),)):
            row = rnd.choice((2, 4, 5))
            quad(wl, [P(xa, 0, z0), P(xb, 0, z0), P(xb, 0, z1), P(xa, 0, z1)],
                 [(xa / B.TILE, tv(row, 1)), (xb / B.TILE, tv(row, 1)), (xb / B.TILE, tv(row, 0)), (xa / B.TILE, tv(row, 0))], Y)
        for sx in (-1, 1):
            quad(wl, [P(sx * NX, 0, z0), P(sx * NX, (z0 - knee) / sl + .001, z0), P(sx * NX, (z1 - knee) / sl, z1), P(sx * NX, 0, z1)],
                 [(0, tv(4, 1)), ((z0 - knee) / B.TILE, tv(4, 1)), ((z1 - knee) / B.TILE, tv(4, 0)), (0, tv(4, 0))], X * -sx)
    e0, e1 = (NZ - knee) / sl, .235 * 5    # forro do nicho, da janela ate a primeira fileira inteira do teto
    quad(wl, [P(-NX, 0, NZ), P(NX, 0, NZ), P(NX, e1, knee + e1 * sl), P(-NX, e1, knee + e1 * sl)],
         [(0, tv(4, 1)), (1, tv(4, 1)), (1, tv(4, 0)), (0, tv(4, 0))], -Z)
    for sx in (-1, 1):
        quad(wl, [P(sx * NX, 0, NZ - .001), P(sx * NX, e0, NZ - .001), P(sx * NX, e1, knee + e1 * sl), P(sx * NX, e1 * .5, (NZ + knee + e1 * sl) / 2)],
             [(0, tv(4, 1)), (.6, tv(4, 1)), (.7, tv(4, 0)), (.3, tv(4, .5))], X * -sx)
    inner_window(cl, li, P(0, 0, 0), X, Y, .42, 1.02, 1.80)
    # rodape e piso, com o vao da escada
    for a, b, n in ((P(-w, dep, 0), P(w, dep, 0), -Y), (P(-w, 0, 0), P(-w, dep, 0), X), (P(w, 0, 0), P(w, dep, 0), -X), (P(-w, 0, 0), P(w, 0, 0), Y)):
        inner_flat(wl, (a + b) / 2, (b - a).normalized(), n, (b - a).length / 2, 0, .1, .012, 2)
    for ya, yb, runs in ((-.05, HY0, ((-w - .05, w + .05),)), (HY0, HY1, ((-w - .05, HX0), (HX1, w + .05))), (HY1, dep + .05, ((-w - .05, w + .05),))):
        num = round((yb - ya) / .23)
        for i in range(num):
            y = ya + (yb - ya) * (i + .5) / num
            for xa, xb in runs:
                fl.beam([P(xa, y, -.035), P(xb, y, -.035)], ((yb - ya) / num - .01, .07), rnd.choice((0, 1, 2, 4)))
    _, rise, run, _ = UP
    for i in range(10):
        x = HX0 + run * (i + .5)
        fu.beam([P(x, HY0 + .01, -rise * (i + 1) - .02), P(x, HY1 - .01, -rise * (i + 1) - .02)], (run + .02, .04), 1, up=Z)
        fu.beam([P(HX0 + run * i + .01, HY0 + .02, -rise * (i + .5) - .01), P(HX0 + run * i + .01, HY1 - .02, -rise * (i + .5) - .01)], (.02, rise - .02), 3, up=Z)
    for k in range(9):
        z, row = -.19 - k * .235, rnd.choice((2, 4, 5))
        for y in (HY0 - .03, HY1 + .03):
            wl.beam([P(HX0 - .02, y, z), P(HX1 + .02, y, z)], (.23, .05 + .008 * (k % 2)), row, up=Y)
        wl.beam([P(HX1 + .03, HY0, z), P(HX1 + .03, HY1, z)], (.23, .05 + .008 * (k % 2)), row, up=X)
    # guarda-corpo em volta do vao
    pts = [P(HX0, HY0 - .04, 0), P(HX1 + .04, HY0 - .04, 0), P(HX1 + .04, HY1 + .04, 0), P(HX0, HY1 + .04, 0)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        o = .005 * (i == 1)
        fu.beam([a + Z * (.8 + o), b + Z * (.8 + o)], (.09, .05), 3, up=Z)
        num = round((b - a).length / .26)
        for j in range(1, num):
            q = a.lerp(b, j / num)
            fu.beam([q, q + Z * .79], (.045, .045), 1, up=X)
    for q in pts:
        fu.beam([q - Z * .02, q + Z * .92], (.1, .1), 3, up=X)
        fu.tube([q + Z * .92, q + Z * .97, q + Z * 1.02], [.065, .055, .015], 3, n=8)
    # bancada na janela do sotao, com o barco em construcao, e o banquinho
    for sx in (-1, 1):
        fu.beam([P(sx * .6, .3, 0), P(sx * .6, .3, .7)], (.07, .44), 3, up=X)
    fu.beam([P(-.7, .33, .725), P(.7, .33, .725)], (.56, .05), 1, up=Z)
    toy_boat(cl, P(-.1, .32, .815), X, 2.0, 0)
    for k, row in enumerate((4, 5, 3)):
        q = P(.42 + .09 * k, .42 - .08 * (k % 2), .75)
        cl.tube([q, q + Z * .1], [.035, .035], row, n=8)
    cl.beam([P(-.6, .2, .76), P(-.4, .3, .76)], (.05, .02), 2, up=Z)
    q = P(.05, .95, 0)
    fu.tube([q, q + Z * .42], [.05, .04], 3, n=6)
    fu.tube([q + Z * .42, q + Z * .47], [.21, .21], 1, n=12)
    # mapa do mundo no oitao da esquerda, com a rota, e a prateleira de barquinhos embaixo
    mp = P(-w + .02, 3.0, 1.75)
    fu.beam([mp - Y * .72, mp + Y * .72], (.92, .025), 3, up=X)
    cl.beam([mp - Y * .66 + X * .02, mp + Y * .66 + X * .02], (.8, .012), 5, up=X)
    for dy, dz, ww, h, row in ((-.42, .15, .26, .2, 6), (-.36, -.02, .12, .16, 6), (-.3, -.2, .16, .22, 3), (.02, .2, .2, .13, 6), (.06, -.03, .22, .3, 3),
                               (.36, .18, .38, .24, 6), (.4, .0, .14, .16, 3), (.5, -.22, .18, .12, 3)):
        q = mp + P(.03, dy, dz)
        cl.beam([q - Y * ww / 2, q, q + Y * ww / 2], [(h * .5, .008), (h, .008), (h * .6, .008)], row, up=X)
    for i in range(7):
        q = mp + P(.036, -.24 + .08 * i, -.06 + .05 * math.sin(i))
        cl.tube([q, q + X * .006], .014, 4, n=5)
    fu.beam([P(-w + .13, 2.3, 1.0), P(-w + .13, 3.7, 1.0)], (.24, .035), 1, up=Z)
    for k, row in enumerate((4, 0, 5)):
        toy_boat(cl, P(-w + .14, 2.55 + k * .45, 1.05), Y, .95, row)
    # luneta no tripe, apontada para a janela da esquerda
    q = P(-2.15, 1.35, 0)
    for k in range(3):
        a = k * 2.094
        fu.tube([q + P(.26 * math.cos(a), .26 * math.sin(a), 0), q + Z * 1.05], [.022, .018], 3, n=5)
    cl.tube([q + P(.3, 0, .98), q + P(.05, 0, 1.08), q + P(.05, 0, 1.08), q + P(-.35, 0, 1.22)], [.035, .035, .05, .05], 3, n=9)
    # cama encostada no oitao da direita, tapete, bau, mala pronta e o remo
    bed(fu, cl, w - 1.1, w - .06, 2.95, 4.95, 0, (5, 5, 0, 5, 5))
    for k, row in enumerate((6, 0, 6, 0, 6)):
        cl.beam([P(-1.0 + k * .4, 1.6, .006), P(-1.0 + k * .4, 2.6, .006)], (.4, .012), row, up=Z)
    c = P(1.95, .55, 0)
    fu.beam([c, c + Z * .4], (.8, .45), 3, up=Y)
    fu.beam([c + Z * .4, c + Z * .48], (.84, .49), 4, up=Y)
    cl.coil(c + Z * .53, Z, .14, .024, 3, .05, n=9)
    c = P(-2.45, 4.75, 0)
    cl.beam([c, c + Z * .46], (.62, .2), 4, up=Y)
    for s in (-.18, .18):
        cl.beam([c + P(s, 0, -.0) + Z * .004, c + P(s, 0, .468)], (.05, .212), 3, up=Y)
    cl.tube([c + P(-.1, 0, .46), c + P(-.08, 0, .53), c + P(.08, 0, .53), c + P(.1, 0, .46)], .014, 2, n=5)
    finish_room("cecily_sotao", m)
    globals().update(RW=keep[0], RD=keep[1], RH=keep[2])


def house(name, rnd, things):
    use(name)
    parts = ("estrutura", "paredes", "oitao", "piso", "telhado", "beiral", "janela", "porta", "objetos")
    m = {k: S.Mesh() for k in parts + (("pedra",) if KIND != "palafita" else ("estacas",))}
    g = m["estrutura"]
    globals()["LEAF"] = m["porta"]
    if KIND == "cottage":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(g)
        cottage_body(m, rnd)
        roof(m, rnd)
        chimney(m["pedra"], rnd, -1.35, Y1 - 1.3)
        porch(m, rnd)
        things(g, m["objetos"], rnd)
    elif KIND == "cecily":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(g)
        cecily_body(m, rnd)
        cecily_roof(m, rnd)
        dormer(m, rnd)
        stone_stack(m["pedra"], rnd, 4.4)
        cecily_porch(m, rnd)
        things(g, m["objetos"], rnd)
    else:
        stilts(g, m["piso"], m["estacas"], rnd)
        (shed_frame if SHED else frame)(g)
        railing(g)
        stairs(g)
        (shed_body if SHED else body)(m, rnd)
        (shed_roof if SHED else roof)(m, rnd)
        things(g, m["objetos"], rnd)
    PLANTS.clear()
    SOIL.clear()
    if KIND == "cecily":
        cecily_dress(m["janela"], g, m["objetos"], rnd)
    else:
        dress(name, g, m["objetos"], rnd)
    potted(name)
    for c in SOIL:   # terra por cima da borda do vaso (a borda e fechada): madeira escura da casa
        g.tube([c, c + Z * .008], [.135, .135], 3, n=10)
    if LEAN:  # casa velha: tudo acima do piso pende para um lado (as estacas e o piso continuam no prumo)
        for k, mesh in m.items():
            if k in ("estacas", "piso", "pedra"): continue
            for v in mesh.bm.verts:
                if v.co.z > 0:
                    v.co.x += LEAN * v.co.z
    every = list(m.values())
    for k, mesh in m.items():
        ob = B.finish(mesh, name if k == "estrutura" else name + "_" + k, [o for o in every if o is not mesh])
        S.mark(ob)
        if k == "porta":  # a origem fica na dobradica
            hinge = P(DOOR[0], Y0 - .02, 0)
            ob.data.transform(Matrix.Translation(-hinge))
            ob.location = hinge


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("houses")
    load_species()
    rnd = random.Random(53)
    random.seed(53)
    house("marina", rnd, marina_things)
    marina_inside(rnd)
    house("jonah", rnd, jonah_things)
    jonah_inside(rnd)
    house("rook", rnd, rook_things)
    rook_inside(rnd)
    house("barlow", rnd, barlow_things)
    barlow_inside(rnd)
    house("cecily", rnd, cecily_things)
    cecily_inside(rnd)
    cecily_attic(rnd)
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "houses.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK houses")
