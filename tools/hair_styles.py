"""Cabelo e barba esculpidos numa massa so: cada mecha e uma onda larga na superficie, com a ponta recortada na barra."""
import math
import new_body as nb
from rig import V, head_pt, smooth

CROWN = 1.458
ROWS = (0, .07, .16, .28, .42, .58, .74, .88, 1)


def strand(th, z, off, hug=0):
    """Segue a cabeca e, abaixo dela, cai reta; hug = quanto acompanha a nuca em vez disso."""
    p = head_pt(th, max(z, 1.235), off)
    if z < 1.235:
        k = min(1, (1.235 - z) / .40)
        p.x *= 1 - .16 * k * k
        p.y += .010 * k
        p.z = z
        if hug: p = p.lerp(head_pt(th, z, off), hug)
    return p


def mass(g, bounds, locks, vol=.034, top=.034, amp=.014, edge=.55, thick=.024, crown=(0, .02), m=8, wave=0, hug=0):
    """bounds: (angulo, altura do vale, quanto a raiz gira) entre uma mecha e outra, em volta da cabeca.
    locks: (altura da ponta, desvio da ponta, forma: 1 = pontuda, 2 = redonda, quanto abre para fora, relevo)."""
    cols = []
    ring = bounds + [(bounds[0][0] + 360, *bounds[0][1:])]
    for (a0, z0, s0), (a1, z1, s1), (tip, lean, p, flare, rel) in zip(ring, ring[1:], locks):
        for k in range(m):
            v = 2 * k / m - 1
            u = (v + 1) / 2
            f = abs(v) ** p
            z = tip + ((z0 if v < 0 else z1) - tip) * f
            cols.append((a0 + (a1 - a0) * u + lean * (1 - abs(v)), s0 + (s1 - s0) * u, z, v, flare, rel))
    inner, rows, tags = [[], []], [[] for _ in ROWS], []
    for a, sw, zb, v, flare, rel in cols:
        th = math.radians(a)
        inner[0].append(strand(th, max(zb + .02, 1.225), -.034))
        o0 = vol * edge
        inner[1].append(strand(th, zb + .014, o0 - thick, hug))
        for j, t in enumerate(ROWS):
            z = zb + (CROWN - zb) * t
            o = o0 + (vol - o0) * smooth(0, .30, t)
            o += (top - vol) * smooth(.45, 1, t)
            o += amp * rel * ((1 - v * v) ** .6 - .45) * (1 - .55 * t) * (1 if edge > .2 else smooth(-.02, .14, t))
            o += flare * (1 - abs(v)) * max(0, 1 - t / .34) ** 1.6
            aa = th + math.radians(sw) * t
            if wave: o += wave * math.sin((z - zb) * 46 + a * .06) * (1 - smooth(.55, .95, t))
            q = strand(aa, z, o, hug) + V((0, 0, top * t * t))
            rows[j].append(q + V((crown[0], crown[1], 0)) * t ** 3)
        tags.append("hair" if 104 < abs((a + 180) % 360 - 180) else "head")
    mid = sum(rows[-1], V()) / len(cols)
    for k, up in ((.68, .016), (.34, .027)):
        rows.append([V((mid.x + (p.x - mid.x) * k, mid.y + (p.y - mid.y) * k, p.z + up)) for p in rows[len(ROWS) - 1]])
    g.rings(inner + rows, "hair.hair", tags * (len(ROWS) + 2) + ["head", "head"], cap=(0, .003))


def tuft(g, pts, w, th=.45, tag="head"):
    """Mecha solta e gorda por cima da massa. pts: (angulo, altura, distancia)."""
    P = [strand(math.radians(a), z, o) for a, z, o in pts]
    ups = [V((p.x, p.y, max(0, p.z - 1.36) * 2.2)).normalized() for p in P]
    g.rings(nb.lock(P, ups, w, th), "hair.hair", tag)


def spike(g, x, y, d, long, w):
    """Mecha espetada no alto da cabeca: nasce em (x, y) e sai na direcao d, curvando para a frente."""
    root = V((x, y, 1.500 - 2.6 * (x * x + y * y)))
    d = V(d).normalized()
    side = d.cross(V((0, 0, 1))).normalized()
    up = side.cross(d).normalized()
    P = [root - d * .030, root + d * long * .30, root + d * long * .68 - up * long * .05, root + d * long - up * long * .20]
    g.rings(nb.lock(P, [up] * 4, [w * .95, w, w * .66, .004], .62), "hair.hair", "head")


def around(front, fl, side, sl, nape, nl, gap=1.272):
    """Monta a volta inteira. front/fl: franja de -58 a 58; side: (altura) da mecha na frente da orelha; nape: vales da nuca, de 114 a 246."""
    low, arch = gap - .062, (gap, 0, 2.6, 0, 0)   # a orelha fica num arco
    b = [(-114, low, 0), (-79, low, 0)] + front + [(79, low, 0), (114, low, 0)]
    l = [arch, sl[0]] + fl + [sl[1], arch]
    first, last = nape[0], nape[-1]
    b += [(first[0], first[1], 0)] + [(a, z, 0) for a, z in nape[1:]]
    l += [((low + first[1]) / 2, 0, 1, 0, 0)] + nl + [((low + last[1]) / 2, 0, 1, 0, 0)]
    return b, l


# ---------------------------------------------------------------- longo
def long_(g):
    b, l = around([(-60, 1.288, 14), (-26, 1.372, 4), (2, 1.332, -22), (32, 1.318, -34), (60, 1.284, -22)],
                  [(1.262, -7, 1.5, .004, 1), (1.292, 7, 1.5, .006, 1.1), (1.284, 8, 1.5, .006, 1.1), (1.250, 6, 1.5, .004, 1)],
                  None, [(1.075, 0, 1.3, .004, .8), (1.075, 0, 1.3, .004, .8)],
                  [(118, 1.010), (143, .985), (168, .975), (194, .980), (219, .990), (242, 1.010)],
                  [(.925, -3, 1.7, .012, 1.3), (.895, -2, 1.7, .012, 1.3), (.880, 0, 1.7, .012, 1.3), (.898, 2, 1.7, .012, 1.3), (.922, 3, 1.7, .012, 1.3)])
    mass(g, b, l, vol=.038, top=.036, amp=.020)
    tuft(g, [(-24, 1.462, .020), (4, 1.420, .046), (24, 1.360, .050), (36, 1.292, .034)], [.040, .058, .050, .016], .40)
    tuft(g, [(-28, 1.462, .020), (-42, 1.410, .044), (-52, 1.345, .044), (-58, 1.270, .026)], [.034, .048, .042, .014], .40)


# ---------------------------------------------------------------- curto
def short(g):
    b, l = around([(-60, 1.300, 10), (-34, 1.378, 4), (-4, 1.352, -20), (28, 1.338, -30), (60, 1.292, -18)],
                  [(1.290, -5, 1.6, .004, 1), (1.318, 7, 1.6, .010, 1.1), (1.304, 7, 1.6, .010, 1.1), (1.276, 5, 1.6, .004, 1)],
                  None, [(1.196, 0, 1.8, 0, .4), (1.196, 0, 1.8, 0, .4)],
                  [(118, 1.190), (149, 1.165), (180, 1.155), (211, 1.165), (242, 1.190)],
                  [(1.140, -2, 1.8, .004, 1), (1.118, -2, 1.8, .006, 1.1), (1.118, 2, 1.8, .006, 1.1), (1.140, 2, 1.8, .004, 1)])
    mass(g, b, l, vol=.032, top=.040, amp=.015, hug=.8)
    for q, w in (([(-34, 1.440, .024), (-14, 1.440, .066), (12, 1.405, .072), (32, 1.345, .044)], [.040, .062, .054, .018]),
                 ([(-70, 1.462, .030), (0, 1.478, .050), (48, 1.440, .062), (58, 1.370, .040)], [.036, .058, .054, .018]),
                 ([(-32, 1.436, .020), (-44, 1.412, .048), (-52, 1.365, .046), (-58, 1.306, .026)], [.032, .046, .040, .014])):
        tuft(g, q, w, .48)


def nape(tips=(1.142, 1.120), side=1.190, low=1.160):
    """Nuca curta em quatro mechas: vales e pontas para around()."""
    a, b = tips
    return ([(118, side), (149, low + .005), (180, low - .005), (211, low + .005), (242, side)],
            [(a, -2, 1.8, .004, 1), (b, -2, 1.8, .006, 1.1), (b, 2, 1.8, .006, 1.1), (a, 2, 1.8, .004, 1)])


def back_swept(g):   # penteado para tras: testa livre e topo alto
    n, nl = nape()
    b, l = around([(-60, 1.296, 0), (-38, 1.352, 0), (-13, 1.386, 0), (13, 1.388, 0), (38, 1.354, 0), (60, 1.296, 0)],
                  [(1.334, 0, 2, 0, .8), (1.384, 0, 2, 0, 1.1), (1.402, 0, 2, 0, 1.2), (1.386, 0, 2, 0, 1.1), (1.336, 0, 2, 0, .8)],
                  None, [(1.196, 0, 1.8, 0, .4)] * 2, n, nl)
    mass(g, b, l, vol=.036, top=.050, amp=.018, edge=.06, thick=.018, hug=.8, crown=(0, .045))


def undercut(g):   # raspado dos lados, topo comprido jogado para o lado
    b, l = around([(-60, 1.310, 0), (0, 1.392, 0), (60, 1.310, 0)], [(1.372, 0, 2, 0, 0)] * 2, None, [(1.205, 0, 2, 0, 0)] * 2,
                  [(118, 1.190), (180, 1.165), (242, 1.190)], [(1.170, 0, 2.2, 0, 0)] * 2)
    mass(g, b, l, vol=.010, top=.026, amp=0, hug=.95, edge=.8, thick=.016)
    for q, w in (([(-150, 1.452, .020), (-120, 1.462, .040), (-88, 1.438, .046), (-80, 1.396, .026)], [.040, .058, .050, .018]),
                 ([(150, 1.452, .020), (120, 1.462, .042), (92, 1.432, .052), (84, 1.382, .032)], [.044, .062, .054, .020]),
                 ([(178, 1.476, .020), (178, 1.450, .040), (178, 1.408, .044), (176, 1.366, .026)], [.050, .066, .056, .020]),
                 ([(-40, 1.446, .010), (-44, 1.442, .034), (-54, 1.412, .034), (-61, 1.366, .014)], [.036, .050, .044, .016]),
                 ([(-30, 1.440, .016), (-8, 1.438, .064), (22, 1.408, .074), (40, 1.356, .046)], [.044, .068, .060, .020]),
                 ([(-80, 1.462, .030), (0, 1.480, .046), (52, 1.440, .064), (64, 1.376, .042)], [.040, .064, .058, .020])):
        tuft(g, q, w, .50, "head")


def wavy(g):   # ondulado medio, ate a base do pescoco
    b, l = around([(-60, 1.290, 12), (-18, 1.376, 2), (20, 1.330, -18), (60, 1.282, -20)],
                  [(1.268, -9, 1.6, .008, 1.1), (1.302, 7, 1.6, .010, 1.1), (1.262, 9, 1.6, .008, 1.1)],
                  None, [(1.120, 0, 1.6, .014, 1), (1.120, 0, 1.6, .014, 1)],
                  [(118, 1.105), (149, 1.080), (180, 1.070), (211, 1.080), (242, 1.105)],
                  [(1.040, -4, 1.8, .022, 1.2), (1.015, -3, 1.8, .022, 1.2), (1.015, 3, 1.8, .022, 1.2), (1.040, 4, 1.8, .022, 1.2)])
    mass(g, b, l, vol=.042, top=.040, amp=.018, wave=.011)
    tuft(g, [(-16, 1.460, .020), (10, 1.424, .050), (34, 1.366, .052), (50, 1.290, .040)], [.042, .062, .054, .018], .42)
    tuft(g, [(-22, 1.460, .020), (-38, 1.414, .046), (-52, 1.350, .050), (-60, 1.272, .036)], [.036, .052, .046, .016], .42)


def messy(g):   # curto baguncado: camadas de pontas grossas que abrem para fora
    b, l = around([(-60, 1.306, 8), (-30, 1.366, 4), (0, 1.354, -4), (30, 1.352, -12), (60, 1.300, -12)],
                  [(1.276, -6, 1.4, .010, 1), (1.302, -5, 1.4, .014, 1.1), (1.296, 6, 1.4, .014, 1.1), (1.270, 7, 1.4, .010, 1)],
                  None, [(1.190, 0, 1.6, 0, .5)] * 2, *nape((1.134, 1.110)))
    mass(g, b, l, vol=.032, top=.036, amp=.016, hug=.75)
    for a, z, w, tip, out, k in ((-34, 1.455, .054, 1.366, .066, -8), (4, 1.462, .060, 1.384, .080, 8), (44, 1.455, .056, 1.360, .070, 10), (88, 1.452, .060, 1.350, .066, 8), (-84, 1.452, .060, 1.356, .066, -8),
                                 (128, 1.450, .062, 1.326, .070, 8), (-130, 1.450, .062, 1.332, .070, -8), (176, 1.448, .064, 1.310, .074, 6), (152, 1.330, .058, 1.200, .052, 6), (-150, 1.335, .058, 1.208, .052, -6)):
        tuft(g, [(a, z, .022), (a + k * .3, z - (z - tip) * .32, .050), (a + k * .8, z - (z - tip) * .70, .056), (a + k * 1.5, tip, out)], [w * .72, w, w * .84, .014], .46)
    spike(g, .010, .025, (.35, -.35, 1), .075, .034)


# ---------------------------------------------------------------- presos
def ponytail(g):   # rabo de cavalo alto com elastico
    b, l = around([(-60, 1.296, 10), (-14, 1.394, 2), (22, 1.352, -18), (60, 1.286, -20)],
                  [(1.262, -7, 1.5, .004, 1), (1.306, 7, 1.5, .008, 1.1), (1.256, 6, 1.5, .004, 1)],
                  None, [(1.120, 0, 1.4, .006, .7)] * 2, [(118, 1.200), (150, 1.180), (180, 1.172), (210, 1.180), (242, 1.200)], [(1.178, 0, 2, 0, .5)] * 4)
    mass(g, b, l, vol=.026, top=.030, amp=.013, crown=(0, .035), hug=.9)
    tuft(g, [(-16, 1.456, .014), (10, 1.420, .038), (32, 1.360, .040), (46, 1.284, .028)], [.036, .054, .046, .016], .40)
    g.tube([(0, .150, 1.420), (0, .190, 1.450), (0, .218, 1.466)], [.046, .040, .042], "hair.hair", "tail", n=10)
    g.tube([(0, .192, 1.450), (0, .222, 1.468)], [.052, .052], "t0.plain", "tail", n=10)
    for x, w, zt in ((.030, .74, 1.090), (-.032, .74, 1.070), (0, 1.0, 1.010)):
        P = [V(q) for q in ((x * .3, .210, 1.464), (x * .8, .278, 1.486), (x * 1.2, .334, 1.420), (x * 1.5, .346, 1.300), (x * 1.4, .322, 1.170), (x * 1.1, .286, zt))]
        g.rings(nb.lock(P, [V((0, .4, 1)), V((0, .5, 1)), V((0, 1, .4)), V((0, 1, 0)), V((0, 1, -.2)), V((0, 1, -.3))], [.034 * w, .068 * w, .088 * w, .086 * w, .066 * w, .016], .66), "hair.hair", "tail")


def low_tail(g):   # rabo baixo, franja para o outro lado
    b, l = around([(-60, 1.284, 22), (-32, 1.318, 34), (-2, 1.332, 22), (26, 1.374, -4), (60, 1.290, -14)],
                  [(1.250, -6, 1.5, .004, 1), (1.284, -8, 1.5, .006, 1.1), (1.294, -7, 1.5, .006, 1.1), (1.264, 7, 1.5, .004, 1)],
                  None, [(1.150, 0, 1.6, .004, .7)] * 2, [(118, 1.185), (150, 1.160), (180, 1.150), (210, 1.160), (242, 1.185)], [(1.155, 0, 2, 0, .6)] * 4)
    mass(g, b, l, vol=.032, top=.034, amp=.016, hug=.9)
    tuft(g, [(24, 1.462, .020), (-4, 1.420, .044), (-24, 1.360, .048), (-38, 1.292, .034)], [.040, .058, .050, .016], .40)
    X = V((1, 0, 0))
    g.tube([(0, .150, 1.200), (0, .222, 1.178)], [.056, .040], "hair.hair", "tail", n=10, up=X)
    g.tube([(0, .214, 1.182), (0, .242, 1.170)], [.048, .048], "t0.plain", "tail", n=10, up=X)
    for x, w, zt in ((.026, .74, .985), (-.026, .74, .965), (0, 1.0, .915)):
        P = [V(q) for q in ((x * .3, .232, 1.174), (x, .286, 1.135), (x * 1.5, .304, 1.050), (x * 1.2, .280, zt))]
        g.rings(nb.lock(P, [V((0, .6, 1)), V((0, 1, .5)), V((0, 1, 0)), V((0, 1, -.3))], [.034 * w, .062 * w, .060 * w, .014], .72), "hair.hair", "tail")


def bob(g):   # chanel: franja reta e pontas viradas para dentro
    b = [(-60, 1.285, 0), (-20, 1.312, 0), (20, 1.312, 0), (60, 1.285, 0)]
    l = [(1.284, 0, 2, .004, 1), (1.292, 0, 2, .006, 1), (1.284, 0, 2, .004, 1)]
    b += [(64, 1.130, 0), (101, 1.108, 0), (140, 1.100, 0), (180, 1.098, 0), (220, 1.100, 0), (259, 1.108, 0), (296, 1.130, 0)]
    l += [(1.207, 0, 1, 0, 0)] + [(1.066, 0, 2, -.016, 1.1)] * 6 + [(1.207, 0, 1, 0, 0)]
    mass(g, b, l, vol=.050, top=.036, amp=.018, edge=.60, thick=.028)


def braids(g, spline):   # risca no meio e duas trancas
    b, l = around([(-60, 1.286, 16), (0, 1.420, 0), (60, 1.286, -16)], [(1.292, -14, 1.35, .008, 1.1), (1.292, 14, 1.35, .008, 1.1)],
                  None, [(1.190, 0, 1.6, .002, .6)] * 2, [(118, 1.190), (150, 1.165), (180, 1.175), (210, 1.165), (242, 1.190)], [(1.155, 0, 2, 0, .7)] * 4)
    mass(g, b, l, vol=.028, top=.028, amp=.014, hug=.9)
    for s in (1, -1):
        tuft(g, [(5 * s, 1.462, .016), (22 * s, 1.424, .038), (40 * s, 1.366, .044), (56 * s, 1.284, .030)], [.036, .056, .050, .016], .40)
        pts = [V(p) for p in spline([(s * .150, .098, 1.128), (s * .170, .030, 1.074), (s * .178, -.060, 1.052), (s * .170, -.140, 1.008), (s * .160, -.192, .936), (s * .152, -.208, .850)], 12)]
        walk, keep = 0, [pts[0]]
        for p, q in zip(pts, pts[1:]):   # gomos gordos, bem encaixados
            walk += (q - p).length
            if walk > .040: walk, keep = 0, keep + [q]
        g.tube([(s * .135, .110, 1.215), (s * .150, .112, 1.165), keep[0]], [.032, .038, .040], "hair.hair", "head", n=8, up=V((0, 1, 0)))
        for i, p in enumerate(keep):
            g.ball(p, .050 - .0014 * i, "hair.hair", "head", n=8, m=6, squash=(1.10 if i % 2 else .94, .94 if i % 2 else 1.10, .78))
        e = keep[-1]
        g.tube([e + V((0, 0, -.022)), e + V((0, 0, -.050))], [.030, .030], "t0.plain", "head", n=8, up=V((0, 1, 0)))
        g.tube([e + V((0, 0, -.046)), e + V((0, 0, -.078)), e + V((0, 0, -.118))], [.022, .038, .010], "hair.hair", "head", n=8, up=V((0, 1, 0)))


def curls(g):   # cachos grandes presos num coque
    b, l = around([(-60, 1.316, 0), (0, 1.392, 0), (60, 1.316, 0)], [(1.372, 0, 2, 0, 0)] * 2, None, [(1.215, 0, 1.8, 0, 0)] * 2,
                  [(118, 1.185), (150, 1.160), (180, 1.155), (210, 1.160), (242, 1.185)], [(1.140, 0, 2, .004, 1)] * 4)
    mass(g, b, l, vol=.022, top=.026, amp=.010, hug=.9)
    H = lambda a, z, o: head_pt(math.radians(a), z, o)
    rows = [(1.322, .046, (-60, 60)), (1.376, .056, (-40, 40)), (1.392, .060, (-13, 14)), (1.345, .056, (80, 108, -80, -108)), (1.262, .058, (132, 162, -132, -162)), (1.205, .046, (147, 180, -147)), (1.345, .062, (140, -140)),
            (1.432, .064, (-34, 34, 74, -74, 112, -112, 150, -150)), (1.470, .070, (0, 90, -90, 180))]
    for i, (z, rad, angs) in enumerate(rows):
        for k, a in enumerate(angs): g.ball(H(a, z + .008 * (k % 2), .014), rad * (1 + .06 * ((k + i) % 2)), "hair.hair", "head", n=8, m=6, squash=(1, 1, .94))
    c = V((0, .232, 1.330))
    g.tube([(0, .150, 1.330), (0, .212, 1.330)], [.064, .064], "t0.plain", "head.coque", n=10, up=V((1, 0, 0)))
    g.ball(c + V((0, .026, 0)), .072, "hair.hair", "head.coque", n=8, m=6)
    for k in range(4):
        a = 2 * math.pi * (k + .5) / 4
        g.ball(c + V((.056 * math.sin(a), .022, .056 * math.cos(a))), .056, "hair.hair", "head.coque", n=8, m=6)


def bald(g):   # calvo: faixa de mechas grossas que contorna a orelha
    marks = [(61, 1.262), (79, 1.212), (114, 1.212), (140, 1.170), (166, 1.156), (194, 1.156), (220, 1.170), (246, 1.212), (281, 1.212), (299, 1.262)]
    tips = [(1.190, 1.5, .6), (1.274, 2.6, 0), (1.128, 1.9, 1), (1.108, 1.9, 1.1), (1.100, 1.9, 1.1), (1.108, 1.9, 1.1), (1.128, 1.9, 1), (1.274, 2.6, 0), (1.190, 1.5, .6)]
    rs = []
    for i, ((a0, z0), (a1, z1), (tip, p, rel)) in enumerate(zip(marks, marks[1:], tips)):
        for k in range(8 + (i == len(tips) - 1)):
            v = 2 * k / 8 - 1
            a, z = a0 + (a1 - a0) * (v + 1) / 2, tip + ((z0 if v < 0 else z1) - tip) * abs(v) ** p
            th, o = math.radians(a), .026 + .016 * rel * ((1 - v * v) ** .6 - .45)
            o *= smooth(58, 74, min(a, 360 - a)) * .7 + .3
            top = 1.338 + .012 * (1 - abs(v)) - .030 * (1 - smooth(60, 76, min(a, 360 - a)))
            rs.append([head_pt(th, z + .01, -.012), head_pt(th, z, o * .5), head_pt(th, z + (top - z) * .22, o), head_pt(th, z + (top - z) * .60, o), head_pt(th, top - .010, o * .62), head_pt(th, top, -.006)])
    g.rings(rs, "hair.hair", "head")


# ---------------------------------------------------------------- barba
TOP = [(0, 1.098), (13, 1.100), (22, 1.112), (31, 1.136), (44, 1.156), (58, 1.182), (70, 1.226), (84, 1.268)]
LOW = [(0, 1.052), (30, 1.052), (50, 1.060), (64, 1.078), (74, 1.104), (84, 1.150)]


def at(table, a):
    return next(p + (q - p) * (a - x) / (y - x) for (x, p), (y, q) in zip(table, table[1:]) if x <= a <= y)


def skin(tree, a, z, o):
    """Ponto da pele nova (tree: a cabeca pronta) na altura z, com folga o."""
    q = head_pt(math.radians(a), z, 0)
    d = V((q.x, q.y + .02, 0)).normalized()
    hit = nb.outer(tree, V((0, -.02, z)), d)
    return (hit or q) + d * o


def mustache(g, tree, w=1.0, curl=0):
    """Deitado embaixo do nariz, desce pelos cantos da boca; curl levanta as pontas."""
    for s in (1, -1):
        q = [(s * -1.5, 1.140, .004), (s * 10, 1.141, .008), (s * 20, 1.131, .009), (s * 29, 1.108 + curl * .3, .010)]
        r = [.012, .015, .015, .009]
        if curl: q, r = q[:3] + [(s * 31, 1.122, .010), (s * 40, 1.122 + curl, .010)], [.014, .017, .016, .012, .004]
        P = [skin(tree, *k) for k in q]
        ups = [(head_pt(math.radians(a), z, .1) - head_pt(math.radians(a), z, 0)).normalized() for a, z, _ in q]
        g.rings(nb.lock(P, ups, [x * w for x in r], .85), "hair.hair", "head")


def beard(g, tree, full=.028, drop=.026, blocks=5, amp=.012, p=2.4, stache=1.0, long=0):
    """Barba com volume: nasce fina na costeleta, engorda no queixo e fecha por baixo dele, ate o pescoco. blocks: quantas mechas na barra."""
    def H(a, z, o):
        q = skin(tree, a, max(z, 1.070), o)
        return V((q.x, q.y, z)) if z < 1.070 else q
    rs, n = [], 48
    for i in range(n + 1):
        a = 84 - 168 * i / n
        m = abs(a)
        t, j, fade = at(TOP, m), at(LOW, m), 1 - .80 * smooth(50, 84, m)
        v = abs(((a / 168 + .5) * blocks) % 1 * 2 - 1)
        rid = amp * ((1 - v * v) ** .6 - .45)
        f = (full * (.80 + .20 * math.cos(math.radians(a))) + rid) * fade
        low = drop * fade * (1 - v ** p * .75) + long * max(0, math.cos(math.radians(a * 1.35))) ** 1.6 * (1 - .22 * v ** p)
        d = t - j
        tip = H(a, max(j, 1.062), f * .80)
        tip = V((tip.x * (1 - 2.6 * max(0, low - .03)), tip.y * (1 + .3 * long), tip.z - low))
        und = H(a, 1.062, -.030)
        rs.append([H(a, t + .002, -.012), H(a, t, .003), H(a, t - d * .16, .004 + f * .62), H(a, t - d * .45, .004 + f), H(a, j + d * .18, .004 + f), tip,
                   V((tip.x * .82, tip.y * .82, tip.z + .004)), V((und.x * .60, und.y * .60 - .010, 1.046)) if m < 66 else H(a, j + .010, -.016)])
    g.rings(rs, "hair.hair", "head")
    mustache(g, tree, stache)
