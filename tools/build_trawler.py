"""Gera game/assets/trawler.glb e trawler_room.glb: a traineira em que o jogador mora e o quarto dela.
Uso: python tools/dev.py modelo traineira   (ou traineira/barco, traineira/quarto)

Altura 0 = linha d'agua, proa em -Y (+Z no Godot). Cada objeto se chama <peca>_<tinta>: a tinta vira cor no trawler.gd, e as
pecas que se mexem (leme, alcapao, porta) tem a origem no eixo. Pintar ou consertar nao muda o modelo.
"""
import math, os, random, sys
import bpy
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
CAB, CHAMFER, HIGH, ARCH = (.98, -1.05, 1.05), .26, 1.92, .16
HATCH, DOOR = (.10, .76, .0, .6), (-.74, -.04)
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
    low = DECK + .15
    for a, b, top in ((-1, gate[0], sheer), (gate[0], gate[1], lambda t: low), (gate[1], 1, sheer)):
        band(m["casco"], DECK - .02, top, 0, .07, a, b)
        for s in (-1, 1):
            pts = [skin(t, top(t), -.035) + Z * .03 for t in stations(a, b)]
            rail(m["borda"], [P(q.x * s, q.y, q.z) for q in pts], (.19, .07))
    transom(m["casco"], DECK - .02, sheer(1), 0)
    back = skin(1, sheer(1), -.035)
    rail(m["borda"], [P(back.x * k / 4 * 1.05, back.y - .035 + .16 * (1 - (k / 4) ** 2), back.z + .034) for k in range(-4, 5)], (.19, .07))
    for t in gate:             # ombreiras do portalo
        for s in (-1, 1):
            q = skin(t, DECK, -.035)
            rail(m["borda"], [P(q.x * s, q.y, low - .02), P(q.x * s * 1.02, q.y, sheer(t) + .058)], (.10, .184), up=X)
    # cinta: a madeira grossa que aguenta o encosto no pier
    for s in (-1, 1): rail(m["ferro"], [P((q.x + .028) * s, q.y, q.z) for q in (skin(t, DECK - .02) for t in ts)], (.075, .10))
    q = skin(1, DECK - .02)
    rail(m["ferro"], [P(q.x * k / 4 * 1.03, q.y + .028 + .16 * (1 - (k / 4) ** 2), q.z + .005) for k in range(-4, 5)], (.075, .10))
    # roda de proa
    pts = [skin(-1, z) for z in (KEEL, -.2, .3, .8, sheer(-1), sheer(-1) + .16)]
    rail(m["borda"], [P(0, q.y - .02, q.z) for q in pts], (.17, .17), up=Y)
    # cavernas por dentro da borda
    for t in (-.72, -.5, -.28, -.05, .2, .62, .9):
        if gate[0] - .05 < t < gate[1] + .05: continue
        for s in (-1, 1):
            a, b = skin(t, DECK, -.10), skin(t, sheer(t) - .01, -.10)
            m["casco"].beam([P(a.x * s, a.y, a.z), P(b.x * s, b.y, b.z)], (.06, .07), 0, up=X)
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
    while k * PITCH < skin(1, DECK).y + .02:
        a, b = k * PITCH, (k + 1) * PITCH
        k += 1
        w = min(skin(along(y, DECK), DECK).x for y in (a, min(b, skin(1, DECK).y))) - .03
        runs = [(-w, w)] if b <= y0 + .01 or a >= y1 - .01 else [(-w, x0 - .008), (x1 + .008, w)]
        for u, v in runs:
            poly(m["escuro"], [P(u, a, DECK - .08), P(v, a, DECK - .08), P(v, b, DECK - .08), P(u, b, DECK - .08)], [(0, 0)] * 4, Z)    # nada de mar pelas frestas
            z = DECK - .03 - .004 * (k % 2)
            m["madeira"].beam([P(u, (a + b) / 2, z), P(v, (a + b) / 2, z)], (PITCH - .012, .06), rnd.choice((0, 1, 2, 4, 5)), up=Z)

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


def wall(m, a, b, out, holes=(), trim="detalhe"):
    """Parede de a ate b com vaos. holes: (centro, meia largura, z0, z1, canto cortado, vidro?)"""
    g, size, d, th = m["cabine"], (b - a).length, (b - a).normalized(), .06
    us = sorted({0, size, *[size * k / 6 for k in range(1, 6)], *[c + s * w for c, w, *_ in holes for s in (-1, 1)]})
    us = [u for i, u in enumerate(us) if i == 0 or u - us[i - 1] > 1e-4]
    zs = sorted({0, HIGH - .02, *[z for h in holes for z in h[2:4]]})
    point = lambda u, z, inner: lean(a + d * u + Z * z - out * (th if inner else 0))
    crown = lambda u: roof_z((a + d * u).x) - DECK - .02
    inside = lambda u, z: any(abs(u - c) < w and z0 < z < z1 for c, w, z0, z1, *_ in holes)
    uv = [(0, .5)] * 4
    def face(pts, n): poly(g, pts, uv, n)
    for u0, u1 in zip(us, us[1:]):
        um = (u0 + u1) / 2
        for z0, z1 in zip(zs, zs[1:] + [None]):
            tops = (crown(u0), crown(u1)) if z1 is None else (z1, z1)
            if inside(um, (z0 + tops[0]) / 2): continue
            for inner in (0, 1): face([point(u0, z0, inner), point(u1, z0, inner), point(u1, tops[1], inner), point(u0, tops[0], inner)], -out if inner else out)
    for c, w, z0, z1, cut, glass in holes:
        pts = [(c - w + cut, z0), (c + w - cut, z0), (c + w, z0 + cut), (c + w, z1 - cut), (c + w - cut, z1), (c - w + cut, z1), (c - w, z1 - cut), (c - w, z0 + cut)] if cut else [(c - w, z0), (c + w, z0), (c + w, z1), (c - w, z1)]
        if cut:                                    # cantos arredondados
            for (cu, cz), i in (((c + w, z0), 1), ((c + w, z1), 3), ((c - w, z1), 5), ((c - w, z0), 7)):
                p, q = pts[i], pts[(i + 1) % 8]
                for inner in (0, 1): poly(g, [point(cu, cz, inner), point(*p, inner), point(*q, inner)], uv[:3], -out if inner else out)
        for i, p in enumerate(pts):
            q = pts[(i + 1) % len(pts)]
            if not glass and max(p[1], q[1]) < .05: continue
            into = (d * (c - (p[0] + q[0]) / 2) + Z * ((z0 + z1) / 2 - (p[1] + q[1]) / 2)).normalized()
            face([point(*p, 0), point(*q, 0), point(*q, 1), point(*p, 1)], into)
        if glass:                                  # caixilho por fora e o vidro
            ring = [point(*p, 0) + out * .012 for p in pts]
            ring = [q + (q - sum(ring, V()) / len(ring)).normalized() * .025 for q in ring]
            m[trim].loft(frame(ring, out), 0)
            pane = [lean(a + d * u + Z * z - out * th / 2) for u, z in pts]
            for n in (out, -out): poly(m["vidro"], pane, [(0, 0)] * len(pane), n)


def frame(ring, out):
    """Aro fechado de secao quadrada em volta de um vao."""
    mid = sum(ring, V()) / len(ring)
    rings = []
    for q in ring + ring[:1]:
        r = (q - mid).normalized()
        rings.append([q - r * .03 - out * .016, q + r * .03 - out * .016, q + r * .03 + out * .022, q - r * .03 + out * .022])
    return rings


def window(c, w=.27, z0=.98, z1=1.44, cut=.07): return (c, w, z0, z1, cut, True)


def cabin(m):
    hw, y0, y1 = CAB
    k = CHAMFER
    front = [P(-hw, y0 + k, DECK), P(-hw + k, y0, DECK), P(hw - k, y0, DECK), P(hw, y0 + k, DECK)]
    size = front[2].x * 2
    deep = y1 - y0 - k
    wall(m, front[0], front[1], (-X - Y).normalized())
    wall(m, front[2], front[3], (X - Y).normalized())
    wall(m, front[1], front[2], -Y, [window(size * .26, size * .19), window(size * .74, size * .19)])
    for s in (-1, 1):
        a, b = P(s * hw, y0 + k, DECK), P(s * hw, y1, DECK)
        wall(m, a, b, X * s, [window(deep * .27), window(deep * .72)])
    d0, d1 = DOOR
    side = [window(hw + (d1 + hw) / 2 + .02, .24)]
    wall(m, P(-hw, y1, DECK), P(hw, y1, DECK), Y, [((d0 + d1) / 2 + hw, (d1 - d0) / 2, -.02, 1.68, 0, False)] + side)
    # mata-juntas nas quinas e o rodape
    posts = [*front, P(hw, y1, DECK), P(-hw, y1, DECK)]
    for q in posts:
        out = (q - P(0, (y0 + y1) / 2, DECK)).normalized()
        top = roof_z(q.x) - .02
        m["detalhe"].beam([lean(q + out * .008), lean(P(q.x, q.y, top) + out * .008)], (.085, .05), 0, up=out)
    foot = [posts[-1], *posts[:-1]]
    for a, b in zip(foot, foot[1:]):
        out = (b - a).cross(Z).normalized()
        m["ferro"].beam([a + out * .02 + Z * .05, b + out * .02 + Z * .05], (.11, .05), 0, up=out)
    m["ferro"].beam([P(d1, y1 + .02, DECK + .05), P(hw, y1 + .02, DECK + .05)], (.11, .05), 0, up=Y)
    # umbral
    for x in (d0 - .02, d1 + .02): m["detalhe"].beam([lean(P(x, y1 + .015, DECK)), lean(P(x, y1 + .015, DECK + 1.70))], (.06, .05), 0, up=Y)
    m["detalhe"].beam([lean(P(d0 - .06, y1 + .018, DECK + 1.72)), lean(P(d1 + .06, y1 + .018, DECK + 1.72))], (.07, .055), 0, up=Y)


def roof(m, front, back, side, droop):
    """Teto abaulado: uma folha grossa, com a aba da frente caida."""
    hw, y0, y1 = CAB
    ys = [y0 - front, y0 - front * .5, y0, (y0 + y1) / 2, y1, y1 + back]
    xs = [-1, -.72, -.4, 0, .4, .72, 1]
    rings = []
    for y in ys:
        drop = droop * max(0, (y0 - y) / front) ** 1.6 + .04 * max(0, (y - y1) / back)
        line = [P(x * (hw + side), y, roof_z(x * (hw + side)) - drop) for x in xs]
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


def door():
    """Porta com a origem na dobradica (o lado de fora da cabine)."""
    m = Parts()
    w = DOOR[1] - DOOR[0] - .02
    for k in range(4): m["porta"].beam([P(w * (k + .5) / 4, 0, .03), P(w * (k + .5) / 4, 0, 1.64)], (w / 4 - .006, .045 - .004 * (k % 2)), 0, up=Y)
    for z in (.3, 1.4): m["ferro"].beam([P(.02, .03, z), P(w - .06, .03, z)], (.06, .016), 0, up=Y)
    m["latao"].tube([P(w - .07, .02, .85), P(w - .07, .075, .85)], [.018, .034], 0, n=7)
    return m


# ------------------------------------------------------------------ enfeites
def funnel(m, c, r, h):
    m["ferro"].tube([c - Z * .15, c + Z * .10], r * 1.25, 0, n=10)
    m["chamine"].tube([c + Z * .10, c + Z * h], r, 0, n=10)
    m["detalhe"].tube([c + Z * (h * .62), c + Z * (h * .84)], r + .012, 0, n=10)
    m["ferro"].tube([c + Z * h, c + Z * (h + .06)], r + .022, 0, n=10)
    m["escuro"].tube([c + Z * (h + .058), c + Z * (h + .064)], r - .02, 0, n=10)


def coil(m, c, r=.2):
    for k, (q, z) in enumerate(((r, .025), (r * .72, .025), (r * .92, .07), (r * .62, .07), (r * .82, .112))):
        m["corda"].tube([c + P(math.cos(a) * q, math.sin(a) * q, z) for a in (2 * math.pi * i / 12 for i in range(12))], .026, 7, n=6, closed=True)


def crate(m, c, w=.62, d=.44, h=.32):
    g = m["madeira"]
    for k in range(3):
        z = .055 + .11 * k
        for s in (-1, 1): g.beam([c + P(-w / 2, s * d / 2, z), c + P(w / 2, s * d / 2, z)], (.094, .026), (1, 4, 2)[k], up=Y)
        for s in (-1, 1): g.beam([c + P(s * (w / 2 - .03), -d / 2 + .015, z), c + P(s * (w / 2 - .03), d / 2 - .015, z)], (.094, .026), (4, 2, 1)[k], up=X)
    g.beam([c + P(-w / 2 + .03, 0, .02), c + P(w / 2 - .03, 0, .02)], (d - .04, .03), 5, up=Z)


def buoy_ring(m, c, n):
    """Boia salva-vidas na parede. n: para fora."""
    u = n.cross(Z).normalized()
    for k in range(4):
        for mat, a, b in (("boia", .14, .86), ("listra", -.14, .14)):
            pts = [c + n * .03 + (u * math.cos(t) + Z * math.sin(t)) * .20 for t in (math.pi / 2 * (k + a + (b - a) * i / 4) for i in range(5))]
            m[mat].tube(pts, .052 if mat == "boia" else .058, 0, n=8)


def lantern(m, c):
    m["latao"].tube([c, c + Z * .03], .07, 0, n=8)
    m["lampada"].tube([c + Z * .03, c + Z * .15], .052, 0, n=8)
    m["latao"].tube([c + Z * .15, c + Z * .18, c + Z * .23], [.075, .06, .015], 0, n=8)


def rope(m, a, b, sag, r=.018):
    m["corda"].tube([a.lerp(b, k / 8) - Z * sag * math.sin(math.pi * k / 8) for k in range(9)], r, 7, n=5)


def outfit(m, house):
    roof(house, .42, .30, .16, .10)
    funnel(house, P(.38, .42, roof_z(.38) + .06), .17, .62)
    # mastro na frente da cabine, com a cruzeta e o cabo ate o pau de tras
    f = P(0, -1.36, DECK)
    m["detalhe"].tube([f, f + Z * .5], .075, 0, n=8)
    m["ferro"].tube([f + Z * .5, f + Z * 3.1], [.062, .052], 0, n=8)
    m["detalhe"].tube([f + Z * 3.1, f + Z * 3.35], .066, 0, n=8)
    m["ferro"].tube([f + Z * 3.35, f + Z * 3.85], [.038, .026], 0, n=7)
    m["ferro"].beam([f + Z * 3.55 - X * .32, f + Z * 3.55 + X * .32], (.05, .05), 0, up=Z)
    b = P(-.80, 1.22, DECK)
    m["ferro"].tube([b, b + Z * 2.35], [.055, .048], 0, n=8)
    m["detalhe"].tube([b + Z * 2.35, b + Z * 2.52], .068, 0, n=8)
    rope(m, f + Z * 3.2 + Y * .06, b + Z * 2.44, .28)
    rope(m, f + Z * 3.2 - Y * .06, P(0, skin(-1, sheer(-1)).y + .1, sheer(-1) + .08), .10)
    lantern(house, P(-.38, CAB[2] + .18, DECK + HIGH - .22))
    house["latao"].tube([P(-.38, CAB[2] + .18, DECK + HIGH), P(-.38, CAB[2] + .18, DECK + HIGH + .10)], .010, 0, n=5)
    buoy_ring(house, lean(P(CAB[0], -.02, DECK + .60)), X)
    buoy_ring(house, lean(P(-CAB[0], -.02, DECK + .60)), -X)
    crate(m, P(.70, 2.30, DECK))
    coil(m, P(-.70, 2.38, DECK))
    coil(m, P(.42, -1.85, DECK), .17)


def boarding(m, st):
    """Degrau por dentro do portalo de +X, que fica, e a prancha ate o pier, que so aparece com o barco atracado."""
    y = sum(GATE) / 2
    m["madeira"].beam([P(1.19, y - .32, DECK + .115), P(1.19, y + .32, DECK + .115)], (.34, .05), 4, up=Z)
    for k in (-1, 1): m["madeira"].beam([P(1.19, y + k * .25, DECK - .005), P(1.19, y + k * .25, DECK + .095)], (.28, .06), 3, up=Y)
    a, b = P(1.38, y, DECK + .245), P(2.32, y, DECK + .10)
    d = (b - a).normalized()
    up = Z - d * d.z
    for k in range(3):
        o = Y * (.235 * (k - 1)) + up * (.003 * (k % 2))
        st["madeira"].beam([a + o, b + o], (.225, .04), (1, 4, 0)[k], up=up)
    for k in range(4):
        q = a.lerp(b, .14 + .24 * k) + up * .032
        st["madeira"].beam([q - Y * .33, q + Y * .33], (.05, .026), 3, up=up)


def quarters():
    """O quarto no porao, do jeito das casas: escada do alcapao no fundo, cama, bau, mesinha e escotilhas."""
    H.__dict__.update(RW=RW, RD=RD, RH=RH, FINISH="madeira", INNER_ROWS=(2, 4, 5, 4, 2), PLANKS=(0,), LINING=2, PAINT=5)
    rnd = random.Random(8)
    m = {k: S.Mesh() for k in ("parede", "piso", "moveis", "pano", "janela")}
    fu, cl = m["moveis"], m["pano"]
    wl = H.paint_walls(m, False)
    corners = [P(-RW, 0, 0), P(RW, 0, 0), P(RW, RD, 0), P(-RW, RD, 0)]
    for a, b, n in zip(corners, corners[1:] + corners[:1], (Y, -X, -Y, X)): H.inner_wall(wl, rnd, a, b, n)
    for y in (.95, 2.45): H.inner_port(cl, m["janela"], P(-RW, y, 0), Y, X, .2, 1.45)
    for y in (.7, 2.3): H.inner_port(cl, m["janela"], P(RW, y, 0), Y, -X, .2, 1.45)
    ribs = cl.__dict__.setdefault("vao", S.Mesh())     # cavernas: somem junto com a parede
    for y in (.12, 1.65, 3.2):
        for s in (-1, 1): ribs.beam([P(s * (RW - .05), y, 0), P(s * (RW - .05), y, RH)], (.13, .10), 2, up=X)
    H.floor_inside(m, rnd)
    H.bed(fu, cl, -RW + .12, -RW + 1.42, RD - 2.05, RD - .06, 0, H.tex(m, "colcha_jogador"))
    H.chest(m, P(-RW + .77, RD - 2.42, 0), X)
    x = .55                                            # escada de mao, do piso ao alcapao
    foot, top = P(x, RD - .62, 0), P(x, RD - .10, RH + .1)
    d = (top - foot).normalized()
    n = d.cross(X).normalized()
    for s in (-1, 1): fu.beam([foot + X * s * .25, top + X * s * .25], (.10, .06), 3, up=X)
    for k in range(7):
        q = foot + d * (.25 + .29 * k)
        fu.beam([q - X * .235, q + X * .235], (.10, .045), (1, 4)[k % 2], up=Z)
    t = P(RW - .42, 1.5, 0)
    H.table(m, t, Y, .84, .62)
    H.bench(m, t - X * .56, Y)
    H.oil_lamp(m, t + P(.12, .2, .772), 1.1)
    H.cup(m, t + P(-.1, -.14, .77), H.FLORAL, d=-X)
    fu.beam([P(RW - .13, 2.35, 1.80), P(RW - .13, 3.1, 1.80)], (.24, .035), 1, up=Z)
    H.books(m, rnd, P(RW - .13, 2.4, 0), P(RW - .13, 2.8, 0), 1.818, .2, -X)
    H.jar(m, P(RW - .13, 2.95, 1.818), 5, 1.2)
    for k, row in enumerate((5, 0, 5, 0, 5)): cl.beam([P(-.28, .85 + k * .26, .006), P(.62, .85 + k * .26, .006)], (.26, .012), row, up=Z)
    H.finish_room("quarto", m)


def save(name):
    bpy.ops.export_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", name + ".glb"),
                              export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK", name)


def build(what):
    random.seed(8)
    rnd = random.Random(8)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("traineira")
    if what == "quarto":
        quarters()
        return save("trawler_room")
    m, house, plank = Parts(), Parts(), Parts()        # house: a cabine, que o jogo corta para ver quem esta dentro
    hull(m)
    deck(m, rnd)
    cabin(house)
    hatch(m)
    helm(m, CAB[1] + .30)
    outfit(m, house)
    boarding(m, plank)
    pieces = {"fixo": (m, P(0, 0, 0)), "casa": (house, P(0, 0, 0)), "prancha": (plank, P(0, 0, 0)), "leme": (wheel(), P(0, CAB[1] + .36, DECK + .66 + .22)),
              "alcapao": (lid(), P(HATCH[1], (HATCH[2] + HATCH[3]) / 2, DECK + .030)), "porta": (door(), P(DOOR[0] + .01, CAB[2] - .03, DECK))}
    for piece, (parts, at) in pieces.items():
        every = list(parts.values()) + (list(m.values()) if piece == "casa" else list(house.values()) if piece == "fixo" else [])
        for paint, g in parts.items():
            if len(g.bm.verts): S.painted(B.finish(g, piece + "_" + paint, [o for o in every if len(o.bm.verts)])).location = at
    save("trawler")


if __name__ == "__main__":
    build(sys.argv[-1])
