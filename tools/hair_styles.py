"""Cabelo e barba: uma capa lisa com o contorno desenhado, risca marcada e poucas mechas grandes por cima."""
import math
import new_body as nb
from rig import HEAD, V, head_pt, lerp_profile, smooth

EDGE = 1.300   # dali para cima o cabelo e uma cupula
ARC = .270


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


def turn(a): return abs((a + 180) % 360 - 180)


def hem(front, side):
    """Contorno da barra em volta da cabeca: (angulo, altura, folga). side vale para os dois lados, da tempora a nuca."""
    return sorted(front + side + [(-a, *k) for a, *k in side if a < 180])


def over(th, up, vol, top, n=2.3, hug=0):
    """Superficie do cabelo cheio. up: distancia andada acima (ou abaixo) da linha EDGE; o alto fecha numa cupula, em vez de seguir o cranio, que afina.
    Devolve o ponto e a direcao para fora."""
    if up <= 0:
        p = strand(th, EDGE + up, vol, hug)
        return p, V((math.sin(th), -math.cos(th), 0))
    f = min(1, up / ARC) * math.pi / 2
    base = head_pt(th, EDGE, vol)
    cy = lerp_profile(HEAD, EDGE)[2]
    c, h = math.cos(f) ** (2 / n), math.sin(f) ** (2 / n)
    return V((base.x * c, cy + (base.y - cy) * c, EDGE + (1.478 + top - EDGE) * h)), V((math.sin(th) * c, -math.cos(th) * c, h)).normalized()


def coat(g, line, vol=.034, top=.024, part=None, deep=.012, hug=0, lift=None, wave=0, thick=.022, body=.10, n=2.3):
    """O cabelo inteiro numa capa lisa. line: hem(). part: angulo da risca. lift: (angulo, largura, quanto) do topete.
    wave: ondula o contorno. n: quanto o alto e cheio (2 = redondo, 3 = quadrado)."""
    ts = (0, .04, .10, .18, .28, .39, .51, .63, .74, .84, .93)
    cols = []
    for (a0, z0, o0), (a1, z1, o1) in zip(line, line[1:] + [(line[0][0] + 360, *line[0][1:])]):
        m = max(1, math.ceil((a1 - a0) / 9))
        cols += [(a0 + (a1 - a0) * i / m, z0 + (z1 - z0) * i / m, o0 + (o1 - o0) * i / m) for i in range(m)]
    if part is not None:
        cols = [k for k in cols if min(abs(k[0] - part - d) for d in (-5, 0, 5)) > 2.4 or k[0] in [q[0] for q in line]]
        for d in (-5, 0, 5):
            if all(abs(k[0] - part - d) > 2 for k in cols):
                x, y = max(k for k in cols if k[0] < part + d), min(k for k in cols if k[0] > part + d)
                t = (part + d - x[0]) / (y[0] - x[0])
                cols.append((part + d, x[1] + (y[1] - x[1]) * t, x[2] + (y[2] - x[2]) * t))
        cols.sort()
    inner, rows, shade = [[], []], [[] for _ in ts], []
    for a, zb, e in cols:
        th = math.radians(a)
        inner[0].append(strand(th, max(zb + .02, 1.225), -.034))
        inner[1].append(strand(th, zb + .010, e - thick, hug))
        crease = nb.bump(turn(a - part), 0, 9) if part is not None else 0
        start = zb - EDGE
        if start > 0:   # testa alta: comeca ja na cupula, na mesma altura
            start = ARC * 2 / math.pi * math.asin(min(1, start / (1.478 + top - EDGE)) ** (n / 2))
        for j, t in enumerate(ts):
            s = (ARC - start) * t
            p, d = over(th, start + s, vol, top, n, hug)
            p = strand(th, zb + s, e, hug).lerp(p, smooth(0, body, s)) if s < body else p
            o = wave * math.sin((1.30 - p.z) * 38) * smooth(0, .10, 1.32 - p.z) - deep * crease * smooth(0, .15, t) * (1 - .5 * t)
            if lift: o += lift[2] * nb.bump(turn(a - lift[0]), 0, lift[1]) * smooth(0, .30, t) * (1 - smooth(.55, 1, t))
            rows[j].append(p + d * o)
            shade.append((rows[j][-1], 1 - .06 * (1 - smooth(0, .25, t)) - .13 * smooth(.45, 1, t) - .16 * crease * smooth(0, .2, t)))
        shade += [(inner[0][-1], .7), (inner[1][-1], .74)]
    last = rows[-1]
    c = V((0, sum(p.y for p in last) / len(last), max(p.z for p in last) + .004))
    for k in (.62, .28):
        rows.append([V((p.x * k, c.y + (p.y - c.y) * k, c.z + (p.z - c.z) * k * k)) for p in last])
        shade += [(p, .87) for p in rows[-1]]
    shade.append((c, .87))
    g.even = True
    g.shade = getattr(g, "shade", []) + shade
    tags = ["hair" if turn(a) > 104 and z < 1.12 else "head" for a, z, _ in cols]
    g.rings(inner + rows, "hair.fios", tags * (len(ts) + 2) + ["head"] * 2)
    s, w = g.solids[-1], len(cols)   # os fios nascem na barra e seguem cada coluna ate o alto
    s["v"][-1] = c
    us, vs = [k[0] / 360 for k in cols], [[0] * w, [0] * w, [0] * w]
    for a, b in zip(rows, rows[1:]): vs.append([v + (q - p).length / .90 for v, p, q in zip(vs[-1], a, b)])
    def uv(q, col):
        i, r = q % w, q // w
        return (us[i] + (1 if i == 0 and col else 0), vs[r][i]) if r < len(vs) else (None, None)
    for x, f in enumerate(s["f"]):
        far = any(q % w == w - 1 for q in f if q < w * len(vs))
        k = [uv(q, far) for q in f]
        mean = [sum(z[y] for z in k if z[0] is not None) / sum(z[0] is not None for z in k) for y in (0, 1)]
        s["uv"][x] = tuple(z if z[0] is not None else tuple(mean) for z in k)


def tail(g, P, ups, w, th, tag="tail"):
    """Rabo inteiro, com os fios subindo da ponta. P: da raiz a ponta."""
    rs = nb.lock([V(q) for q in P], [V(q) for q in ups], w, th)[::-1]
    g.rings(rs, "hair.fios", tag, tile=.90)
    s = g.solids[-1]
    s["uv"] = [tuple((u * .32, v) for u, v in f) for f in s["uv"]]


def tuft(g, pts, w, th=.45, tag="head"):
    """Mecha gorda por cima da capa. pts: (angulo, altura, distancia)."""
    P = [over(math.radians(a), z - EDGE, o, o)[0] for a, z, o in pts]
    ups = [V((p.x, p.y, max(0, p.z - 1.36) * 2.2)).normalized() for p in P]
    g.rings(nb.lock(P, ups, w, th), "hair.hair", tag)


def blade(g, pts, w, up=(0, -1, 0), th=.40, tag="head"):
    """Mecha solta em coordenadas da cabeca (fio em pe, rabo, costeleta)."""
    g.rings(nb.lock([V(q) for q in pts], [V(up)] * len(pts), w, th), "hair.hair", tag)


# Lados curtos: costeleta, arco por cima da orelha e nuca.
def sides(burn=1.205, back=1.150, o=.012, temple=1.290):
    return [(58, temple, .022), (65, burn, o), (76, burn - .006, o), (82, 1.262, .018), (98, 1.280, .022), (113, 1.258, .018), (119, back + .045, o + .004), (148, back + .004, o), (180, back, o)]


# ---------------------------------------------------------------- curtos
def short(g):   # repartido na frente, com a pontinha em pe na risca e a nuca em bico
    coat(g, hem([(-46, 1.292, .026), (-28, 1.326, .026), (-10, 1.352, .022), (0, 1.350, .022), (18, 1.338, .026), (40, 1.304, .028)],
                [(60, 1.248, .026), (70, 1.196, .020), (80, 1.236, .024), (95, 1.262, .030), (109, 1.240, .028), (120, 1.180, .022), (150, 1.135, .016), (180, 1.112, .014)]),
         vol=.044, top=.034, part=-10, hug=.8)
    blade(g, [(-.014, -.196, 1.362), (-.020, -.224, 1.415), (-.036, -.226, 1.470), (-.066, -.212, 1.528)], [.026, .036, .027, .003], th=.36)


def quiff(g):   # topete para o lado, com a quina virada para fora
    coat(g, hem([(-50, 1.330, .030), (-30, 1.338, .034), (0, 1.336, .034), (30, 1.330, .030), (48, 1.318, .024)], sides(1.195, 1.140)),
         vol=.032, top=.034, hug=.9, lift=(-22, 62, .030))
    blade(g, [(.030, -.176, 1.392), (-.070, -.204, 1.390), (-.148, -.190, 1.394), (-.220, -.148, 1.424)], [.030, .050, .046, .004], (-.3, -1, .1), .50)


def slick(g):   # penteado para tras, solto atras da orelha
    coat(g, hem([(-50, 1.342, .012), (-30, 1.366, .016), (0, 1.350, .018), (30, 1.366, .016), (50, 1.342, .012)],
                [(58, 1.292, .014), (66, 1.240, .014), (76, 1.246, .016), (86, 1.276, .024), (100, 1.284, .030), (112, 1.250, .034), (119, 1.130, .034), (135, 1.085, .032), (180, 1.070, .030)]),
         vol=.044, top=.038, hug=.55, lift=(0, 60, .018))
    blade(g, [(-.040, -.190, 1.372), (-.046, -.222, 1.425), (-.058, -.224, 1.482), (-.082, -.212, 1.542)], [.026, .036, .027, .003], th=.36)


def combed(g):   # curto simples, franja caindo de um lado so
    coat(g, hem([(-52, 1.270, .026), (-36, 1.292, .030), (-16, 1.324, .030), (6, 1.344, .026), (30, 1.350, .020), (46, 1.332, .018)], sides(1.200, 1.140)),
         vol=.036, top=.030, part=34, deep=.007, hug=.9)


def receding(g):   # rente, com entradas
    coat(g, hem([(-50, 1.352, .004), (-34, 1.398, .004), (-18, 1.376, .006), (0, 1.368, .008), (18, 1.376, .006), (34, 1.398, .004), (50, 1.352, .004)],
                [(60, 1.290, .006), (67, 1.206, .006), (76, 1.200, .006), (82, 1.262, .010), (98, 1.278, .012), (113, 1.258, .010), (119, 1.195, .008), (150, 1.160, .006), (180, 1.155, .006)]),
         vol=.015, top=.016, hug=.95, thick=.016, n=2.05)


def bowl(g):   # tigela repartida no meio, com a nuca aparada por baixo
    coat(g, hem([], sides(1.215, 1.150, .006, 1.300) + [(0, 1.390, .004), (40, 1.350, .004)]), vol=.010, top=.008, hug=.95, thick=.014)
    coat(g, hem([(-50, 1.268, .042), (-24, 1.284, .044), (-14, 1.300, .042), (-6, 1.352, .034), (0, 1.374, .030), (6, 1.352, .034), (14, 1.300, .042), (24, 1.284, .044), (50, 1.268, .042)],
                [(72, 1.262, .040), (98, 1.264, .042), (125, 1.250, .044), (150, 1.232, .042), (180, 1.226, .042)]), vol=.056, top=.038, part=0, deep=.018, body=.12)


# ---------------------------------------------------------------- medios
def ragged(g):   # repicado no queixo, repartido no meio
    ends = [(66, 1.110, .050), (74, 1.086, .064), (80, 1.104, .054), (90, 1.068, .070), (98, 1.092, .056), (110, 1.056, .072), (119, 1.082, .058),
            (131, 1.050, .072), (140, 1.078, .058), (152, 1.046, .070), (162, 1.074, .058), (180, 1.044, .070)]
    coat(g, hem([(-52, 1.292, .028), (-30, 1.334, .028), (-12, 1.366, .026), (0, 1.374, .024), (12, 1.366, .026), (30, 1.334, .028), (52, 1.292, .028)], [(61, 1.190, .038)] + ends),
         vol=.046, top=.032, part=0)


def swept_back(g):   # ate o pescoco, testa aberta, com o contorno em ondas
    coat(g, hem([(-50, 1.316, .026), (-34, 1.350, .026), (-14, 1.368, .024), (0, 1.356, .024), (14, 1.368, .024), (34, 1.350, .026), (50, 1.316, .026)],
                [(59, 1.230, .030), (64, 1.110, .034), (70, 1.050, .040), (90, 1.036, .040), (130, 1.018, .036), (180, 1.010, .036)]),
         vol=.050, top=.038, part=0, deep=.008, wave=.010)


def layered(g):   # medio em camadas, com uma mecha solta na testa e as pontas para fora
    coat(g, hem([(-52, 1.286, .034), (-30, 1.340, .034), (-10, 1.380, .028), (0, 1.392, .024), (12, 1.376, .028), (32, 1.334, .034), (52, 1.284, .034)],
                [(60, 1.200, .040), (66, 1.080, .054), (74, 1.026, .070), (90, 1.036, .060), (120, 1.010, .060), (150, .990, .056), (180, .984, .056)]),
         vol=.054, top=.040, part=0, wave=.014)
    tuft(g, [(-2, 1.440, .020), (-12, 1.400, .038), (-24, 1.340, .034), (-31, 1.268, .030)], [.022, .032, .026, .004], .45)
    for s in (1, -1): tuft(g, [(50 * s, 1.340, .030), (61 * s, 1.270, .056), (69 * s, 1.200, .070), (78 * s, 1.130, .092)], [.044, .060, .048, .005], .42)


def bob(g):   # chanel reto, risca de lado
    coat(g, hem([(-54, 1.280, .034), (-34, 1.300, .036), (-10, 1.330, .036), (10, 1.356, .032), (26, 1.374, .026), (42, 1.350, .028), (54, 1.300, .030)],
                [(61, 1.180, .034), (65, 1.044, .034), (90, 1.036, .034), (130, 1.030, .034), (180, 1.028, .034)]),
         vol=.048, top=.034, part=26)


def wavy_bob(g):   # chanel cheio, franja de lado e as pontas arredondadas para fora
    coat(g, hem([(-54, 1.262, .038), (-36, 1.282, .042), (-14, 1.316, .040), (8, 1.350, .034), (24, 1.368, .028), (42, 1.344, .030), (54, 1.296, .032)],
                [(61, 1.200, .034), (66, 1.098, .046), (74, 1.066, .052), (100, 1.054, .052), (140, 1.046, .050), (180, 1.044, .050)]),
         vol=.054, top=.036, part=24, wave=-.022, body=.05)


# ---------------------------------------------------------------- longos
def long_(g):   # liso e comprido, franja de lado, cai na frente dos ombros e termina em pontas largas
    coat(g, hem([(-54, 1.262, .036), (-36, 1.276, .040), (-16, 1.300, .040), (4, 1.336, .034), (20, 1.366, .026), (36, 1.346, .028), (54, 1.296, .030)],
                [(61, 1.190, .032), (65, 1.050, .034), (76, 1.022, .040), (96, 1.010, .044), (112, .960, .044), (124, .905, .040), (136, .925, .038), (150, .880, .038), (164, .902, .036), (180, .872, .036)]),
         vol=.044, top=.032, part=20)


def loose(g):   # comprido e cheio, com ondas largas
    coat(g, hem([(-52, 1.284, .032), (-34, 1.318, .036), (-14, 1.352, .036), (6, 1.378, .030), (18, 1.388, .024), (34, 1.352, .030), (52, 1.300, .030)],
                [(60, 1.190, .036), (65, 1.060, .044), (76, 1.034, .052), (100, 1.010, .056), (118, .950, .056), (145, .890, .050), (180, .870, .048)]),
         vol=.058, top=.042, part=18, wave=.009)


# ---------------------------------------------------------------- presos
FRINGE = [(-54, 1.268, .034), (-38, 1.280, .038), (-18, 1.306, .038), (4, 1.342, .034), (22, 1.368, .024), (36, 1.352, .026), (52, 1.310, .024)]   # caida para um lado


def low_tail(g):   # rabo baixo, franja em duas abas
    coat(g, hem([(-55, 1.246, .056), (-40, 1.286, .050), (-22, 1.322, .042), (-8, 1.386, .028), (0, 1.352, .034), (12, 1.282, .044), (24, 1.316, .044), (40, 1.290, .050), (55, 1.248, .056)],
                [(63, 1.262, .040), (75, 1.250, .024), (84, 1.266, .022), (98, 1.282, .024), (113, 1.258, .020), (119, 1.200, .014), (150, 1.160, .012), (180, 1.150, .012)]),
         vol=.044, top=.034, part=-8, deep=.014, hug=.8)
    for s in (1, -1): tuft(g, [(62 * s, 1.300, .008), (68 * s, 1.230, .018), (70 * s, 1.160, .018), (68 * s, 1.100, .012)], [.026, .030, .024, .005], .45)
    X = V((1, 0, 0))
    g.tube([(0, .150, 1.205), (0, .214, 1.186)], [.054, .036], "hair.hair", "tail", n=10, up=X)
    g.tube([(0, .206, 1.188), (0, .236, 1.178)], [.046, .046], "t0.plain", "tail", n=10, up=X)
    tail(g, [(0, .226, 1.182), (0, .286, 1.156), (0, .312, 1.080), (0, .296, 1.000), (0, .262, .940)], [(0, .6, 1), (0, 1, .5), (0, 1, 0), (0, 1, -.2), (0, 1, -.4)], [.034, .064, .072, .052, .008], .75)



def ponytail(g):   # rabo de cavalo alto com elastico
    coat(g, hem(FRINGE, sides(1.225, 1.170, .010, 1.284)), vol=.034, top=.028, part=22, deep=.008, hug=.9)
    g.tube([(0, .150, 1.420), (0, .190, 1.450), (0, .218, 1.466)], [.046, .040, .042], "hair.hair", "tail", n=10)
    g.tube([(0, .192, 1.450), (0, .222, 1.468)], [.052, .052], "t0.plain", "tail", n=10)
    tail(g, [(0, .210, 1.464), (0, .280, 1.486), (0, .338, 1.420), (0, .350, 1.300), (0, .326, 1.170), (0, .286, 1.040)],
         [(0, .4, 1), (0, .5, 1), (0, 1, .4), (0, 1, 0), (0, 1, -.2), (0, 1, -.3)], [.038, .074, .096, .096, .070, .010], .70)



def bun(g):   # coque atras, franja inteira e duas mechas soltas
    coat(g, hem([(-54, 1.276, .040), (-28, 1.288, .044), (0, 1.292, .044), (28, 1.288, .044), (54, 1.276, .040)],
                [(62, 1.268, .036), (74, 1.254, .022), (84, 1.266, .020), (98, 1.280, .022), (113, 1.256, .018), (119, 1.205, .014), (150, 1.172, .012), (180, 1.165, .012)]),
         vol=.042, top=.030, hug=.9)
    for s in (1, -1): tuft(g, [(60 * s, 1.310, .016), (66 * s, 1.230, .026), (67 * s, 1.140, .028), (63 * s, 1.080, .020), (66 * s, 1.030, .026)], [.028, .034, .028, .030, .005], .5)
    ax = V((0, .80, .60))
    c, X = V((0, .150, 1.392)) + ax * .060, V((1, 0, 0))
    g.tube([c - ax * .040, c - ax * .012], [.100, .100], "t0.plain", "head.coque", n=12, up=X)
    g.tube([c - ax * .010, c + ax * .012, c + ax * .050, c + ax * .078, c + ax * .088], [.078, .104, .104, .070, .030], "hair.hair", "head.coque", n=9, up=X)


def braid(g):   # franja para o lado e uma tranca grossa nas costas
    coat(g, hem(FRINGE, sides(1.225, 1.150, .012, 1.284)), vol=.036, top=.030, part=22, deep=.010, hug=.9)
    tuft(g, [(20, 1.440, .012), (8, 1.396, .036), (-4, 1.334, .038), (-14, 1.262, .034)], [.018, .026, .022, .004], .45)
    X = V((1, 0, 0))
    g.tube([(0, .140, 1.215), (0, .186, 1.186), (0, .208, 1.160)], [.060, .042, .028], "hair.hair", "hair", n=10, up=X)
    n = 9
    for i in range(n):   # gomos alternados, afinando para a ponta
        k, s, z = 1 - .042 * i, 1 if i % 2 else -1, 1.160 - .037 * i
        y = .212 - .0025 * i
        blade(g, [(s * .044 * k, y - .008, z + .040), (s * .042 * k, y + .010, z + .008), (s * .010 * k, y + .012, z - .030), (-s * .016 * k, y - .004, z - .056)], [.018 * k, .038 * k, .036 * k, .010], (0, 1, .1), .85, "hair")
    g.tube([(0, .188, .816), (0, .187, .792)], [.032, .032], "t0.plain", "hair", n=8, up=X)
    blade(g, [(0, .188, .800), (0, .191, .772), (0, .187, .732)], [.022, .032, .005], (0, 1, 0), .7, "hair")


def bald(g):   # calvo: faixa lisa que contorna a orelha
    marks = [(61, 1.262), (79, 1.212), (114, 1.212), (140, 1.170), (166, 1.156), (194, 1.156), (220, 1.170), (246, 1.212), (281, 1.212), (299, 1.262)]
    tips = [(1.190, 1.5, 0), (1.274, 2.6, 0), (1.168, 1.9, 0), (1.150, 1.9, 0), (1.146, 1.9, 0), (1.150, 1.9, 0), (1.168, 1.9, 0), (1.274, 2.6, 0), (1.190, 1.5, 0)]
    rs = []
    for i, ((a0, z0), (a1, z1), (tip, p, _)) in enumerate(zip(marks, marks[1:], tips)):
        for k in range(8 + (i == len(tips) - 1)):
            v = 2 * k / 8 - 1
            a, z = a0 + (a1 - a0) * (v + 1) / 2, tip + ((z0 if v < 0 else z1) - tip) * abs(v) ** p
            th, o = math.radians(a), .030
            o *= smooth(58, 74, min(a, 360 - a)) * .7 + .3
            top = 1.352 + .046 * smooth(84, 128, min(a, 360 - a)) - .040 * (1 - smooth(60, 76, min(a, 360 - a)))
            rs.append([head_pt(th, z + .01, -.012), head_pt(th, z, o * .5), head_pt(th, z + (top - z) * .22, o), head_pt(th, z + (top - z) * .60, o), head_pt(th, top - .010, o * .62), head_pt(th, top, -.006)])
    g.rings(rs, "hair.fios", "head")
    s = g.solids[-1]
    s["uv"] = [tuple(((math.degrees(math.atan2(s["v"][q].x, -s["v"][q].y)) % 360) / 360, (s["v"][q].z - 1.14) / .90) for q in f) for f in s["f"]]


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
