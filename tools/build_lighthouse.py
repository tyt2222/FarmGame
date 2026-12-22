"""Gera game/assets/lighthouse.glb: o farol da ilhota e o seu interior, que fica a parte (outra "dimensao").
Uso: blender -b --factory-startup -P tools/build_lighthouse.py

Origem no meio da torre, no chao; a porta fica em -Y (vira +Z no Godot).
Por fora: farol_fora (casca), farol_vidro, farol_porta (origem na dobradica), farol_topo (balcao, grade, parapeito),
farol_telhado (verga e cupula: some quando se esta na sala de cima), farol_piso (piso da sala com o alcapao), farol_pedestal,
farol_lente, farol_base, farol_rochas e farol_colisao (base e piso da sala).
Por dentro: int_parede, int_janela, int_escada, int_piso, int_coluna, int_objetos e int_colisao (chao, rampa da escada, patamar).
As medidas estao repetidas em lighthouse.gd.
"""
import math, os, random, sys
import bpy
from mathutils import Matrix, Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S

P = lambda x, y, z: V((x, y, z))
Z = V((0, 0, 1))
ring = lambda r, a, z: P(r * math.cos(a), r * math.sin(a), z)
R0, R1 = 1.75, 1.5           # raio de fora da torre no pe e no alto
WALL = .25
Z0, ZT = .22, 11.0           # piso de baixo (em cima da base) e piso da sala de cima
DOOR = (math.radians(-90), .48, Z0, Z0 + 1.95)
WINDOWS = [(math.radians(-55), .22, 2.85, 3.55), (math.radians(-125), .22, 5.25, 5.95), (math.radians(-80), .22, 7.65, 8.35),
           (math.radians(95), .22, 3.0, 3.7), (math.radians(-110), .22, 9.95, 10.6), (math.radians(70), .22, 7.8, 8.5)]
OPENINGS = [DOOR] + WINDOWS
BANDS = [(Z0, 1.6, 0), (1.6, 2.4, 4), (2.4, 4.0, 0), (4.0, 4.8, 4), (4.8, 6.4, 0), (6.4, 7.2, 4), (7.2, 8.8, 0), (8.8, 9.6, 4), (9.6, ZT, 0)]
ROOM, SILL, LINTEL = 1.6, ZT + .42, ZT + 1.95
DOME = LINTEL + .2
GALLERY = 2.6
COURSE = .2                  # fiadas da parede: a textura fica com a mesma densidade de pixel do resto do jogo
GAP = math.radians(-90)      # vao no vidro para sair ao balcao
HATCH = (math.radians(-90), .95)
# interior: mais largo que a torre (e outra dimensao), 3 voltas de escada
RI, HI = 2.2, 6.16
RISE, PER_TURN = .14, 16    # 2,24 m por volta: em cima da porta a escada ja passa da verga
STEPS = round(HI / RISE)
START = math.radians(-65)
DA = 2 * math.pi / PER_TURN
COLUMN = .22


def r_out(z):
    return R0 + (R1 - R0) * min(1, max(0, (z - Z0) / (ZT - Z0)))


def stair_z(a):
    """Altura da rampa (o meio de cada degrau) no angulo a, ja desenrolado."""
    return ((a - START) / DA + .5) * RISE


def face(g, pts, uvs, want):
    """Poligono com a frente para want (as normais nao sao recalculadas)."""
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
    if n.dot(want) < 0:
        pts, uvs = pts[::-1], uvs[::-1]
    f = g.bm.faces.new([g.bm.verts.new(p) for p in pts])
    for l, c in zip(f.loops, uvs):
        l[g.uv].uv = c


def row_v(row, t):
    return 1 - (row + .06 + .88 * min(1, max(0, t))) / 8


def board(g, r0, r1, a0, a1, z, depth, row, seed=0, along="arc", n=3):
    """Tabua (ou bloco) em setor de anel. A linha da textura corre no comprimento: along="arc" (em volta) ou "radial"
    (do meio para fora), e cobre a largura uma vez so; nas faces de pe cobre a altura. Sem pixel esticado de ponta a ponta."""
    angs = [a0 + (a1 - a0) * q / n for q in range(n + 1)]
    zb = z - depth
    sh = seed * .37
    rm = (r0 + r1) / 2
    def top_uv(r, a):
        if along == "arc":
            return (a * rm / B.TILE + sh, row_v(row, (r - r0) / (r1 - r0)))
        return (r / B.TILE + sh, row_v(row, (a - a0) / (a1 - a0)))
    side_v = lambda zz: row_v(row, (zz - zb) / depth)
    for q in range(n):
        b0, b1 = angs[q], angs[q + 1]
        bm = (b0 + b1) / 2
        out = P(math.cos(bm), math.sin(bm), 0)
        for zz, want in ((z, Z), (zb, -Z)):
            pts = [ring(r0, b0, zz), ring(r1, b0, zz), ring(r1, b1, zz), ring(r0, b1, zz)]
            face(g, pts, [top_uv(r0, b0), top_uv(r1, b0), top_uv(r1, b1), top_uv(r0, b1)], want)
        for r, want in ((r1, out), (r0, -out)):
            if r < .01:
                continue
            pts = [ring(r, b0, zb), ring(r, b1, zb), ring(r, b1, z), ring(r, b0, z)]
            face(g, pts, [(b0 * r / B.TILE + sh, side_v(zb)), (b1 * r / B.TILE + sh, side_v(zb)), (b1 * r / B.TILE + sh, side_v(z)), (b0 * r / B.TILE + sh, side_v(z))], want)
    for a, sgn in ((a0, -1), (a1, 1)):
        t = P(-math.sin(a), math.cos(a), 0) * sgn
        pts = [ring(r0, a, zb), ring(r1, a, zb), ring(r1, a, z), ring(r0, a, z)]
        face(g, pts, [(r0 / B.TILE + sh, side_v(zb)), (r1 / B.TILE + sh, side_v(zb)), (r1 / B.TILE + sh, side_v(z)), (r0 / B.TILE + sh, side_v(z))], t)


def inside_opening(a, z, r, openings):
    for c, half, z0, z1 in openings:
        if abs(math.atan2(math.sin(a - c), math.cos(a - c))) < half / r and z0 < z < z1:
            return True
    return False


def shell(g, rf, outward, openings, zs, row_of, t_of, shift=lambda zm: 0):
    """Casca de cilindro (raio rf(z)) com buracos; outward: normais para fora, senao para dentro."""
    breaks = sorted({2 * math.pi * i / 40 for i in range(40)} | {(c + s * half / rf((z0 + z1) / 2)) % (2 * math.pi) for c, half, z0, z1 in openings for s in (-1, 1)})
    zs = sorted(set(zs) | {z for o in openings for z in o[2:]})
    for i, a0 in enumerate(breaks):
        a1 = breaks[(i + 1) % len(breaks)] + (2 * math.pi if i == len(breaks) - 1 else 0)
        for z0, z1 in zip(zs, zs[1:]):
            zm, am = (z0 + z1) / 2, (a0 + a1) / 2
            if inside_opening(am, zm, rf(zm), openings):
                continue
            pts = [ring(rf(z), a, z) for a, z in ((a0, z0), (a1, z0), (a1, z1), (a0, z1))]
            row = row_of(zm)
            u0, u1 = a0 * R0 / B.TILE + shift(zm), a1 * R0 / B.TILE + shift(zm)
            v0, v1 = row_v(row, t_of(z0, zm)), row_v(row, t_of(z1, zm))
            face(g, pts, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], P(math.cos(am), math.sin(am), 0) * (1 if outward else -1))


def courses(z0, z1):
    return [z0 + COURSE * k for k in range(int((z1 - z0) / COURSE) + 1)] + [z1]


def course_t(base, top):
    """Posicao dentro da fiada (0..1) e o deslocamento em u de cada fiada, para nao repetir o desenho em coluna."""
    def t(z, zm):
        c0 = base + math.floor((zm - base) / COURSE) * COURSE
        return (z - c0) / (min(c0 + COURSE, top) - c0)
    return t, lambda zm: math.floor((zm - base) / COURSE) * .37


def reveals(g):
    """Os lados de cada buraco da casca de fora, ate o meio da parede (ali ficam o vidro e a porta)."""
    mid = lambda z: r_out(z) - WALL * .6
    for c, half, z0, z1 in OPENINGS:
        r = r_out((z0 + z1) / 2)
        for s in (-1, 1):
            a = c + s * half / r
            pts = [ring(f(z), a, z) for f, z in ((r_out, z0), (mid, z0), (mid, z1), (r_out, z1))]
            face(g, pts, [(0, row_v(0, 0)), (.1, row_v(0, 0)), (.1, row_v(0, 1)), (0, row_v(0, 1))], P(-math.sin(a), math.cos(a), 0) * -s)
        for k in range(4):
            a0, a1 = c - half / r + 2 * half / r * k / 4, c - half / r + 2 * half / r * (k + 1) / 4
            for z, want in ((z0, Z), (z1, -Z)):
                if z <= Z0 + .01:
                    continue
                pts = [ring(f(z), a, z) for f, a in ((r_out, a0), (r_out, a1), (mid, a1), (mid, a0))]
                face(g, pts, [(0, row_v(1, 0)), (.1, row_v(1, 0)), (.1, row_v(1, .3)), (0, row_v(1, .3))], want)


def frames(g):
    """Molduras verde-escuras em volta das janelas e da porta, por fora."""
    for c, half, z0, z1 in OPENINGS:
        r = r_out((z0 + z1) / 2)
        a0, a1 = c - half / r, c + half / r
        pt = lambda a, z: ring(r_out(z) + .025, a, z)
        for a in (a0, a1):
            g.beam([pt(a, z0 - (0 if z0 <= Z0 + .01 else .05)), pt(a, z1 + .05)], (.07, .05), 6, up=P(math.cos(a), math.sin(a), 0))
        g.beam([pt(a0 + (a1 - a0) * k / 4, z1 + .05) for k in range(5)], (.07, .07), 6, up=Z)
        if z0 > Z0 + .01:
            g.beam([pt(a0 + (a1 - a0) * k / 4, z0 - .04) for k in range(5)], (.10, .05), 6, up=Z)


def glass(g):
    for c, half, z0, z1 in WINDOWS:
        r = r_out((z0 + z1) / 2)
        rm = r - WALL * .6
        pts = [ring(rm, c - half / r, z0), ring(rm, c + half / r, z0), ring(rm, c + half / r, z1), ring(rm, c - half / r, z1)]
        face(g, pts, [(0, 0), (1, 0), (1, 1), (0, 1)], P(math.cos(c), math.sin(c), 0))


def door(rnd):
    """Porta fechada, recuada no vao: tabuas em pe, duas travessas e a diagonal por dentro, puxador por fora."""
    g = S.Mesh()
    c, half, z0, z1 = DOOR
    r = r_out((z0 + z1) / 2)
    rm = r - WALL * .6 + .03
    hinge, other = ring(rm, c + half / r, z0), ring(rm, c - half / r, z0)
    along = (other - hinge).normalized()
    out = P(math.cos(c), math.sin(c), 0)
    w = (other - hinge).length - .02
    n = 4
    for k in range(n):
        x0 = .01 + w * k / n
        mid = hinge + along * (x0 + w / n / 2)
        g.beam([mid + Z * .01, mid + Z * (z1 - z0 - .03)], (w / n - .012, .05), (1, 4, 2, 5)[k], up=out)
    for zz in (.35, 1.55):
        g.beam([hinge + along * .05 + Z * zz - out * .045, hinge + along * (w - .05) + Z * zz - out * .045], (.12, .04), 2, up=out)
    g.beam([hinge + along * .1 + Z * .4 - out * .045, hinge + along * (w - .1) + Z * 1.5 - out * .045], (.10, .035), 2, up=out)
    knob = hinge + along * (w - .14) + Z * 1.0 + out * .03
    g.tube([knob, knob + out * .07], [.03, .03], 0, n=6)
    for zz in (.3, 1.6):  # dobradicas
        g.beam([hinge + Z * zz + out * .03, hinge + along * .3 + Z * zz + out * .03], (.05, .012), 2, up=out)
    ob = B.finish(g, "farol_porta")
    ob.data.transform(Matrix.Translation(-hinge))
    ob.location = hinge
    S.mark(ob)


def stone(g, out, top, rnd, sink=.03, bottom=-.4):
    n = len(out)
    h = top - rnd.uniform(0, sink)
    vs = [P(p.x, p.y, h) for p in out] + [P(p.x, p.y, bottom) for p in out]
    fs = [tuple(range(n)), tuple(n + i for i in reversed(range(n)))] + [(n + i, n + (i + 1) % n, (i + 1) % n, i) for i in range(n)]
    uv = lambda p: (p.x / B.TILE, p.y / B.TILE + p.z / B.TILE)
    g.solid(vs, fs, [[uv(vs[i]) for i in f] for f in fs])


def base(g, rnd):
    """Rodape baixo de pedra cinza, rente a torre."""
    n = 32
    for k in range(n):
        a0, a1 = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
        out = [V((r * math.cos(a), r * math.sin(a))) for r, a in ((R0 + .13, a0 + .004), (R0 + .13, a1 - .004), (R0 - .3, a1 - .004), (R0 - .3, a0 + .004))]
        stone(g, out, Z0, rnd, sink=.012)
        # miolo recuado atras das juntas, de ponta a ponta: sem ele da para ver atraves delas
        out = [V((r * math.cos(a), r * math.sin(a))) for r, a in ((R0 + .09, a0), (R0 + .09, a1), (R0 - .28, a1), (R0 - .28, a0))]
        stone(g, out, Z0 - .05, rnd, sink=0, bottom=-.37)


def rocks(rnd):
    g = S.Mesh()
    trail = [V((-6.28, -5.73)), V((-5.09, -4.17)), V((-2.59, -2.98)), V((-.24, -2.41))]   # da ponte ate a porta (MEADOW_TRAILS, no world.gd)
    def home(r, a):   # lugar da casa do Toby e o caminho
        p = V((r * math.cos(a), r * math.sin(a)))
        gap = lambda u, v: (p - u - (v - u) * max(0, min(1, (p - u).dot(v - u) / (v - u).length_squared))).length
        return p.x < -2.4 and abs(p.y) < 4.6 or min(gap(u, v) for u, v in zip(trail, trail[1:])) < 1.3
    for k in range(9):  # pedras grandes em volta da base
        a = 2 * math.pi * (k + rnd.uniform(-.25, .25)) / 9
        if abs(math.atan2(math.sin(a - DOOR[0]), math.cos(a - DOOR[0]))) < .55:
            continue   # caminho ate a porta
        r = R0 + 1.25 + rnd.uniform(0, .5)
        bm, edge = S.block((r * math.cos(a), r * math.sin(a), rnd.uniform(-.05, .15)), (rnd.uniform(.4, .6), rnd.uniform(.4, .6), rnd.uniform(.3, .55)), .6, rnd)
        if not home(r, a): S.add(g, bm, edge)
        bm.free()
    for k in range(14):  # pela beira da ilhota, meio dentro d'agua
        a = 2 * math.pi * (k + rnd.uniform(-.3, .3)) / 14
        r = rnd.uniform(6.0, 7.8)
        s = rnd.uniform(.35, .8)
        bm, edge = S.block((r * math.cos(a), r * math.sin(a), rnd.uniform(-.6, -.2)), (s, s * rnd.uniform(.7, 1.2), s * rnd.uniform(.6, 1.0)), .8, rnd)
        if not home(r, a): S.add(g, bm, edge)
        bm.free()
    S.mark(B.finish(g, "farol_rochas"))


def top(g, roof, floor, pedestal, lens, panes):
    """Lanterna como a de farol de verdade: balcao escuro com grade de ferro, mureta baixa, vidro alto com montantes finos,
    faixa branca e cupula bordo com uma haste fina."""
    for k in range(28):  # balcao e a cinta de pedra embaixo dele
        a0, a1 = 2 * math.pi * k / 28, 2 * math.pi * (k + 1) / 28
        rs = [R1 - .05 + (GALLERY - R1 + .05) * q / 6 for q in range(7)]
        for q in range(6):
            board(g, rs[q], rs[q + 1], a0, a1, ZT, .14, 2, k * 7 + q, n=2)
        board(g, R1 - .05, R1 + .16, a0, a1, ZT - .14, .22, 1, k, n=2)
    for k in range(24):
        a = 2 * math.pi * k / 24
        g.beam([ring(GALLERY - .06, a, ZT), ring(GALLERY - .06, a, ZT + .9)], (.035, .035), 2, up=P(math.cos(a), math.sin(a), 0))
    for z, rad in ((ZT + .42, .016), (ZT + .9, .028)):
        g.tube([ring(GALLERY - .06, 2 * math.pi * k / 40, z) for k in range(41)], rad, 2, n=5)
    for k in range(32):  # mureta escura
        a0, a1 = 2 * math.pi * k / 32, 2 * math.pi * (k + 1) / 32
        if abs(math.atan2(math.sin((a0 + a1) / 2 - GAP), math.cos((a0 + a1) / 2 - GAP))) > math.radians(18):
            for zz in (SILL, (SILL + ZT) / 2):
                board(g, ROOM - .14, ROOM, a0, a1, zz, (SILL - ZT) / 2, 2, k * 2 + (zz < SILL), n=1)
        board(g, ROOM - .02, ROOM + .05, a0, a1, LINTEL + .2, .2, 0, k, n=1)
    n = 10
    for k in range(n):  # montantes e o vidro
        a = 2 * math.pi * k / n
        g.beam([ring(ROOM - .03, a, SILL), ring(ROOM - .03, a, LINTEL)], (.06, .07), 2, up=P(math.cos(a), math.sin(a), 0))
        a0, a1 = a, a + 2 * math.pi / n
        if abs(math.atan2(math.sin((a0 + a1) / 2 - GAP), math.cos((a0 + a1) / 2 - GAP))) < .1:
            g.beam([ring(ROOM - .03, a, ZT), ring(ROOM - .03, a, SILL)], (.06, .07), 2, up=P(math.cos(a), math.sin(a), 0))
            g.beam([ring(ROOM - .03, a1, ZT), ring(ROOM - .03, a1, SILL)], (.06, .07), 2, up=P(math.cos(a1), math.sin(a1), 0))
            continue
        for b0, b1 in ((a0, (a0 + a1) / 2), ((a0 + a1) / 2, a1)):
            face(panes, [ring(ROOM - .03, b0, SILL), ring(ROOM - .03, b1, SILL), ring(ROOM - .03, b1, LINTEL), ring(ROOM - .03, b0, LINTEL)],
                 [(0, 0), (1, 0), (1, 1), (0, 1)], P(math.cos((b0 + b1) / 2), math.sin((b0 + b1) / 2), 0))
    for z in (SILL + .02, LINTEL - .02):
        g.tube([ring(ROOM - .03, GAP + math.radians(18) + (2 * math.pi - math.radians(36)) * k / 40, z) for k in range(41)] if z < LINTEL - 1 else
               [ring(ROOM - .03, 2 * math.pi * k / 40, z) for k in range(41)], .03, 2, n=5)
    rs = [(ROOM + .17, DOME), (ROOM + .17, DOME + .07), (ROOM + .02, DOME + .11), (1.38, DOME + .38), (1.05, DOME + .66),
          (.6, DOME + .88), (.18, DOME + .98), (.04, DOME + 1.0)]
    roof.tube([Z * z for r, z in rs], [r for r, z in rs], 4, n=24)
    roof.tube([Z * (DOME + .97), Z * (DOME + 1.04), Z * (DOME + 1.16), Z * (DOME + 1.22)], [.05, .1, .1, .04], 2, n=8)
    roof.tube([Z * (DOME + 1.2), Z * (DOME + 2.3)], [.022, .012], 2, n=4)
    # piso de tabuas da sala, com o alcapao fechado
    for k in range(36):
        a0, a1 = 2 * math.pi * k / 36, 2 * math.pi * (k + 1) / 36
        board(floor, .1, ROOM - .12, a0, a1, ZT + .004, .08, (2, 5, 0)[k % 3], k, along="radial", n=1)  # 4 mm acima do balcao: sem briga onde se encostam
    stone(floor, [V(((ROOM - .15) * math.cos(2 * math.pi * k / 36), (ROOM - .15) * math.sin(2 * math.pi * k / 36))) for k in range(36)], ZT - .03, random.Random(3), sink=0, bottom=ZT - .065)
    a, r = HATCH
    c = ring(r, a, ZT + .015)
    t, nn = P(-math.sin(a), math.cos(a), 0), P(math.cos(a), math.sin(a), 0)
    for k in range(4):
        m = c + nn * (-.3 + .2 * k + .1)
        floor.beam([m - t * .34, m + t * .34], (.19, .03), (1, 4, 1, 4)[k], up=Z)
    for s in (-1, 1):
        floor.beam([c + t * .26 * s - nn * .36 + Z * .02, c + t * .26 * s + nn * .36 + Z * .02], (.06, .025), 2, up=Z)
    floor.tube([c + nn * .2 + Z * .035 + t * (.06 * math.cos(q * math.pi / 4)) + nn * (.06 * math.sin(q * math.pi / 4)) for q in range(9)], .012, 2, n=4)
    pedestal.tube([Z * ZT, Z * (ZT + .55)], [.24, .18], 2, n=10)
    pedestal.tube([Z * (ZT + .55), Z * (ZT + .68)], [.32, .26], 2, n=10)
    lens.tube([Z * (ZT + .68), Z * (ZT + .8), Z * (ZT + 1.05), Z * (ZT + 1.35), Z * (ZT + 1.5)], [.2, .36, .44, .36, .16], 3, n=14)
    lens.tube([Z * (ZT + 1.5), Z * (ZT + 1.58)], [.18, .1], 2, n=12)


def outside_collision():
    g = S.Mesh()
    for k in range(32):
        a0, a1 = 2 * math.pi * k / 32, 2 * math.pi * (k + 1) / 32
        for (ra, za), (rb, zb) in (((0, ZT), (GALLERY - .06, ZT)),):
            face(g, [ring(ra, a0, za), ring(rb, a0, zb), ring(rb, a1, zb), ring(ra, a1, za)], [(0, 0)] * 4, Z)
    B.finish(g, "farol_colisao")


# ------------------------------------------------------------------ interior
INNER_WINDOWS = []
for k, mid in enumerate((2.0, 3.55, 5.1)):
    a = START + (mid - 1.15) / RISE * DA + math.radians(25)
    INNER_WINDOWS.append((a, .28, mid - .45, mid + .45))
INNER_DOOR = (DOOR[0], .52, 0, 1.9)   # a escada passa por cima a 2,03 m


def inner_walls(g, win, wood):
    """Parede caiada vista de dentro, com barra cinza em baixo. Janelas e porta sao quadros sobre a parede (sem furo),
    tudo de um lado so: a metade da parede perto da camera some sozinha."""
    t, shift = course_t(0, HI + 2.5)
    shell(g, lambda z: RI, False, [], courses(0, HI + 2.5), lambda zm: 1 if zm < 1.0 else 0, t, shift)

    def flat(c, half, z0, z1, inset, row, t0=0, t1=1, gg=g):
        a0, a1 = c - half / RI, c + half / RI
        r = RI - inset
        for k in range(3):
            b0, b1 = a0 + (a1 - a0) * k / 3, a0 + (a1 - a0) * (k + 1) / 3
            face(gg, [ring(r, b0, z0), ring(r, b1, z0), ring(r, b1, z1), ring(r, b0, z1)],
                 [(b0 * 2, row_v(row, t0)), (b1 * 2, row_v(row, t0)), (b1 * 2, row_v(row, t1)), (b0 * 2, row_v(row, t1))],
                 -P(math.cos((b0 + b1) / 2), math.sin((b0 + b1) / 2), 0))
    for c, half, z0, z1 in INNER_WINDOWS:
        flat(c, half + .07, z0 - .07, z1 + .07, .006, 6)       # moldura
        flat(c, half, z0, z1, .012, 0, gg=win)                 # vidro com a luz de fora
        flat(c, .025, z0, z1, .018, 2)                         # cruz
        zm = (z0 + z1) / 2
        flat(c, half, zm - .025, zm + .025, .022, 2, 0, .2)    # travessa na frente do montante (nao no mesmo plano)
        flat(c, half + .1, z0 - .12, z0 - .05, .03, 1)         # peitoril
    c, half, z0, z1 = INNER_DOOR
    flat(c, half + .08, z0, z1 + .08, .006, 6)
    for k in range(4):  # tabuas da porta
        q = c - half + 2 * half * (k + .5) / 4
        flat(q, half / 4 - .006, .01, z1 - .02, .024, (1, 4, 2, 5)[k], gg=wood)  # 6 mm a frente da cruz da janela: nada no mesmo plano
    for zz in (.35, 1.6):
        flat(c, half - .04, zz, zz + .12, .034, 2, gg=wood)
    flat(c + (half - .14), .035, .95, 1.05, .048, 0)


def inner_stairs(g, rnd):
    for i in range(STEPS):
        a0 = START + i * DA
        top_z = (i + 1) * RISE
        a1 = a0 + DA * 1.04
        for q in range(3):  # cada degrau sao tres tabuas do meio para a parede
            board(g, COLUMN, RI - .01, a0 + (a1 - a0) * q / 3, a0 + (a1 - a0) * (q + 1) / 3 - .004, top_z, .07, (0, 2, 5, 1, 4, 6)[(i + q) % 6], i * 3 + q, along="radial", n=2)
    end = START + STEPS * DA
    for k in range(4):  # patamar la em cima
        a0, a1 = end + DA * k, end + DA * (k + 1)
        for q in range(3):
            board(g, COLUMN, RI - .01, a0 + (a1 - a0) * q / 3, a0 + (a1 - a0) * (q + 1) / 3 - .004, HI + .004, .1, (2, 5)[(k + q) % 2], 200 + k * 3 + q, along="radial", n=2)  # acima do ultimo degrau, que entra embaixo


def inner_floor(g, rnd):
    for k in range(24):  # a fiada de fora entra na parede: nada de fresta na curva
        a0, a1 = 2 * math.pi * k / 24, 2 * math.pi * (k + 1) / 24
        for r0, r1 in ((COLUMN, 1.2), (1.2, RI + .15)):
            out = [V((r * math.cos(a), r * math.sin(a))) for r, a in ((r0, a0 + .008), (r1, a0 + .008), (r1, a1 - .008), (r0, a1 - .008))]
            stone(g, out, 0, rnd, sink=.025, bottom=-.3)
    # fundo inteiro recuado: as juntas do piso nao mostram o vazio embaixo
    stone(g, [V(((RI + .1) * math.cos(2 * math.pi * k / 24), (RI + .1) * math.sin(2 * math.pi * k / 24))) for k in range(24)], -.05, rnd, sink=0, bottom=-.27)


def inner_things(g, rnd):
    """Barril e rolo de corda na parte baixa, perto da porta."""
    c = ring(RI - .4, math.radians(-150), 0)
    g.tube([c, c + Z * .1, c + Z * .35, c + Z * .62, c + Z * .7], [.24, .27, .29, .27, .24], 1, n=12)
    for zz in (.12, .58):
        g.tube([c + Z * zz, c + Z * (zz + .04)], [.285, .285], 2, n=12)
    c = ring(RI - .38, math.radians(-122), 0)
    pts = [c + P(.22 * math.cos(t * .45) * (1 - t * .012), .22 * math.sin(t * .45) * (1 - t * .012), .03 + t * .0045) for t in range(40)]
    g.tube(pts, .035, 7, n=5)


def inner_collision():
    g = S.Mesh()
    for k in range(32):
        a0, a1 = 2 * math.pi * k / 32, 2 * math.pi * (k + 1) / 32
        face(g, [ring(.05, a0, 0), ring(RI, a0, 0), ring(RI, a1, 0), ring(.05, a1, 0)], [(0, 0)] * 4, Z)
    n = STEPS * 3
    a_beg, a_end = START - DA / 2, START + (STEPS - .5) * DA
    for i in range(n):
        aa, ab = a_beg + (a_end - a_beg) * i / n, a_beg + (a_end - a_beg) * (i + 1) / n
        face(g, [ring(.05, aa, stair_z(aa)), ring(RI, aa, stair_z(aa)), ring(RI, ab, stair_z(ab)), ring(.05, ab, stair_z(ab))], [(0, 0)] * 4, Z)
    for k in range(5):
        a0, a1 = a_end + DA * .9 * k, a_end + DA * .9 * (k + 1)
        face(g, [ring(.05, a0, HI), ring(RI, a0, HI), ring(RI, a1, HI), ring(.05, a1, HI)], [(0, 0)] * 4, Z)
    B.finish(g, "int_colisao")


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("farol")
    rnd = random.Random(71)
    random.seed(71)
    fora, vidro, topo, telhado, piso, pedestal, lente, pedra, lanterna = (S.Mesh() for _ in range(9))
    t, shift = course_t(Z0, ZT)
    shell(fora, r_out, True, OPENINGS, courses(Z0, ZT), lambda zm: next(b[2] for b in BANDS if b[0] <= zm <= b[1]), t, shift)
    reveals(fora)
    frames(fora)
    glass(vidro)
    base(pedra, rnd)
    top(topo, telhado, piso, pedestal, lente, lanterna)
    meshes = {"farol_fora": fora, "farol_topo": topo, "farol_telhado": telhado, "farol_piso": piso, "farol_pedestal": pedestal,
              "farol_lente": lente, "farol_base": pedra}
    for name, g in meshes.items():
        S.mark(B.finish(g, name, [o for o in meshes.values() if o is not g]))
    B.finish(vidro, "farol_vidro")
    B.finish(lanterna, "farol_lanterna")
    door(rnd)
    rocks(rnd)
    outside_collision()
    parede, janela, escada, chao, coluna, coisas = (S.Mesh() for _ in range(6))
    inner_walls(parede, janela, coisas)
    inner_stairs(escada, rnd)
    inner_floor(chao, rnd)
    coluna.tube([Z * 0, Z * (HI + 2.5)], [COLUMN, COLUMN * .95], 1, n=10)
    inner_things(coisas, rnd)
    inner = {"int_parede": parede, "int_escada": escada, "int_piso": chao, "int_coluna": coluna, "int_objetos": coisas}
    for name, g in inner.items():
        S.mark(B.finish(g, name, [o for o in inner.values() if o is not g]))
    B.finish(janela, "int_janela")
    inner_collision()
    print("JANELAS", [(round(math.degrees(a) % 360), round(z0, 2)) for a, h, z0, z1 in INNER_WINDOWS])
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "lighthouse.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK farol")
