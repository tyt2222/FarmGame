"""Oficina de props: cada prop com as suas versoes, para ver todas na mesma folha antes de refazer a casa.
  python tools/dev.py prop            todas as versoes; prop jarro fogao: so esses
Cada versao e uma funcao (m, c, f): m as malhas da sala, c o ponto onde apoia, f para onde olha a frente.
Na casa: prop(m, "jarro", "A", c, f); trocar de versao e trocar a letra. Pedaco de build_houses.py."""


def frame_(c, f):
    """Lugar no prop: a para a direita de quem olha de frente, b para a frente, z para cima."""
    side = Z.cross(f)
    return lambda a, b, z: c + side * a + f * b + Z * z


def fita(row, wide=.4):
    """Uma fileira inteira de uma folha de oito faixas em volta da peca."""
    return lambda a, b: (a * wide, tv(row, 1 - b))


def torno(g, c, prof, uv, n=14, inside=False, f=None, lip=0):
    """Peca torneada lisa: aneis (raio, altura) de baixo para cima. lip: o bico puxado para f na borda de cima."""
    old = set(g.bm.verts)
    lathe(g, c, prof, uv, n, inside, n)
    new = [v for v in g.bm.verts if v not in old]
    if lip:
        top = prof[-1][1]
        for v in new:
            d = v.co - c
            k = max(0, 1 - (top - d.z) / .07)
            v.co += f * lip * k * max(0, P(d.x, d.y, 0).normalized().dot(f)) ** 5 + Z * lip * .35 * k * max(0, P(d.x, d.y, 0).normalized().dot(f)) ** 5
    bmesh.ops.remove_doubles(g.bm, verts=new, dist=1e-4)


def orb(g, c, r, row, squash=1.0, n=12):
    torno(g, c, [(r * math.sin(t), -r * squash * math.cos(t)) for t in (math.pi * k / 7 for k in range(1, 7))], fita(row, .3), n)
    for s in (-1, 1): faces(g, [c + P(r * .434 * math.cos(2 * math.pi * (i + .5) / n), r * .434 * math.sin(2 * math.pi * (i + .5) / n), s * r * squash * .901) for i in range(n)], [tuple(range(n))], [[(.1, tv(row, .5))] * n], c)


def skein(m, c, r, row, a=0.0):
    """Novelo: bola com voltas de fio grosso por cima."""
    g = m["pano"]
    orb(g, c, r, row)
    for k, (tilt, turn) in enumerate(((.5, 0), (.75, 1.0), (1.2, 2.2), (1.0, 4.1), (.3, 5.2))):
        g.hoop(c, P(math.sin(tilt) * math.cos(turn + a), math.sin(tilt) * math.sin(turn + a), math.cos(tilt)), r * .985, r * (.10 + .012 * k), row, m=18, sides=5)


def bent(g, path, radii, row, ref, n=10):
    """Tubo curvo num plano so (ref: a normal dele), sem torcer nas curvas."""
    rings = []
    for i, p in enumerate(path):
        d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        v = d.cross(ref).normalized()
        rings.append([p + (ref * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)) * radii[i] for k in range(n)])
    g.loft(rings, row, round_=True)


def bloco(g, q, a0, a1, b0, b1, z0, z1, row, up=Z):
    """Caixa em medidas do prop."""
    g.beam([q(a0, (b0 + b1) / 2, (z0 + z1) / 2), q(a1, (b0 + b1) / 2, (z0 + z1) / 2)], (b1 - b0, z1 - z0), row, up=up)


# ------------------------------------------------------------------ panos e linhas (armarinho.png)
ENDS = {0: 4, 1: 5, 2: 6, 3: 7, 8: 10, 9: 11}            # pano -> ponta do rolo


def roll(m, a, b, r, k, t0=0.0, core=False, n=14):
    """Pano k enrolado de a ate b: a ultima volta sobra num degrau ao longo do rolo, em t0. A frente e b."""
    g, d = tex(m, "armarinho"), (b - a).normalized()
    u = d.cross(Z if abs(d.z) < .8 else X).normalized()
    v = d.cross(u)
    old, long = set(g.bm.verts), (b - a).length
    rad = lambda i: r * (.93 + .12 * i / n)
    at = lambda i, p, s=1.0: p + (u * math.cos(t0 + 2 * math.pi * i / n) + v * math.sin(t0 + 2 * math.pi * i / n)) * rad(i) * s
    rings = [(a, .90), (a + d * .010, 1), (b - d * .010, 1), (b, .90)]
    reps = max(1, round(long / .28))
    if reps > 1: rings[2:2] = [(a + (b - a) * j / reps, 1) for j in range(1, reps)]
    for j, ((p, s), (p1, s1)) in enumerate(zip(rings, rings[1:])):
        x0, x1 = (p - a).length / long * reps, (p1 - a).length / long * reps
        base = min(int(x0 + 1e-4), reps - 1)
        for i in range(n):
            w = lambda e, x: spot(k, min(1, max(0, x - base)), (i % (n // 2) + e) / (n // 2))
            faces(g, [at(i, p, s), at(i + 1, p, s), at(i + 1, p1, s1), at(i, p1, s1)], [(0, 1, 2, 3)], [[w(0, x0), w(1, x0), w(1, x1), w(0, x1)]], (p + p1) / 2)
    for p, s in ((a, -1), (b, 1)):                       # pontas com as voltas do pano e o degrau da beirada
        ring = [at(i, p, .90) for i in range(n + 1)]
        faces(g, ring, [tuple(range(n + 1))], [[spot(ENDS[k], .5 + .47 * math.cos(2 * math.pi * i / n), .5 + .47 * math.sin(2 * math.pi * i / n)) for i in range(n + 1)]], p - d * s)
    for (p, s), (p1, s1) in zip(rings, rings[1:]):
        q = [at(0, p, s), at(n, p, s), at(n, p1, s1), at(0, p1, s1)]
        faces(g, q, [(0, 1, 2, 3)], [[spot(ENDS[k], .02, .5)] * 4], sum(q, V()) / 4 + (at(1, p) - at(0, p)))
    if core: m["moveis"].tube([b - d * .02, b + d * .012], r * .20, 3, n=8)
    bmesh.ops.remove_doubles(g.bm, verts=[w for w in g.bm.verts if w not in old], dist=1e-5)


def folded(g, q, a0, a1, b0, b1, z, h, k):
    """Tecido dobrado: a dobra redonda para a frente e as camadas atras."""
    r = h / 2 - .001
    prof = [(b0, z + 2 * r), (b1 - r, z + 2 * r), (b1 - r * .3, z + r * 1.7), (b1, z + r), (b1 - r * .3, z + r * .3), (b1 - r, z), (b0, z)]
    old, t = set(g.bm.verts), [0]
    for p, p1 in zip(prof, prof[1:]): t.append(t[-1] + math.dist(p, p1))
    mid = q((a0 + a1) / 2, (b0 + b1) / 2, z + r)
    for i, (p, p1) in enumerate(zip(prof, prof[1:])):
        v0, v1 = t[i] / t[-1], t[i + 1] / t[-1]
        faces(g, [q(a0, *p), q(a1, *p), q(a1, *p1), q(a0, *p1)], [(0, 1, 2, 3)], [[spot(k, v0, 0), spot(k, v0, 1), spot(k, v1, 1), spot(k, v1, 0)]], mid)
    for a in (a0, a1): faces(g, [q(a, *p) for p in prof], [tuple(range(7))], [[spot(k, .3 + .3 * (p[0] - b0) / (b1 - b0), .5 + .1 * (p[1] - z) / h) for p in prof]], mid)
    faces(g, [q(a0, *prof[0]), q(a1, *prof[0]), q(a1, *prof[-1]), q(a0, *prof[-1])], [(0, 1, 2, 3)], [[spot(k, .5, 0), spot(k, .5, 1), spot(k, .6, 1), spot(k, .6, 0)]], mid)
    bmesh.ops.remove_doubles(g.bm, verts=[w for w in g.bm.verts if w not in old], dist=1e-5)


def spool(g, c, j, r=.050, h=.115):
    """Carretel de madeira com a linha pintada volta por volta. j: a cor (vermelho, ocre, verde, azul)."""
    wood = lambda a, b: spot(15, .30 + .1 * a, .30 + .1 * b)
    torno(g, c, [(r, 0), (r, .014), (r * .74, .024)], wood, 12)
    line = lambda a, b: spot(12, (j % 2 + .03 + .94 * ((a * 2) % 1.0001)) / 2, (j // 2 + .97 - .94 * b) / 2)
    lathe(g, c, [(r * .74, .022), (r * .86, h * .5), (r * .74, h - .022)], line, 12, per=12)
    torno(g, c, [(r * .74, h - .024), (r, h - .014), (r, h)], wood, 12)
    disc(g, c, [(r, h), (r * .4, h + .0005)], 15, 12)


# ------------------------------------------------------------------ jarro do louceiro
def jug_cream(m, c, f):
    """Jarra bojuda de barro com esmalte creme na parte de cima."""
    g = tex(m, "pintadas")
    torno(g, c, [(.078, 0), (.112, .035), (.124, .085)], fita(6), f=f)
    torno(g, c, [(.127, .083), (.120, .135), (.088, .190), (.074, .225), (.090, .275)], fita(1), f=f, lip=.045)
    torno(g, c, [(.060, .2), (.078, .275)], fita(1), inside=True, f=f, lip=.045)
    torno(g, c, [(.090, .275), (.078, .2751)], fita(0), f=f, lip=.045)
    top_(g, c + Z * .215, .068, fita(7), 14)
    q = frame_(c, f)
    rod(g, [q(0, -a, z) for a, z in ((.074, .250), (.135, .262), (.172, .215), (.165, .150), (.108, .105))], [.018, .019, .020, .019, .016], fita(1), 7)


def jug_green(m, c, f):
    """Moringa verde, alta, com tampa de rolha."""
    g = tex(m, "pintadas")
    torno(g, c, [(.075, 0), (.118, .06), (.122, .12), (.085, .18), (.040, .218), (.036, .254), (.050, .267)], fita(4))
    torno(g, c, [(.038, .262), (.042, .300), (.030, .307), (.002, .308)], fita(5), 10)
    q = frame_(c, f)
    for s in (-1, 1): bent(g, [q(s * a, 0, z) for a, z in ((.030, .236), (.062, .248), (.092, .242), (.112, .220), (.114, .192), (.100, .168), (.080, .150))], [.015] * 7, 4, f, 7)


def crock(m, c, f):
    """Pote de barro com as colheres de pau."""
    g, fu = tex(m, "pintadas"), m["moveis"]
    torno(g, c, [(.088, 0), (.108, .03), (.112, .13), (.098, .165), (.112, .185)], fita(5))
    torno(g, c, [(.090, .12), (.100, .185)], fita(7), inside=True)
    torno(g, c, [(.112, .185), (.100, .1851)], fita(5))
    top_(g, c + Z * .150, .094, fita(7), 14)
    q = frame_(c, f)
    for a, b, h, w, row in ((-.045, .01, .37, .044, 1), (.012, -.035, .42, .038, 4), (.052, .015, .35, .046, 0)):
        lean = a * .9
        fu.tube([q(a * .6, b, .12), q(a + lean * .8, b, h - .05)], .011, row, n=6)
        fu.beam([q(a + lean * .72, b, h - .075), q(a + lean * .86, b, h - .03), q(a + lean, b, h + .015), q(a + lean * 1.1, b, h + .045)], [(w * .5, .018), (w * 1.35, .022), (w * 1.35, .022), (w * .6, .018)], row, up=f)


# ------------------------------------------------------------------ o que fica ao lado dele
def fruit_bowl(m, c, f):
    g, o = tex(m, "pintadas"), m["pano"]
    torno(g, c, [(.080, 0), (.092, .018), (.160, .060), (.185, .110)], fita(6, .8), 16)
    torno(g, c, [(.140, .06), (.168, .110)], fita(7), 16, True)
    torno(g, c, [(.185, .110), (.168, .1101)], fita(6, .8), 16)
    top_(g, c + Z * .078, .152, fita(7), 16)
    q = frame_(c, f)
    for a, b, z, r, row, sq in ((-.085, .035, .125, .064, 3, 1.0), (.030, .085, .122, .060, 4, .95), (.0, -.080, .128, .064, 4, .95), (.100, -.015, .128, .062, 3, 1.0), (.005, .010, .195, .058, 6, 1.0)):
        orb(o, q(a, b, z), r, row, sq)
        o.tube([q(a, b, z + r * sq * .86), q(a + .006, b, z + r * sq * 1.22)], .007, 2, n=5)


def towels(m, c, f):
    """Tres toalhas enroladas, com o barrado nas pontas."""
    q = frame_(c, f)
    for a, z, k, t in ((-.071, .069, 0, 2.3), (.071, .069, 1, .9), (0, .191, 2, 1.7)): roll(m, q(a, -.135, z), q(a, .135, z), .066, k, t)


def bread_box(m, c, f):
    """Caixa de pao com a tampa curva."""
    fu, q = m["moveis"], frame_(c, f)
    bloco(fu, q, -.20, .20, -.12, .12, 0, .035, 3)
    arc = [(-.105, .20), (.02, .20), (.07, .185), (.105, .14), (.112, .035)]
    for i, (a, b) in enumerate(zip(arc, arc[1:])):
        n = (f * (a[1] - b[1]) + Z * (b[0] - a[0])).normalized()
        k = .003 * (i % 2)
        fu.beam([q(-.17, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2), q(.17, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2)], (math.dist(a, b) + .012, .02 + k), (1, 4, 1, 5)[i], up=n)
    for s in (-1, 1):
        side = [(-.115, .03)] + [(a * 1.12, z + .012) for a, z in arc[:-1]] + [(.128, .03)]
        for e in (.166, .19): fu.solid([q(s * e, b, z) for b, z in side], [tuple(range(len(side)))], [[(b, tv(3, z * 4)) for b, z in side]])
        for (b0, z0), (b1, z1) in zip(side, side[1:]): fu.solid([q(s * .166, b0, z0), q(s * .19, b0, z0), q(s * .19, b1, z1), q(s * .166, b1, z1)], [(0, 1, 2, 3)], [[(0, tv(3, .2)), (.02, tv(3, .2)), (.02, tv(3, .8)), (0, tv(3, .8))]])
    orb(tex(m, "metais"), q(0, .128, .10), .020, 1)


# ------------------------------------------------------------------ fogao
def range_(m, c, f, mouth, side=-1):
    """Fogareiro de caixa oca, com lenha e fogo dentro ou a porta fechada."""
    mt, st, fu, q = tex(m, "metais"), m.setdefault("pedra", S.Mesh()), m["moveis"], frame_(c, f)
    st.beam([q(-.42, .04, .02), q(.42, .04, .02)], (.74, .04), 2, up=Z)
    for a in (-1, 1):
        for b in (-1, 1): mt.tube([q(a * .23, b * .18, .035), q(a * .23, b * .18, .17)], [.026, .04], 0, n=6)
    bloco(mt, q, -.335, .335, -.28, .28, .620, .670, 6)
    bloco(mt, q, -.250, .250, -.200, .220, .156, .195, 0)
    for s in (-1, 1): mt.beam([q(s * .265, 0, .152), q(s * .265, 0, .612)], (.465, .045), 0, up=X if abs(f.y) > .5 else Y)
    mt.beam([q(0, -.215, .154), q(0, -.215, .622)], (.50, .04), 0, up=f)
    w, z0, z1 = .185, .245, .535                         # o vao da boca
    bloco(mt, q, -.29, .29, .215, .252, .150, z0, 0)
    bloco(mt, q, -.29, .29, .215, .252, z1, .624, 0)
    for s in (-1, 1): mt.beam([q(s * (w + .29) / 2, .2335, z0 - .004), q(s * (w + .29) / 2, .2335, z1 + .004)], (.29 - w, .034), 0, up=f)
    for a, b, z, r in ((-.02, .02, .235, .042), (.03, .10, .232, .038)): fu.tube([q(a - .15, b - .05, z), q(a + .15, b + .03, z + .012)], r, 3, n=7)
    if mouth == "porta":
        door_plate(m, q, w, z0, z1)
    else:
        for a, h in ((-.085, .15), (0, .21), (.085, .16)): flame(m, q(a, .07, .262), h)
    if mouth == "arco": arch_mouth(m, q, w, z0, z1)
    if mouth == "aberta": open_door(m, q, w, z0, z1)
    p = q(side * .1, -.1, 0)
    mt.tube([p + Z * .66, p + Z * (RH + .2)], .07, 0, n=10)
    for z in (1.15, 1.85): mt.tube([p + Z * z, p + Z * (z + .04)], .084, 6, n=10)


def arch_mouth(m, q, w, z0, z1):
    """Boca em arco com moldura de latao e um para-lenha baixo."""
    mt = tex(m, "metais")
    spring = z1 - w + .015
    turn = [(math.cos(math.pi * k / 10) * w, spring + math.sin(math.pi * k / 10) * (z1 - spring)) for k in range(11)]
    for (a0, h0), (a1, h1) in zip(turn, turn[1:]):       # cantos de cima, por dentro da moldura
        mt.solid([q(a, b, h) for b in (.222, .246) for a, h in ((a0, h0), (a0, z1 + .01), (a1, z1 + .01), (a1, h1))],
                 [(0, 1, 2, 3), (4, 5, 6, 7), (0, 3, 7, 4)], [[(a * .6, tv(0, .5 + (z1 - h))) for a, h in ((a0, h0), (a0, z1), (a1, z1), (a1, h1))]] * 3)
    path = [q(w, .256, z0)] + [q(a, .256, h) for a, h in turn] + [q(-w, .256, z0)]
    mt.tube(path, .019, 1, n=7)
    bloco(mt, q, -.225, .225, .240, .300, z0 - .032, z0 - .002, 1)
    mt.tube([q(-w, .262, z0 + .055), q(w, .262, z0 + .055)], .014, 1, n=6)
    for a in (-.09, 0, .09): mt.tube([q(a, .262, z0 - .005), q(a, .262, z0 + .055)], .011, 1, n=6)


def door_plate(m, q, w, z0, z1):
    """Porta fechada: uma chapa so, com moldura, fendas acesas, dobradicas e macaneta pintadas (armarinho.png)."""
    g, up = tex(m, "armarinho"), Z
    plain = lambda a, b: spot(14, .10, .5)
    box(g, q(0, .268, z0 - .03), q(-w - .035, 0, 0) - q(0, 0, 0), q(0, .018, 0) - q(0, 0, 0), up * (z1 - z0 + .06), lambda a, b: spot(14, a, 1 - b), plain, plain)


def open_door(m, q, w, z0, z1):
    """Boca quadrada com a portinha aberta para o lado."""
    mt = tex(m, "metais")
    for s in (-1, 1): mt.beam([q(s * (w + .012), .256, z0 - .03), q(s * (w + .012), .256, z1 + .03)], (.03, .024), 1, up=q(0, 1, 0) - q(0, 0, 0))
    for z in (z0 - .012, z1 + .012): bloco(mt, q, -w - .002, w + .002, .244, .272, z - .015, z + .015, 1)
    u = (q(-.45, .9, 0) - q(0, 0, 0)).normalized()
    h = q(-w - .03, .276, 0)
    n = u.cross(Z)
    mt.beam([h + u * .17 + Z * z0, h + u * .17 + Z * z1], (.33, .026), 6, up=n)
    for z in (z0 + .05, z1 - .05): mt.tube([h + Z * (z - .03), h + Z * (z + .03)], .017, 1, n=7)
    orb(mt, h + u * .29 - n * .03 + Z * .39, .024, 1)


# ------------------------------------------------------------------ cesto de la
def yarn_basket(m, c, f):
    """Cesto baixo e bojudo, com borda grossa, alcas e tres novelos grandes."""
    g, o, q = tex(m, "palhinha"), m["pano"], frame_(c, f)
    weave = lambda a, b: (a * 1.5, b * .28)
    torno(g, c, [(.165, 0), (.220, .05), (.240, .12), (.225, .20)], weave, 16)
    torno(g, c, [(.195, .10), (.205, .20)], weave, 16, True)
    top_(o, c + Z * .135, .212, fita(2), 16)
    o.hoop(c + Z * .205, Z, .222, .021, 7, m=20, sides=7)
    for s in (-1, 1): o.tube([q(s * a, b, z) for a, b, z in ((.232, -.07, .20), (.262, -.055, .255), (.272, 0, .278), (.262, .055, .255), (.232, .07, .20))], .015, 7, n=6)
    skein(m, q(-.088, .045, .225), .100, 4, .4)
    skein(m, q(.095, .035, .222), .098, 3, 2.0)
    skein(m, q(.0, -.095, .230), .100, 5, 3.3)
    fu = m["moveis"]
    for a, b, d in ((-.115, .03, -.10), (-.06, .06, .10)):
        fu.tube([q(a, b, .25), q(a + d, b - .06, .47)], .0105, 1, n=6)
        orb(o, q(a + d, b - .06, .475), .019, 4, n=8)


def yarn_crate(m, c, f):
    """Caixote de ripas com novelos."""
    fu, q = m["moveis"], frame_(c, f)
    for k in range(2):
        for s in (-1, 1):
            z = .065 + .125 * k
            e = .003 * k
            bloco(fu, q, -.24, .24, s * (.172 + e) - .011, s * (.172 + e) + .011, z - .055, z + .055, (1, 4)[k], up=Z)
            fu.beam([q(s * (.222 - e), -.158, z), q(s * (.222 - e), .158, z)], (.106, .022), (4, 1)[k], up=q(1, 0, 0) - q(0, 0, 0))
    bloco(fu, q, -.21, .21, -.158, .158, .02, .045, 3)
    for a, b, z, r, row in ((-.115, .055, .165, .092, 4), (.095, .06, .165, .092, 3), (.105, -.075, .17, .085, 6), (-.09, -.08, .17, .085, 5), (.0, .0, .275, .09, 0)): skein(m, q(a, b, z), r, row, a * 20)


def cloth_basket(m, c, f):
    """Cesto alto com rolos de tecido em pe."""
    g, o, q = tex(m, "palhinha"), m["pano"], frame_(c, f)
    weave = lambda a, b: (a * 1.2, b * .32)
    torno(g, c, [(.165, 0), (.185, .10), (.205, .30)], weave, 16)
    torno(g, c, [(.175, .18), (.187, .30)], weave, 16, True)
    top_(o, c + Z * .20, .182, fita(2), 16)
    o.hoop(c + Z * .30, Z, .200, .019, 7, m=20, sides=7)
    for a, b, h, r, k, d in ((-.085, .045, .56, .068, 0, -.05), (.080, .060, .50, .066, 2, .05), (.0, -.080, .66, .068, 3, .0)): roll(m, q(a, b, .10), q(a + d, b, h), r, k, a * 9)


# ------------------------------------------------------------------ em cima da mesa de costura
def machine(m, c, f, body, row, gold, grow, cloth=True):
    """Maquina de manivela: base de madeira, braco curvo, cabeca com a agulha, roda grande e carretel."""
    fu, o, q = m["moveis"], m["pano"], frame_(c, f)
    bloco(fu, q, -.25, .25, -.11, .11, 0, .05, 3)
    bloco(body, q, -.225, .225, -.085, .085, .050, .068, row)
    bent(body, [q(a, 0, z) for a, z in ((.13, .06), (.13, .10), (.128, .18), (.116, .225), (.085, .258), (.04, .272), (-.03, .276), (-.09, .272), (-.130, .252), (-.150, .215), (-.155, .150))],
         [.066, .052, .046, .046, .045, .042, .039, .042, .046, .046, .038], row, f)
    gold.tube([q(-.158, 0, .16), q(-.158, 0, .125)], .014, grow, n=6)
    gold.tube([q(-.158, 0, .13), q(-.158, 0, .072)], .006, grow, n=5)
    gold.tube([q(.095, 0, .19), q(.21, 0, .19)], .016, grow, n=6)     # eixo e roda
    r_ = (q(1, 0, 0) - q(0, 0, 0))
    gold.hoop(q(.202, 0, .19), r_, .078, .014, grow, m=18, sides=6)
    for k in range(2):
        e = f * math.cos(.6 + k * 1.57) + Z * math.sin(.6 + k * 1.57)
        gold.tube([q(.202 + .002 * k, 0, .19) - e * .074, q(.202 + .002 * k, 0, .19) + e * .074], .008, grow, n=5)
    o.tube([q(.03, 0, .31), q(.03, 0, .318), q(.03, 0, .362), q(.03, 0, .370)], [.030, .023, .023, .030], 4, n=10)
    if cloth:
        cl, prof = tex(m, "tecidos"), [(-.17, .008), (-.125, .012), (-.113, .066), (-.08, .077), (.08, .077), (.113, .066), (.127, .010), (.24, .008)]
        cl.beam([q(-.155 + .004 * i, b, z) for i, (b, z) in enumerate(prof)], (.15, .008), 0, up=Z)


def sewing_black(m, c, f): machine(m, c, f, tex(m, "metais"), 0, tex(m, "metais"), 1)
def sewing_green(m, c, f): machine(m, c, f, tex(m, "pintadas"), 4, tex(m, "metais"), 1)


def sewing_kit(m, c, f):
    """Sem maquina: tecidos dobrados, carreteis grandes de linha e a almofada de alfinetes."""
    g, o, q = tex(m, "armarinho"), m["pano"], frame_(c, f)
    for i, k in enumerate((2, 0, 9)): folded(g, q, -.255 + .007 * i, -.005 - .007 * i, -.12, .125 - .006 * i, .047 * i, .046, k)
    for a, b, j in ((.085, -.065, 0), (.200, -.045, 1), (.140, .055, 3)): spool(g, q(a, b, 0), j)
    pc = q(-.13, .005, .139)
    disc(g, pc, [(.052, 0), (.074, .020), (.072, .042), (.050, .062), (.020, .068)], 13, 12, ref=pc + Z * .02)
    for a, b, row in ((-.036, .018, 0), (.030, .034, 3), (.034, -.022, 5)):              # so a cabeca e um palmo do alfinete de fora
        low, tip = pc + (q(a, b, .055) - c), pc + (q(a * 1.25, b * 1.25, .088) - c)
        o.tube([low, tip], .0035, 1, n=5)
        orb(o, tip + Z * .006, .0115, row, n=8)


# ------------------------------------------------------------------ no lugar do manequim
def oval_(q, z, w, d, n=14, b=0): return [q(w * math.cos(2 * math.pi * i / n), b + d * math.sin(2 * math.pi * i / n), z) for i in range(n)]


def dress_stand(m, c, f):
    """O vestido que a Clara esta fazendo, vestido num suporte de madeira de tres pes."""
    fu, o, t, q = m["moveis"], m["pano"], tex(m, "tecidos"), frame_(c, f)
    for k in range(3):
        a = math.pi / 2 + k * 2 * math.pi / 3
        fu.tube([q(0, 0, .24), q(.11 * math.cos(a), .11 * math.sin(a), .16), q(.24 * math.cos(a), .24 * math.sin(a), .022)], [.026, .024, .022], 3, n=6)
    fu.tube([q(0, 0, .17), q(0, 0, .8)], .024, 3, n=7)
    t.loft([oval_(q, *r) for r in ((.42, .275, .215), (.50, .255, .200), (.70, .195, .155), (.88, .130, .105))], 0, round_=True)                 # saia
    for i in range(14):                                 # barra clara
        a0, a1 = 2 * math.pi * i / 14, 2 * math.pi * (i + 1) / 14
        o.beam([q(.283 * math.cos(a0), .222 * math.sin(a0), .435), q(.283 * math.cos(a1), .222 * math.sin(a1), .435)], (.018, .055), 0, up=Z)
    o.loft([oval_(q, *r) for r in ((.875, .138, .113), (.930, .138, .113))], 0, round_=True)                                                         # faixa da cintura
    t.loft([oval_(q, *r) for r in ((.925, .130, .105), (1.03, .158, .122), (1.14, .172, .118), (1.20, .150, .100), (1.235, .080, .070))], 0, round_=True)  # corpete
    for s in (-1, 1): t.loft([[q(s * (a + .012 * 0), b, z) for a, b, z in ((x + r * math.sin(h) * .55, r * math.cos(h), y + r * math.sin(h) * .85) for h in (2 * math.pi * i / 10 for i in range(10)))]
                              for x, y, r in ((.120, 1.165, .055), (.175, 1.150, .078), (.215, 1.105, .074), (.225, 1.075, .050))], 0, round_=True)              # mangas fofas
    fu.tube([q(0, 0, 1.225), q(0, 0, 1.27), q(0, 0, 1.285)], [.050, .046, .030], 1, n=10)
    fu.tube([q(0, 0, 1.28), q(0, 0, 1.31), q(0, 0, 1.34)], [.016, .030, .010], 1, n=8)


def garment(g, q, a, z, w, h, row, flare=1.5, sleeve=.13):
    """Roupa pendurada de frente: a, z o cabide; w meia largura do ombro."""
    b = .055
    g.loft([oval_(lambda x, y, s: q(a + x, y, s), z - d, r, k, 12, b) for d, r, k in ((h, w * flare, .048), (h * .62, w * 1.0, .042), (h * .45, w * .80, .038), (h * .16, w * .98, .040), (.03, w * .92, .034), (0, w * .40, .026))], row, round_=True)
    for s in (-1, 1): g.beam([q(a + s * w * .70, b, z - .045), q(a + s * (w + sleeve * .5), b, z - .045 - sleeve * .7), q(a + s * (w + sleeve * .75), b, z - .045 - sleeve * 1.25)], [(.085, .055), (.095, .06), (.105, .062)], row, up=q(0, 1, 0) - q(0, 0, 0))


def wall_rack(m, c, f):
    """Cabideiro de parede com as roupas prontas. c no chao, encostado na parede."""
    fu, t, q = m["moveis"], tex(m, "tecidos"), frame_(c, f)
    bloco(fu, q, -.52, .52, 0, .035, 1.50, 1.62, 1)
    bloco(fu, q, -.55, .55, 0, .13, 1.62, 1.655, 3)
    for a in (-.34, .04, .37): fu.tube([q(a, .03, 1.55), q(a, .10, 1.565)], [.014, .020], 3, n=7)
    garment(t, q, -.34, 1.52, .115, .80, 0, 1.75, .10)
    garment(t, q, .04, 1.52, .125, .48, 1, 1.0, .20)
    garment(t, q, .37, 1.52, .085, .50, 4, 1.8, .07)


def fabric_rolls(m, c, f):
    """Estante baixa com rolos de tecido deitados."""
    fu, q = m["moveis"], frame_(c, f)
    for s in (-1, 1): fu.beam([q(s * .40, 0, 0), q(s * .40, 0, .98)], (.34, .04), 3, up=q(1, 0, 0) - q(0, 0, 0))
    for z in (.08, .50, .92): bloco(fu, q, -.385, .385, -.165, .165, z - .018, z + .018, 1)
    bloco(fu, q, -.392, .392, -.172, -.150, .09, .93, 4)
    for z, kinds in ((.102, (0, 9, 3)), (.522, (2, 1, 8))):
        for i, k in enumerate(kinds): roll(m, q(-.25 + .25 * i, -.13, z + .108), q(-.25 + .25 * i, .160, z + .108), .102, k, 1.1 + 2.2 * i, core=True)


# ------------------------------------------------------------------ ursinho de pelucia (pelucia.png)
def stuffed(g, rings, uv, ends=(None, None)):
    """Peca costurada: aneis de pontos com o mesmo tanto de pontos; uv(ponto, normal). ends: a pintura das tampas."""
    old = set(g.bm.verts)
    n = len(rings[0])
    mids = [sum(r, V()) / n for r in rings]
    for r0, r1, m0, m1 in zip(rings, rings[1:], mids, mids[1:]):
        for i in range(n):
            q = [r0[i], r0[(i + 1) % n], r1[(i + 1) % n], r1[i]]
            out = sum(q, V()) / 4 - (m0 + m1) / 2
            faces(g, q, [(0, 1, 2, 3)], [[uv(p, out) for p in q]], (m0 + m1) / 2)
    for r, m_, o, cap in ((rings[0], mids[0], mids[1], ends[0]), (rings[-1], mids[-1], mids[-2], ends[1])):
        faces(g, r, [tuple(range(n))], [[(cap or uv)(p, m_ - o) for p in r]], o)
    bmesh.ops.remove_doubles(g.bm, verts=[v for v in g.bm.verts if v not in old], dist=1e-5)


def oval(c, u, v, a, b, n=12, square=2.0):
    """Anel oval; square maior que 2 deixa os lados retos."""
    k = 2 / square
    lift = lambda x: math.copysign(abs(x) ** k, x)
    return [c + u * a * lift(math.cos(2 * math.pi * (i + .5) / n)) + v * b * lift(math.sin(2 * math.pi * (i + .5) / n)) for i in range(n)]


def teddy(m, c, f, k=0, s=1.0):
    """Ursinho de pelucia sentado, 28 cm: cabeca larga encostada no corpo em pera, bracos grossos caidos, pernas abertas de sola
    chata. k: a fileira da pintura (0 rosado, 1 marrom, 2 creme)."""
    g, q0, y = tex(m, "pelucia"), frame_(c, f), 32 * k
    q = lambda a, b, z: q0(a * s, b * s, (z + .022 * min(1, max(0, (z - .05) / .08))) * s)      # tronco mais comprido
    side = q0(1, 0, 0) - c
    body, fur, snout, soft = px(0, y, 32, 32), px(32, y, 32, 32), px(64, y, 32, 32), px(96, y, 16, 16)
    eye, nose = px(96, y + 16, 16, 16), px(112, y + 16, 16, 16)
    lim = lambda x: min(1, max(0, x))
    def local(p):
        z = (p - c).z / s
        return (p - c).dot(side) / s, (p - c).dot(f) / s, z if z < .05 else .05 + (z - .05) * .08 / .102 if z < .152 else z - .022

    def seen(front, a, z0, z1):
        """Pintura vista de frente; dos lados e atras, so o pelo."""
        def at(p, out):
            x, b, z = local(p)
            ahead = out.dot(f) > .35 * out.length
            return (front if ahead else fur)(lim(.5 + (x if ahead or abs(out.dot(side)) < abs(out.dot(f)) else b) / (2 * a)), lim((z - z0) / (z1 - z0)))
        return at
    level = lambda z, a, b, b0=0: oval(q(0, b0, z), side, f, a * s, b * s, 14, 2.6)
    stuffed(g, [level(.002, .044, .040), level(.012, .064, .055), level(.040, .072, .062), level(.080, .067, .056), level(.120, .055, .047), level(.156, .045, .040)], seen(body, .072, .002, .150))
    stuffed(g, [level(.146, .050, .044, .003), level(.163, .069, .058, .003), level(.190, .070, .060, .003), level(.220, .066, .057, .002), level(.243, .054, .048), level(.256, .034, .031), level(.260, .014, .013)], seen(fur, .072, .146, .262))
    ahead = lambda b, a, h, z: oval(q(0, b, z), side, Z, a * s, h * s, 12, 2.4)
    stuffed(g, [ahead(.045, .040, .029, .181), ahead(.066, .035, .025, .180), ahead(.076, .025, .018, .180), ahead(.080, .012, .009, .181)], seen(snout, .040, .152, .210))
    dark = lambda p, out: nose(lim(.5 + local(p)[0] / .032), lim((local(p)[2] - .186) / .018))
    flat3 = lambda b, w0, w1, z0, z1: [q(-w1, b, z1), q(w1, b, z1), q(w0, b, z0), q(-w0, b, z0)]
    stuffed(g, [flat3(.066, .008, .015, .186, .202), flat3(.081, .007, .014, .187, .202), flat3(.085, .005, .010, .190, .199)], dark)
    for t in (-1, 1):
        if t:                                                                    # olhos: contas pretas
            o = q(t * .0225, .0605, .213)
            stuffed(g, [oval(o + f * b * s, side, Z, a * s, a * s, 8) for b, a in ((-.006, .0078), (.001, .0078), (.0045, .0042))], lambda p, out, o=o: eye(lim(.5 + (p - o).dot(side) / (.0156 * s)), lim(.5 + (p - o).z / (.0156 * s))))
        u = (side - Z * t * .28).normalized()                                   # orelhas: disco com o miolo claro
        v = f.cross(u) * -1
        if v.z < 0: v = -v
        o = q(t * .054, -.004, .250)
        ring = lambda b, r: oval(o + f * b * s, u, v, r * s, r * s, 10)
        plain = lambda p, out, o=o: fur(lim(.5 + (p - o).dot(u) / (.06 * s)), lim(.5 + (p - o).dot(v) / (.06 * s)))
        light = lambda p, out, o=o: soft(lim(.5 + (p - o).dot(u) / (.04 * s)), lim(.5 + (p - o).dot(v) / (.04 * s)))
        stuffed(g, [ring(-.010, .021), ring(-.003, .0275), ring(.007, .0265), ring(.0085, .0205), ring(.0095, .0190)], plain, (None, light))
        limb = lambda x_, a, b, o: (lambda p, out: fur(lim(.5 + (p - o).dot(x_ if abs(out.dot(x_)) < .7 * out.length else b.cross(x_)) / (.09 * s)), lim((p - o).dot(b) / (a * s))))
        a0, a1 = q(t * .040, .000, .138), q(t * .100, .026, .046)               # bracos caidos para fora
        d = (a1 - a0).normalized()
        u, v = d.cross(f).normalized(), f
        v = u.cross(d).normalized()
        L = (a1 - a0).length / s
        arm = [oval(a0 + d * x * s, u, v, r * s, r * .92 * s, 10) for x, r in ((0, .017), (L * .28, .026), (L * .60, .032), (L * .84, .031), (L * 1.0, .022), (L * 1.06, .010))]
        stuffed(g, arm, limb(u, L * 1.06, d, a0))
        h0, h1 = q(t * .024, .012, .036), q(t * .072, .116, .045)               # pernas que abrem ate a sola
        d = (h1 - h0).normalized()
        u = Z.cross(d).normalized()
        v = d.cross(u).normalized()
        L = (h1 - h0).length / s
        leg = [oval(h0 + d * x * s, u, v, r * s, r * s, 10) for x, r in ((0, .028), (L * .45, .035), (L * .88, .0445), (L * .97, .0435), (L, .0365))]
        sole = lambda p, out, o=h1, u=u, v=v: soft(lim(.5 + (p - o).dot(u) / (.075 * s)), lim(.5 + (p - o).dot(v) / (.075 * s)))
        stuffed(g, leg, limb(u, L, d, h0), (None, sole))


def turned_(m, draw, deg):
    """Desenha e gira em volta da origem, so para ver de outro lado na folha."""
    draw()
    for g in m.values(): bmesh.ops.rotate(g.bm, verts=g.bm.verts[:], cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(deg), 3, "Z"))


OFICINA = {
    "jarro": {"hoje": lambda m, c, f: jug(m, c, FLORAL, Z.cross(f)), "A": lambda m, c, f: jug_cream(m, c, Z.cross(f)), "B": jug_green, "C": crock},
    "louceiro": {"hoje": lambda m, c, f: cloths(m, c, Z.cross(f), f, .32, .26, (0, 2, 3)), "A": fruit_bowl, "B": towels, "C": bread_box},
    "fogao": {"hoje": iron_stove, "A": lambda m, c, f: range_(m, c, f, "arco"), "B": lambda m, c, f: range_(m, c, f, "porta"), "C": lambda m, c, f: range_(m, c, f, "aberta")},
    "padrao": {"A": iron_stove, "lado": lambda m, c, f: turned_(m, lambda: iron_stove(m, c, f), 35)},
    "ursinho": {"A": teddy, "B": lambda m, c, f: teddy(m, c, f, 1), "C": lambda m, c, f: teddy(m, c, f, 2)},
    "ursinho_lado": {v: lambda m, c, f, k=k: turned_(m, lambda: teddy(m, c, f, k), 38) for k, v in enumerate("ABC")},
    "chaleira": {"A": lambda m, c, f: enamel_kettle(m, c, Z.cross(f))},
    "ancora": {"A": lambda m, c, f: anchor(m, c, Z, Z.cross(f))},
    "bigorna": {"A": lambda m, c, f: anvil(m, c, Z.cross(f))},
    "rebolo": {"A": lambda m, c, f: grindstone(m, m["moveis"], c), "lado": lambda m, c, f: turned_(m, lambda: grindstone(m, m["moveis"], c), 65)},
    "tempera": {"A": lambda m, c, f: oil_barrel(m, m["moveis"], c)},
    "morsa": {"A": vise, "lado": lambda m, c, f: vise(m, c, Z.cross(f))},
    "anzol": {"A": lambda m, c, f: fish_hook(m, c, 1.0), "B": lambda m, c, f: fish_hook(m, c, 1.0, True)},
    "cesto": {"A": yarn_basket, "B": yarn_crate, "C": cloth_basket},
    "costura": {"A": sewing_black, "B": sewing_green, "C": sewing_kit},
    "manequim": {"A": dress_stand, "B": wall_rack, "C": fabric_rolls},
}


def prop(m, name, version, c, f): OFICINA[name][version](m, c, f)
