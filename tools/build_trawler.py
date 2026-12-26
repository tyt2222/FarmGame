"""Gera game/assets/trawler.glb e trawler_room.glb: a traineira em que o jogador mora e o quarto dela (trawler_room_new.glb: reformado; cabin_furniture.glb: os
moveis soltos).
Uso: python tools/dev.py modelo traineira   (ou traineira/barco, traineira/quarto, traineira/quarto_novo, traineira/moveis)

Altura 0 = linha d'agua, proa em -Y (+Z no Godot). Cada objeto se chama <peca>_<tinta>: a tinta vira cor no trawler.gd, e as
pecas que se mexem (leme, alcapao, porta) tem a origem no eixo. Pintar ou consertar nao muda o modelo.
"""
import math, os, random, sys
import bmesh, bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S
import build_houses as H

P, X, Y, Z = H.P, H.X, H.Y, H.Z
DECK = .48
KEEL = -.75
PITCH = .2                 # largura das tabuas do conves: o alcapao cai certo entre elas
FLARE = ((-.75, .30), (-.40, .74), (0, .93), (.48, 1.0), (1.8, 1.10))
L, W, FULL, SHEER, RISE = 3.0, 1.56, 3.0, .94, .40       # meio comprimento, meia largura; as mesmas contas em trawler.gd
GATE = (1.35, 2.15)
CAB, HIGH, ARCH = (.98, -2.25, -.15), 1.92, .16
ROUND, TIP = -1.75, 1.03   # onde a cabine comeca a fechar em curva para a proa, e quanto a curva avanca
PORT = -.95                # o meio da janela do lado, com a boia embaixo
HELM = CAB[1]              # o painel do leme fica dentro dela
SCREW, RUDDER = P(0, 3.24, -.42), 3.50      # a helice e a haste do leme, atras da popa
HATCH, DOOR = (.10, .76, -1.2, -.6), (-.74, -.04)
RW, RD, RH = 1.9, 3.4, 2.3    # o quarto: meia largura, fundo e altura (outra dimensao, como nas casas)


class Parts(dict):
    def __missing__(self, k):
        self[k] = S.Mesh()
        return self[k]


def poly(g, pts, uv, n):
    """Face solta virada para n, com qualquer numero de pontos."""
    if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(n) < 0: pts, uv = pts[::-1], uv[::-1]
    f = g.bm.faces.new([g.bm.verts.new(p) for p in pts])
    for l, c in zip(f.loops, uv): l[g.uv].uv = c


# ------------------------------------------------------------------ casco
def bow(t): return max(0, (-.1 - t) / .9)
def stern(t): return max(0, (t + .1) / 1.1)
def half(t): return max(.05, W * (1 - bow(t) ** FULL - .17 * stern(t) ** 2.6))
def sheer(t): return SHEER + RISE * bow(t) ** 2 + .12 * stern(t) ** 2


def flare(z):
    for (za, a), (zb, b) in zip(FLARE, FLARE[1:]):
        if z <= zb: return a + (b - a) * max(0, z - za) / (zb - za)
    return FLARE[-1][1]


def skin(t, z, off=0.0):
    """Ponto do costado em t (-1 proa, 1 popa) e altura z."""
    return P(max(.012, half(t) * flare(z) + off), L * t - .38 * z * bow(t) ** 3 + .14 * z * stern(t) ** 3, z)


def along(y, z):
    """O t do costado que passa por y na altura z."""
    a, b = -1.0, 1.0
    for _ in range(30):
        m = (a + b) / 2
        a, b = (m, b) if skin(m, z).y < y else (a, m)
    return (a + b) / 2


def stations(a=-1.0, b=1.0):
    base = [-1, -.96, -.88, -.76, -.62, -.46, -.28, -.1, .1, .3, .5, .68, .84, 1]
    return [a] + [t for t in base if a + .02 < t < b - .02] + [b]


def band(g, lo, hi, off=0.0, thick=.07, a=-1.0, b=1.0):
    """Uma fiada do costado dos dois lados. lo e hi: alturas, ou funcoes de t."""
    f = lambda v, t: v(t) if callable(v) else v
    for s in (-1, 1):
        rings = []
        for t in stations(a, b):
            pts = [skin(t, f(lo, t), off), skin(t, f(hi, t), off), skin(t, f(hi, t), off - thick), skin(t, f(lo, t), off - thick)]
            rings.append([P(q.x * s, q.y, q.z) for q in pts])
        g.loft(rings, 0)


def transom(g, lo, hi, off=0.0, thick=.07):
    """O mesmo na popa, levemente curva."""
    rings = []
    for k in range(-4, 5):
        x = k / 4
        def at(z, o):
            q = skin(1, z, off)
            return P(q.x * x * .992, q.y - .006 + .16 * (1 - x * x) + o, z - .004)
        rings.append([at(lo, off), at(hi, off), at(hi, off - thick), at(lo, off - thick)])
    g.loft(rings, 0)


def rail(g, pts, size, row=0, up=Z):
    g.beam(pts, size, row, up=up)


def hull(m):
    gate = [along(y, DECK) for y in GATE]
    for lo, hi, mat, off in ((KEEL, -.40, "fundo", 0), (-.40, -.03, "fundo", 0), (-.03, .09, "faixa", .012), (.09, DECK - .02, "casco", 0)):
        band(m[mat], lo, hi, off)
        transom(m[mat], lo, hi, off)
    ts = stations()
    m["fundo"].loft([[P(q.x, q.y, q.z - .03), P(q.x, q.y, q.z), P(-q.x, q.y, q.z), P(-q.x, q.y, q.z - .03)] for q in (skin(t, KEEL) for t in ts)], 0)
    # borda falsa: mais baixa no portalo, por onde se embarca
    low = DECK + .004
    for a, b, top in ((-1, gate[0], sheer), (gate[0], gate[1], lambda t: low), (gate[1], 1, sheer)):
        band(m["casco"], DECK - .02, top, 0, .07, a, b)
        for s in (-1, 1):
            pts = [skin(t, top(t), -.035) + Z * .03 for t in stations(a, b)]
            rail(m["borda"], [P(q.x * s, q.y, q.z) for q in pts], (.17 if a == gate[0] else .19, .07))
    transom(m["casco"], DECK - .02, sheer(1), 0)
    back = skin(1, sheer(1), -.035)
    rail(m["borda"], [P(back.x * k / 4 * 1.05, back.y - .035 + .16 * (1 - (k / 4) ** 2), back.z + .034) for k in range(-4, 5)], (.19, .07))
    for t in gate:             # ombreiras do portalo
        for s in (-1, 1):
            q = skin(t, DECK, -.035)
            rail(m["borda"], [P(q.x * s, q.y, low - .02), P(q.x * s * 1.02, q.y, sheer(t) + .058)], (.10, .184), up=X)
    # cinta: a madeira grossa que aguenta o encosto no pier
    for s in (-1, 1): rail(m["cinta"], [P((q.x + .028) * s, q.y, q.z) for q in (skin(t, DECK - .02) for t in ts)], (.075, .10))
    q = skin(1, DECK - .02)
    rail(m["cinta"], [P(q.x * k / 4 * 1.03, q.y + .028 + .16 * (1 - (k / 4) ** 2), q.z + .005) for k in range(-4, 5)], (.075, .10))
    # roda de proa
    pts = [skin(-1, z) for z in (KEEL, -.2, .3, .8, sheer(-1), sheer(-1) + .16)]
    rail(m["borda"], [P(0, q.y - .02, q.z) for q in pts], (.17, .17), up=Y)
    # cavernas por dentro da borda
    for t in (-.72, -.5, -.28, -.05, .2, .62, .9):
        if gate[0] - .05 < t < gate[1] + .05: continue
        for s in (-1, 1):
            a, b = skin(t, DECK, -.10), skin(t, sheer(t) - .01, -.10)
            m["costela"].beam([P(a.x * s, a.y, a.z), P(b.x * s, b.y, b.z)], (.06, .07), 0, up=X)
    # cabecos para as cordas
    for t in (-.80, -.36, .30, .93):
        for s in (-1, 1):
            q = skin(t, sheer(t), -.035)
            for d in (-.085, .085):
                c = P(q.x * s, q.y + d, q.z + .06)
                m["detalhe"].tube([c, c + Z * .10], .042, 0, n=8)
                m["detalhe"].tube([c + Z * .10, c + Z * .135], .058, 0, n=8)


def deck(m, rnd):
    x0, x1, y0, y1 = HATCH
    k = math.ceil((skin(-1, DECK).y + .12) / PITCH)
    end = skin(1, DECK)
    back = lambda x: end.y - .041 + .16 * (1 - (x / end.x) ** 2)       # o meio da espessura da popa (transom)
    while (k + 1) * PITCH < back(end.x) + .005:
        a, b = k * PITCH, (k + 1) * PITCH
        k += 1
        w = min(skin(along(y, DECK), DECK).x for y in (a, min(b, skin(1, DECK).y))) - .03
        runs = [(-w, w)] if b <= y0 + .01 or a >= y1 - .01 else [(-w, x0 - .008), (x1 + .008, w)]
        for u, v in runs:
            poly(m["escuro"], [P(u, a, DECK - .08), P(v, a, DECK - .08), P(v, b, DECK - .08), P(u, b, DECK - .08)], [(0, 0)] * 4, Z)    # nada de mar pelas frestas
            z = DECK - .03 - .004 * (k % 2)
            m["madeira"].beam([P(u, (a + b) / 2, z), P(v, (a + b) / 2, z)], (PITCH - .012, .06), rnd.choice((0, 1, 2, 4, 5)), up=Z)
    # o que sobra ate a popa: uma tabua cortada na curva dela
    a, w, z = k * PITCH + .006, end.x - .03, DECK - .03 - .004 * ((k + 1) % 2)
    xs = [w * j / 8 for j in range(-8, 9)]
    m["madeira"].loft([[P(x, a, z - .03), P(x, max(back(x), a + .01), z - .03), P(x, max(back(x), a + .01), z + .03), P(x, a, z + .03)] for x in xs], 1)
    poly(m["escuro"], [P(-w, a - .006, DECK - .08), P(w, a - .006, DECK - .08)] + [P(x, max(back(x), a + .01), DECK - .08) for x in xs[::-1]], [(0, 0)] * 19, Z)

    for s in (-1, 1):          # tabua da beirada: esconde as pontas das outras, que sobem em degraus na proa
        m["madeira"].beam([P(q.x * s, q.y, q.z + .002 * s) for q in (skin(t, DECK, -.16) for t in stations(-.93, .98))], (.20, .05), 3, up=Z)


# ------------------------------------------------------------------ cabine
def roof_z(x, y=0.0):
    return DECK + HIGH + ARCH * (1 - (x / CAB[0]) ** 2)


def lean(q):
    """As paredes fecham um pouco para cima."""
    k = 1 - .055 * max(0, q.z - DECK) / HIGH
    mid = (CAB[1] + CAB[2]) / 2
    return P(q.x * k, mid + (q.y - mid) * k, q.z)


def straight(a, b):
    """Caminho reto de uma parede: (comprimento, u -> (ponto, para fora), onde dividir)."""
    d = (b - a).normalized()
    size = (b - a).length
    return size, lambda u: (a + d * u, d.cross(Z).normalized()), [size * k / 6 for k in range(7)]


def curve(rx, ry, steps=24):
    """A frente em meia elipse, do lado esquerdo ao direito, medida ao longo da curva."""
    pts = [P(-rx * math.cos(math.pi * k / 240), ROUND - ry * math.sin(math.pi * k / 240), DECK) for k in range(241)]
    far = [0.0]
    for p, q in zip(pts, pts[1:]): far.append(far[-1] + (q - p).length)
    def at(u):
        i = max(0, min(239, next((k for k in range(240) if far[k + 1] >= u), 239)))
        p = pts[i].lerp(pts[i + 1], (u - far[i]) / (far[i + 1] - far[i]))
        return p, P(p.x / rx ** 2, (p.y - ROUND) / ry ** 2, 0).normalized()
    return far[-1], at, [far[-1] * k / steps for k in range(steps + 1)]


def wall(m, path, holes=(), trim="detalhe"):
    """Parede com vaos ao longo de um caminho (straight ou curve). holes: (centro, meia largura, z0, z1, canto cortado, vidro?)"""
    g, th = m["cabine"], .06
    size, at, cuts = path
    edges = [c + s * w for c, w, *_ in holes for s in (-1, 1)] + [c + s * (w - h[0]) for c, w, _, _, *h in holes for s in (-1, 1)]
    us = sorted(edges + [u for u in cuts if all(abs(u - e) > .075 for e in edges)])
    us = [u for i, u in enumerate(us) if i == 0 or u - us[i - 1] > 1e-4]
    zs = sorted({0, HIGH - .02, *[z for h in holes for z in h[2:4]]})
    def point(u, z, inner=0, off=0.0):
        p, out = at(u)
        return lean(p + Z * z + out * (off - (th if inner else 0)))
    crown = lambda u: roof_z(at(u)[0].x) - DECK + .012
    inside = lambda u, z: any(abs(u - c) < w and z0 < z < z1 for c, w, z0, z1, *_ in holes)
    uv = [(0, .5)] * 4
    def face(pts, n): poly(g, pts, uv, n)
    for u0, u1 in zip(us, us[1:]):
        um = (u0 + u1) / 2
        out = at(um)[1]
        for z0, z1 in zip(zs, zs[1:] + [None]):
            tops = (crown(u0), crown(u1)) if z1 is None else (z1, z1)
            if inside(um, (z0 + tops[0]) / 2): continue
            for inner in (0, 1): face([point(u0, z0, inner), point(u1, z0, inner), point(u1, tops[1], inner), point(u0, tops[0], inner)], -out if inner else out)
    for c, w, z0, z1, cut, glass in holes:
        mids = [u for u in us if c - w + cut + 1e-3 < u < c + w - cut - 1e-3]      # a curva passa pelo vao: as beiradas acompanham
        lo, hi = [c - w + cut, *mids, c + w - cut], [c + w - cut, *mids[::-1], c - w + cut]
        pts = [(u, z0) for u in lo] + ([(c + w, z0 + cut), (c + w, z1 - cut)] if cut else []) + [(u, z1) for u in hi] + ([(c - w, z1 - cut), (c - w, z0 + cut)] if cut else [])
        for s in (-1, 1) if cut else ():           # cantos arredondados
            for z, up in ((z0, 1), (z1, -1)):
                out = at(c + s * w)[1]
                for inner in (0, 1): poly(g, [point(c + s * w, z, inner), point(c + s * w, z + up * cut, inner), point(c + s * (w - cut), z, inner)], uv[:3], -out if inner else out)
        for i, p in enumerate(pts):
            q = pts[(i + 1) % len(pts)]
            if not glass and max(p[1], q[1]) < .05: continue
            into = point(max(c - w + cut + .02, min(c + w - cut - .02, (p[0] + q[0]) / 2)), (z0 + z1) / 2) - (point(*p) + point(*q)) / 2
            face([point(*p, 0), point(*q, 0), point(*q, 1), point(*p, 1)], into)
        if glass:                                  # caixilho por fora e o vidro
            n = len(pts)
            rings = []
            for i in range(n):
                (ua, za), (ub, zb) = pts[i - 1], pts[(i + 1) % n]
                k = math.hypot(ub - ua, zb - za)
                du, dz = (zb - za) / k, -(ub - ua) / k      # para fora do vao
                u, z = pts[i]
                rings.append([point(u + du * r, z + dz * r, 0, o) for r, o in ((-.005, -.004), (.055, -.004), (.055, .034), (-.005, .034))])
            m[trim].loft(rings + rings[:1], 0)
            tall = lambda u: cut if min(abs(u - c + w), abs(u - c - w)) < 1e-6 else 0
            cols = [c - w, *lo, c + w] if cut else lo
            for u0, u1 in zip(cols, cols[1:]):
                out = at((u0 + u1) / 2)[1]
                pane = [point(u, z, 0, -th / 2) for u, z in ((u0, z0 + tall(u0)), (u1, z0 + tall(u1)), (u1, z1 - tall(u1)), (u0, z1 - tall(u0)))]
                for n_ in (out, -out): poly(m["vidro"], pane, [(0, 0)] * 4, n_)


def window(c, w=.27, z0=.96, z1=1.46, cut=.08): return (c, w, z0, z1, cut, True)


def cabin(m):
    """Lados retos com uma janela so, e a frente numa curva lisa ate perto da proa, com um para-brisa inteirico que da a volta nela."""
    hw, y0, y1 = CAB
    front = curve(hw, TIP)
    wall(m, front, [window(front[0] / 2, front[0] * .215 + .47)])
    side = [window(PORT - ROUND, .33)]
    wall(m, straight(P(-hw, y1, DECK), P(-hw, ROUND, DECK)), [window(y1 - PORT, .33)])
    wall(m, straight(P(hw, ROUND, DECK), P(hw, y1, DECK)), side)
    d0, d1 = DOOR
    wall(m, straight(P(hw, y1, DECK), P(-hw, y1, DECK)), [(hw - (d0 + d1) / 2, (d1 - d0) / 2, -.02, 1.68, 0, False), window((hw - d1) / 2 - .02, .24)])
    for x in (hw, -hw):        # mata-juntas nas quinas de tras
        q = P(x, y1, DECK)
        out = (q - P(0, (y0 + y1) / 2, DECK)).normalized()
        m["detalhe"].beam([lean(q + out * .008), lean(P(q.x, q.y, roof_z(x) - .02) + out * .008)], (.085, .05), 0, up=out)
    # rodape: uma faixa so, de uma quina a outra pela frente
    rings = []
    for size, at, cuts in (straight(P(-hw, y1, DECK), P(-hw, ROUND, DECK)), front, straight(P(hw, ROUND, DECK), P(hw, y1, DECK))):
        for u in cuts if size == front[0] else (0, size):
            p, out = at(u)
            ring = [p + out * o + Z * z for o, z in ((-.005, -.005), (.045, -.005), (.045, .105), (-.005, .105))]
            if not rings or (ring[0] - rings[-1][0]).length > .01: rings.append(ring)
    m["ferro"].loft(rings, 0)
    m["ferro"].beam([P(d1 + .008, y1 + .02, DECK + .05), P(hw, y1 + .02, DECK + .05)], (.11, .05), 0, up=Y)
    bmesh.ops.remove_doubles(m["cabine"].bm, verts=m["cabine"].bm.verts[:], dist=.002)      # soldada, a curva fica lisa
    # umbral
    for x in (d0 - .02, d1 + .02): m["detalhe"].beam([lean(P(x, y1 + .015, DECK)), lean(P(x, y1 + .015, DECK + 1.70))], (.06, .05), 0, up=Y)
    m["detalhe"].beam([lean(P(d0 - .06, y1 + .018, DECK + 1.72)), lean(P(d1 + .06, y1 + .018, DECK + 1.72))], (.07, .055), 0, up=Y)


def roof(m, front, back, side, droop, nose=False):
    """Teto abaulado: uma folha grossa, com a aba da frente caida. nose: acompanha a ponta da cabine."""
    hw, y0, y1 = CAB
    rows = [(y, hw + side) for y in (y0 - front, y0 - front * .5, y0, (y0 + y1) / 2, y1, y1 + back)]
    if nose: rows = [(ROUND - (TIP + .24) * math.sin(a), (hw + side) * math.cos(a)) for a in map(math.radians, (85, 76, 65, 53, 40, 26, 12))] + [(ROUND, hw + side), (-.95, hw + side)] + rows[4:]
    xs = [-1, -.72, -.4, 0, .4, .72, 1]
    rings = []
    for y, w in rows:
        drop = droop * max(0, (-2.5 - y) / .51 if nose else (y0 - y) / front) ** 1.6 + .04 * max(0, (y - y1) / back)
        line = [P(x * w, y, roof_z(x * w) - drop) for x in xs]
        rings.append([q - Z * .02 for q in line] + [q + Z * .075 for q in line[::-1]])
    m["teto"].loft(rings, 0)


def helm(m, y, x=0.0):
    """Painel de madeira na parede da frente com a bussola e a alavanca; a roda do leme e outra peca."""
    m["madeira"].beam([P(x, y - .13, DECK), P(x, y - .13, DECK + .80)], (.62, .20), 3, up=Y)
    top = [P(x - .38, y - .11, DECK + .84), P(x + .38, y - .11, DECK + .84)]
    m["madeira"].beam(top, (.32, .06), 1, up=(Z + Y * .25).normalized())
    c = P(x - .22, y - .12, DECK + .885)
    m["latao"].tube([c, c + Z * .05], .075, 0, n=8)
    m["vidro"].tube([c + Z * .05, c + Z * .062], .055, 0, n=8)
    m["ferro"].tube([c + X * .46, c + X * .46 + Z * .16 + Y * .05], .016, 0, n=6)
    m["detalhe"].tube([c + X * .46 + Z * .15 + Y * .047, c + X * .46 + Z * .21 + Y * .066], .034, 0, n=7)
    m["ferro"].tube([P(x, y - .10, DECK + .66), P(x, y + .02, DECK + .66)], .035, 0, n=8)


def wheel():
    """Roda do leme, de frente para quem dirige (+Y), com a origem no eixo."""
    m = Parts()
    w = m["madeira"]
    rim = [P(math.cos(a) * .25, 0, math.sin(a) * .25) for a in (2 * math.pi * k / 16 for k in range(16))]
    w.tube(rim, .026, 1, n=6, closed=True)
    for k in range(8):
        d = P(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
        w.tube([d * .04, d * .25, d * .29, d * .36, d * .375], [.016, .016, .020, .024, .012], 4, n=6)
    m["latao"].tube([P(0, -.035, 0), P(0, .035, 0), P(0, .05, 0)], [.062, .062, .03], 0, n=10)
    return m


def shaft(m):
    """O que segura a helice e o leme na popa: o eixo, a barra que sai da quilha e os dois ferros da haste."""
    m["ferro"].tube([P(0, 2.98, SCREW.z), P(0, 3.10, SCREW.z), P(0, SCREW.y - .04, SCREW.z)], [.10, .075, .05], 0, n=8)
    m["ferro"].beam([P(0, 2.60, KEEL - .045), P(0, RUDDER + .08, KEEL - .045)], (.11, .07), 0, up=Z)
    for z in (.20, .36): m["ferro"].beam([P(0, 3.10, z), P(0, RUDDER + .06, z)], (.12, .055), 0, up=Z)


def screw():
    """Helice de quatro pas largas e torcidas, com a origem no eixo; de frente (de tras do barco) gira no sentido do relogio."""
    m = Parts()
    g = m["latao"]
    g.tube([P(0, -.07, 0), P(0, .05, 0), P(0, .11, 0), P(0, .135, 0)], [.062, .062, .042, .012], 0, n=10)
    for k in range(4):
        a = math.pi / 2 * k
        rings = []
        for r, w, twist in ((.04, .055, 62), (.10, .085, 50), (.17, .115, 38), (.235, .100, 30), (.27, .045, 26)):
            out, way = P(math.cos(a), 0, math.sin(a)), P(-math.sin(a), 0, math.cos(a))
            t = math.radians(twist)
            d, n = way * math.cos(t) + Y * math.sin(t), Y * math.cos(t) - way * math.sin(t)
            rings.append([out * r + d * (w * u) + n * (.013 * v) for u, v in ((-1, 0), (0, -1), (1, 0), (0, 1))])
        g.loft(rings, 0)
    return m


def rudder():
    """A pa do leme, com a origem na haste em que ela gira."""
    m = Parts()
    side = [(-.07, -.72), (.24, -.72), (.33, -.60), (.33, -.24), (.24, -.08), (-.07, -.08)]
    m["detalhe"].loft([[P(x * (.6 if y > .2 else 1), y, z) for y, z in side] for x in (-.035, .035)], 0)
    for z in (-.58, -.24): m["ferro"].beam([P(0, -.085, z), P(0, .20, z)], (.09, .07), 0, up=Z)
    m["ferro"].tube([P(0, 0, -.77), P(0, 0, .46)], .036, 0, n=8)
    m["ferro"].tube([P(0, 0, .43), P(0, 0, .50)], .06, 0, n=8)
    return m


def hatch(m):
    """O vao no piso da cabine, com a escada que desce para o escuro. A tampa e outra peca, com o eixo no lado de fora."""
    x0, x1, y0, y1 = HATCH
    deep = .10
    for a, b, n in ((P(x0, y0, 0), P(x1, y0, 0), Y), (P(x0, y1, 0), P(x1, y1, 0), -Y), (P(x0, y0, 0), P(x0, y1, 0), X), (P(x1, y0, 0), P(x1, y1, 0), -X)):
        poly(m["escuro"], [a + Z * deep, b + Z * deep, b + Z * (DECK - .03), a + Z * (DECK - .03)], [(0, 0)] * 4, n)
        c = n * -.035 + Z * (DECK + .012)
        e = (b - a).normalized() * (.055 if abs(n.y) else 0)
        m["ferro"].beam([a - e + c, b + e + c], (.06, .032 + (.004 if abs(n.y) else 0)), 0, up=Z)
    poly(m["escuro"], [P(x0, y0, deep), P(x1, y0, deep), P(x1, y1, deep), P(x0, y1, deep)], [(0, 0)] * 4, Z)
    for x in (x0 + .16, x0 + .48): m["madeira"].beam([P(x, y0 + .06, deep), P(x, y0 + .06, DECK - .02)], (.05, .04), 3, up=Y)
    for z in (.2, .36): m["madeira"].beam([P(x0 + .15, y0 + .075, z), P(x0 + .49, y0 + .075, z)], (.05, .05), 1, up=Y)


def lid():
    m = Parts()
    x0, x1, y0, y1 = HATCH
    w, d = x1 - x0, y1 - y0
    for k in range(3):
        y = -d / 2 + d * (k + .5) / 3
        m["madeira"].beam([P(-w, y, .02), P(0, y, .02)], (d / 3 - .008, .04), (1, 4, 0)[k], up=Z)
    for x in (-w + .10, -.10): m["ferro"].beam([P(x, -d / 2 + .02, .046), P(x, d / 2 - .02, .046)], (.05, .014), 0, up=Z)
    c = P(-w + .22, 0, .062)
    m["latao"].tube([c + P(math.cos(a) * .045, math.sin(a) * .045, 0) for a in (2 * math.pi * k / 10 for k in range(10))], .010, 0, n=5, closed=True)
    return m


# ------------------------------------------------------------------ enfeites
def funnel(m, c, r, h):
    m["ferro"].tube([c - Z * .15, c + Z * .10], r * 1.25, 0, n=10)
    m["chamine"].tube([c + Z * .10, c + Z * h], r, 0, n=10)
    m["detalhe"].tube([c + Z * (h * .62), c + Z * (h * .84)], r + .012, 0, n=10)
    m["ferro"].tube([c + Z * h, c + Z * (h + .06)], r + .022, 0, n=10)
    m["escuro"].tube([c + Z * (h + .058), c + Z * (h + .064)], r - .02, 0, n=10)


def buoy_ring(m, c, n):
    """Boia salva-vidas na parede. n: para fora."""
    S.life_ring(m["boia"], m["listra"], c + n * .03, n, .20, .052, (0, 0))


def lantern(m, c):
    m["latao"].tube([c, c + Z * .03], .07, 0, n=8)
    m["lampada"].tube([c + Z * .03, c + Z * .15], .052, 0, n=8)
    m["latao"].tube([c + Z * .15, c + Z * .18, c + Z * .23], [.075, .06, .015], 0, n=8)


def outfit(house):
    roof(house, .42, .30, .16, .12, True)
    funnel(house, P(.38, CAB[2] - .63, roof_z(.38) + .06), .17, .62)
    lantern(house, P(-.38, CAB[2] + .18, DECK + HIGH - .22))
    house["latao"].tube([P(-.38, CAB[2] + .18, DECK + HIGH), P(-.38, CAB[2] + .18, DECK + HIGH + .10)], .010, 0, n=5)
    for s in (-1, 1): buoy_ring(house, lean(P(s * CAB[0], PORT, DECK + .56)), X * s)


def mail_cover(m, house):
    """O barco do correio: leme ao ar livre debaixo de um toldo listrado, bancos na popa e sacos de carta."""
    hw, y0, y1 = CAB
    for x in (-hw + .06, hw - .06):
        for y in (y0 + .30, y1 - .06): house["borda"].beam([P(x, y, DECK), P(x, y, roof_z(x) - .02)], (.07, .072), 0, up=Y)
    roof(house, .52, .34, .14, .06)
    for k in range(4):         # listras por cima da lona
        x = -.84 + .56 * k
        rows = [(y0 - .48, .055), (y0, 0), ((y0 + y1) / 2, 0), (y1, 0), (y1 + .30, .036)]
        rings = [[P(x + d, y, roof_z(x + d) - drop + h) for d, h in ((-.12, .05), (-.12, .086), (0, .088), (.12, .086), (.12, .05), (0, .052))] for y, drop in rows]
        house["listra"].loft(rings, 0)
    for s in (-1, 1):          # envelope nos dois lados do toldo
        c = P(s * (hw + .16), (y0 + y1) / 2, roof_z(hw) - .16)
        house["faixa"].beam([c - Y * .27, c + Y * .27], (.36, .03), 0, up=X * s)
        f = c + X * s * .017
        for e in (-1, 1): house["listra"].beam([f + Y * .25 * e + Z * .15, f - Z * .03 + X * s * .002 * e], (.035, .012), 0, up=X * s)
    for z in (.20, .44):       # parabrisa baixo, de tabuas
        m["cabine"].beam([P(-hw + .42, HELM - .38, DECK + z), P(hw - .42, HELM - .38, DECK + z)], (.235, .045), 0, up=Y)
    lantern(house, P(-.38, CAB[2] + .18, DECK + HIGH - .22))
    house["latao"].tube([P(-.38, CAB[2] + .18, DECK + HIGH - .02), P(-.38, CAB[2] + .18, DECK + HIGH + .10)], .010, 0, n=5)
    funnel(house, P(.38, CAB[2] - .63, roof_z(.38) + .09), .13, .50)
    # banco na popa e a carga
    m["madeira"].beam([P(-.95, 2.62, DECK + .38), P(.95, 2.62, DECK + .38)], (.36, .06), 2, up=Z)
    for x in (-.7, .7): m["madeira"].beam([P(x, 2.62, DECK - .01), P(x, 2.62, DECK + .36)], (.30, .07), 1, up=X)
    for c, r in ((P(-1.02, .35, DECK - .02), .25), (P(-1.05, .88, DECK - .02), .21), (P(1.06, .40, DECK - .02), .23)):
        m["boia"].tube([c, c + Z * .05, c + Z * r * 1.1, c + Z * r * 1.75, c + Z * r * 2.0, c + Z * r * 2.4], [r * .8, r, r * 1.04, r * .62, r * .26, r * .44], 0, n=9)
        m["listra"].tube([c + Z * r * 1.93, c + Z * r * 2.07], r * .32, 0, n=9)


def boarding():
    """Pranchas de 1 a 4 m ao longo de X, da borda para fora: o jogo escolhe a mais parecida com a distancia ate a terra e a estica."""
    out = {}
    for n in (1, 2, 3, 4):
        g = out[n] = Parts()
        for k in range(3): g["madeira"].beam([P(0, .235 * (k - 1), .003 * (k % 2)), P(n, .235 * (k - 1), .003 * (k % 2))], (.225, .04), (1, 4, 0)[k], up=Z)
        for k in range(n * 3):
            x = (k + .5) / 3
            g["madeira"].beam([P(x, -.33, .032), P(x, .33, .032)], (.05, .026), 3, up=Z)
    return out


def quarters(new=False):
    """O quarto no porao. new: reformado, vazio (os moveis, com a cama, sao de quarters_furniture), com as paredes que o Refit pinta. Senao abandonado: so a cama, as escotilhas e a escada do alcapao, com remendos tortos na parede e o piso gasto. Nada de buraco: e o fundo do barco."""
    H.__dict__.update(RW=RW, RD=RD, RH=RH, FINISH=None, INNER_ROWS=(0, 1, 2) if new else (2, 3, 5, 2, 6), PLANKS=(0,), LINING=2, PAINT=5)
    rnd = random.Random(8)
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    wl, fl, fu, cl = m["parede"], m["piso"], m["moveis"], m["pano"]
    co = H.tex(m, "colcha_jogador")
    x0, y1 = -RW + .12, RD - .06
    if not new: H.bed(fu, cl, x0, x0 + 1.3, y1 - 1.99, y1, 0, co)
    for g in () if new else (fu, cl, co):                             # um pe quebrado: a cama pende para esse canto
        for v in g.bm.verts: v.co.z -= .034 * max(0, y1 - v.co.y) * max(0, v.co.x - x0)
    corners = [P(-RW, 0, 0), P(RW, 0, 0), P(RW, RD, 0), P(-RW, RD, 0)]
    for a, b, n in zip(corners, corners[1:] + corners[:1], (Y, -X, -Y, X)): H.inner_wall(wl, rnd, a, b, n)

    def patch(c, along, n, size, turn, row):
        """Remendo: tabua pregada torta por cima da parede; so tem a frente, para sumir junto com a parede."""
        d = along * math.cos(turn) + Z * math.sin(turn)
        e = n.cross(d)
        q = c + n * .03
        poly(wl, [q - d * size - e * .1, q + d * size - e * .1, q + d * size + e * .1, q - d * size + e * .1],
             [(0, H.tv(row, 1)), (size * 2 / B.TILE, H.tv(row, 1)), (size * 2 / B.TILE, H.tv(row, 0)), (0, H.tv(row, 0))], n)
    if new:
        m["lambri"], trim = S.Mesh(), H.tex(m, "pintadas")
        for a, b, n in zip(corners, corners[1:] + corners[:1], (Y, -X, -Y, X)):
            d, size = (b - a).normalized(), (b - a).length
            k = round(size / .2)
            for i in range(k):
                o, u = n * (.006 + .005 * (i % 2)), i * .23
                p, q = a + d * size * i / k + o, a + d * size * (i + 1) / k + o
                H.quad(m["lambri"], [p, q, q + Z * .76, p + Z * .76], [(u, H.tv(i % 2, 1)), (u, H.tv(i % 2, 0)), (u + .5, H.tv(i % 2, 0)), (u + .5, H.tv(i % 2, 1))], n)
            H.inner_flat(trim, (a + b) / 2, d, n, size / 2, .73, .81, .024, 2)
            H.inner_flat(trim, (a + b) / 2, d, n, size / 2, 0, .1, .02, 2)
    else:
        patch(P(RW, .74, .52), Y, -X, .52, .16, 1)
        patch(P(1.24, RD, 1.62), X, -Y, .48, -.12, 4)
        patch(P(-RW, 1.75, 1.88), Y, X, .56, .09, 1)
    for y in (.95, 2.45): H.inner_port(cl, m["janela"], P(-RW, y, 0), Y, X, .2, 1.45)
    for y in (.7, 2.3): H.inner_port(cl, m["janela"], P(RW, y, 0), Y, -X, .2, 1.45)
    ribs = cl.__dict__.setdefault("vao", S.Mesh())     # cavernas: somem junto com a parede
    for y in (.2, 1.65, 3.2):                          # longe da quina: o window.gdshader decide de que parede cada ponto e
        for s in (-1, 1): ribs.beam([P(s * (RW - .05), y, 0), P(s * (RW - .05), y, RH)], (.13, .10), 2, up=X)
    k, y = 0, -.05
    while y < RD + .04:
        w = min(.232, RD + .05 - y)
        fl.beam([P(-RW - .05, y + w / 2, -.035 - .003 * (k % 2)), P(RW + .05, y + w / 2, -.035 - .003 * (k % 2))], (w - .008, .07), rnd.choice((2, 3, 5, 6)))
        y += w
        k += 1
    for c, turn, size in () if new else ((P(1.25, .75, 0), .10, .5), (P(.1, 1.15, 0), -.07, .42)):     # remendos no piso
        d = P(math.cos(turn), math.sin(turn), 0)
        fl.beam([c - d * size + Z * .012, c + d * size + Z * .012], (.21, .024), 1, up=Z)
    x = .55                                            # escada de mao, do piso ao alcapao; falta um degrau
    foot, top = P(x, RD - .62, 0), P(x, RD - .10, RH + .1)
    d = (top - foot).normalized()
    for s in (-1, 1): fu.beam([foot + X * s * .25, top + X * s * .25], (.10, .06), 3, up=X)
    for k in range(7):
        q = foot + d * (.25 + .29 * k)
        if new or k != 4: fu.beam([q - X * .235, q + X * .235 - Z * .05 * (k == 2 and not new)], (.10, .045), (1, 4)[k % 2], up=Z)
    if new:
        del m["t_colcha_jogador"]
    H.finish_room("quarto", m)


BENCH = "A"      # a mesa de trabalho: versao da oficina (tools/houses/craft.py)


def quarters_furniture():
    """Os moveis que o jogador poe onde quiser (furniture.gd): cada um com o meio na origem e a frente para -Y."""
    H.__dict__.update(RW=RW, RD=RD, RH=RH)
    parts = lambda: {k: S.Mesh() for k in ("moveis", "pano")}
    m = parts()
    H.bed(m["moveis"], m["pano"], -.65, .65, -.995, .995, 0, H.tex(m, "colcha_jogador"))
    H.finish_room("cama", m)
    m = parts()
    H.table(m, P(0, 0, 0), X)
    H.finish_room("mesa", m)
    m = parts()
    H.chair(m["moveis"], P(0, 0, 0), -Y)
    H.finish_room("cadeira", m)
    m = parts()
    H.prop(m, "bancada", BENCH, P(0, 0, 0), -Y)
    H.finish_room("bancada", m)
    # relogio de pendulo: pe, corpo com a frente escura e a caixa do mostrador
    m = parts()
    wd, cl = m["moveis"], m["pano"]
    for z0, z1, w, d in ((0, .36, .48, .34), (.36, 1.36, .36, .26), (1.36, 1.84, .50, .36)): wd.beam([P(0, 0, z0), P(0, 0, z1)], (w, d), 1, up=Y)
    for z, w, d in ((.05, .54, .40), (.375, .53, .39), (1.35, .54, .40), (1.865, .56, .42)): wd.beam([P(-w / 2, 0, z), P(w / 2, 0, z)], (d, .07), 3, up=Z)
    cl.beam([P(0, -.134, .46), P(0, -.134, 1.28)], (.25, .016), 2, up=-Y)
    for s in (-1, 1): wd.beam([P(s * .14, -.142, .43), P(s * .14, -.142, 1.31)], (.05, .044), 3, up=-Y)
    c = P(0, 0, 1.62)
    cl.tube([c - Y * .176, c - Y * .188], .205, 3, n=16)
    cl.tube([c - Y * .186, c - Y * .192], .175, 0, n=16)
    for k in range(4):
        d = P(math.sin(k * math.pi / 2), 0, math.cos(k * math.pi / 2))
        cl.beam([c + d * .125 - Y * .193, c + d * .158 - Y * .193], (.026, .006), 2, up=-Y)
    H.finish_room("relogio", m)
    m = parts()                                        # as pecas que se mexem, com o eixo na origem
    m["moveis"].beam([P(0, 0, 0), P(0, 0, -.60)], (.022, .012), 0, up=-Y)
    m["pano"].tube([P(0, .008, -.62), P(0, -.014, -.62)], .072, 3, n=12)
    H.finish_room("pendulo", m)
    for name, size, wide, out in (("hora", .085, .032, 0), ("minuto", .135, .024, .006)):
        m = parts()
        m["pano"].beam([P(0, -.006 - out, -.02), P(0, -.006 - out, size)], (wide, .006), 2, up=-Y)
        if out: m["pano"].tube([P(0, -.004 - out, 0), P(0, -.016 - out, 0)], .022, 3, n=8)
        H.finish_room(name, m)


def save(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", name + ".glb"),
                              export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK", name)


def build(what):
    random.seed(8)
    rnd = random.Random(8)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("traineira")
    if what == "moveis":
        quarters_furniture()
        return save("cabin_furniture")
    if what.startswith("quarto"):
        quarters(what == "quarto_novo")
        return save("trawler_room" + "_new" * (what == "quarto_novo"))
    m, house = Parts(), Parts()        # house: a cabine, que o jogo corta para ver quem esta dentro
    hull(m)
    deck(m, rnd)
    if what == "correio": mail_cover(m, house)
    else: cabin(house)
    hatch(m)
    helm(m, HELM)
    shaft(m)
    if what != "correio": outfit(house)
    planks = boarding()
    pieces = {"helice": (screw(), SCREW), "guia": (rudder(), P(0, RUDDER, 0)), "fixo": (m, P(0, 0, 0)), "casa": (house, P(0, 0, 0)), "leme": (wheel(), P(0, HELM + .06, DECK + .66 + .22)),
              "alcapao": (lid(), P(HATCH[1], (HATCH[2] + HATCH[3]) / 2, DECK + .030))}
    pieces.update({"prancha_%d" % n: (g, P(0, 0, 0)) for n, g in planks.items()})
    for piece, (parts, at) in pieces.items():
        every = list(parts.values()) + (list(m.values()) if piece == "casa" else list(house.values()) if piece == "fixo" else [])
        for paint, g in parts.items():
            if len(g.bm.verts): S.painted(B.finish(g, piece + "_" + paint, [o for o in every if len(o.bm.verts)])).location = at
    save("mailboat" if what == "correio" else "trawler")


if __name__ == "__main__":
    build(sys.argv[-1])
