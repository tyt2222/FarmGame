"""Objetos pequenos de dentro das casas: formas simples com a textura pintada (objetos.png e cartazes.png, feitas em make_surfaces.py).
Pedaco de build_houses.py, como food.py (usa spot, strip, faces e disc de la). m: as malhas da sala; c: o ponto na mesa ou prateleira."""

SPINES, SPINES2, PAPER, OPEN, DRY, WET, CAP, GLAZE, COINS, METAL, LID, WOOL, COMPASS, CLOCK, SCALLOP, CLOTHS = range(16)
FLORAL, RED, GREEN, OCHER = range(4)            # tiras de GLAZE
COPPER, IRON, ENAMEL, BRASS = range(4)          # tiras de METAL
SPINE_OF = {4: (0, 4), 5: (1, 5), 6: (2, 6), 3: (3, 7), 0: (7, 3)}      # fileira de props -> lombadas
FILL_OF = {0: (DRY, 0), 6: (DRY, 1), 4: (DRY, 2), 3: (DRY, 3), 1: (WET, 0), 5: (WET, 1), 7: (WET, 2), 2: (WET, 3)}
POSTERS = {"mundo": (0, 0, 64, 42), "naufragios": (64, 0, 64, 42), "carta": (0, 42, 64, 42), "recifes": (64, 42, 64, 42), "peixes": (0, 84, 64, 42),
           "barco": (64, 84, 64, 42), "letras": (0, 126, 44, 64), "bordado": (44, 126, 44, 44), "urso": (88, 126, 20, 20), "casinha": (88, 148, 40, 30)}


def tira(k, s):
    """Tira s do quadro k: a em volta, b de baixo para cima."""
    return lambda a, b: strip(k, s, a, 1 - b)


def sub(k, j):
    """Quarto j (16 x 16) do quadro k."""
    return lambda a, b: spot(k, (j % 2 + .04 + a * .92) / 2, (j // 2 + .96 - b * .92) / 2)


def hue(row):
    """Cor lisa parecida com a da fileira da textura props."""
    if row == 2: return lambda a, b: strip(PAPER, 3, .55, .6)
    if row in (1, 7): return lambda a, b: strip(PAPER, 2, .55, .6)      # no meio de um pixel: na divisa a cor fica pulando
    j = SPINE_OF[row][0]
    return lambda a, b: spot((SPINES, SPINES2)[j // 4], (j % 4 + .5) / 4, .97)


def lathe(g, c, prof, uv, n=10, inside=False, per=8):
    """Peca redonda de aneis (raio, altura), de baixo para cima. per: lados que gastam uma volta inteira da pintura."""
    at_ = lambda r, z, i: c + P(r * math.cos(2 * math.pi * (i + .5) / n), r * math.sin(2 * math.pi * (i + .5) / n), z)
    k = len(prof) - 1
    for j, ((r0, z0), (r1, z1)) in enumerate(zip(prof, prof[1:])):
        for i in range(n):
            q = [at_(r0, z0, i), at_(r0, z0, i + 1), at_(r1, z1, i + 1), at_(r1, z1, i)]
            t = 2 * math.pi * (i + 1) / n
            out = P(math.cos(t), math.sin(t), 0) * (z1 - z0) - Z * (r1 - r0)
            a0, a1, b0, b1 = i % per / per, (i % per + 1) / per, j / k, (j + 1) / k
            faces(g, q, [(0, 1, 2, 3)], [[uv(a0, b0), uv(a1, b0), uv(a1, b1), uv(a0, b1)]], sum(q, V()) / 4 - out * (-1 if inside else 1))


def top_(g, c, r, uv, n=10):
    """Tampa lisa: cha, tinta, agua."""
    faces(g, [c + P(r * math.cos(2 * math.pi * (i + .5) / n), r * math.sin(2 * math.pi * (i + .5) / n), 0) for i in range(n)], [tuple(range(n))], [[uv(.55, .4)] * n], c - Z)


def rod(g, path, r, uv, n=5):
    """Alca, bico ou cabo: um tubo que segue os pontos."""
    r = r if isinstance(r, (list, tuple)) else [r] * len(path)
    rings = []
    for i, p in enumerate(path):
        d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        u = d.cross(Z if abs(d.z) < .9 else X).normalized()
        v = d.cross(u)
        rings.append([p + (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)) * r[i] for k in range(n)])
    for j in range(len(path) - 1):
        for k in range(n):
            q = [rings[j][k], rings[j][(k + 1) % n], rings[j + 1][(k + 1) % n], rings[j + 1][k]]
            faces(g, q, [(0, 1, 2, 3)], [[uv(.2, .2), uv(.2, .8), uv(.7, .8), uv(.7, .2)]], (path[j] + path[j + 1]) / 2)
    for ring, p, o in ((rings[0], path[0], path[1]), (rings[-1], path[-1], path[-2])):
        faces(g, ring, [tuple(range(n))], [[uv(.55, .4)] * n], o)


def box(g, c, u, v, w, front, side, top):
    """Caixa: c = meio de baixo; u, v = meias medidas; w = altura. front: faces de +v e -v; side: de +u e -u."""
    k = [c + u * a + v * b + w * h for h in (0, 1) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    around = lambda f: [f(0, 0), f(1, 0), f(1, 1), f(0, 1)]
    faces(g, k, [(0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7), (4, 5, 6, 7), (0, 1, 2, 3)],
          [around(front), around(front), around(side), around(side), around(top), around(top)], c + w * .5)


def facing(g, c, n, up, draw):
    """Desenha em volta da origem, virado para cima, e poe em pe na parede: o que olhava para Z olha para n."""
    old = set(g.bm.verts)
    draw()
    side = up.cross(n)
    for v in g.bm.verts:
        if v not in old: v.co = c + side * v.co.x + up * v.co.y + n * v.co.z


def books(m, rnd, a, b, z, depth, up, rows=(4, 5, 6, 3, 0)):
    """Livros em pe de a ate b numa prateleira; up: para onde olham as lombadas."""
    g = tex(m, "objetos")
    d = (b - a).normalized()
    if d.cross(Z).dot(up) < 0: d, a, b = -d, b, a       # sempre da esquerda para a direita de quem olha
    t, size, i = 0.0, (b - a).length, 0
    while t < size - .05:
        w, h = rnd.uniform(.05, .085), rnd.uniform(.22, .32)
        row = rnd.choice(rows)
        j = SPINE_OF[row][i % 2]
        spine = lambda x, y: spot((SPINES, SPINES2)[j // 4], (j % 4 + .03 + .94 * x) / 4, 1 - y)
        cover = lambda x, y: spot((SPINES, SPINES2)[j // 4], (j % 4 + .5) / 4, .97)
        out = depth / 2 - .012 * ((i * 5) % 3)
        box(g, a + d * (t + w / 2) + Z * z + up * (out - depth / 2), d * (w / 2 - .003), up * (depth / 2 - .015), Z * h, spine, cover, tira(PAPER, 0))
        t += w
        i += 1


def lying_book(m, c, along_, w, d, h, j):
    """Livro deitado: along_ e o lado da lombada."""
    g = tex(m, "objetos")
    side = along_.cross(Z)
    spine = lambda x, y: spot((SPINES, SPINES2)[j // 4], (j % 4 + .05 + .9 * y) / 4, x)
    cover = lambda x, y: spot((SPINES, SPINES2)[j // 4], (j % 4 + .5) / 4, .97)
    box(g, c, along_ * w / 2, side * d / 2, Z * h, spine, tira(PAPER, 0), cover)


def open_book(m, c, x, y, w=.38, h=.27):
    """Livro ou caderno aberto. x: para a direita de quem le; y: para o alto da pagina."""
    g = tex(m, "objetos")
    box(g, c, x * (w / 2 + .012), y * (h / 2 + .012), Z * .01, hue(4), hue(4), hue(4))
    prof = [(-.5, .013), (-.42, .026), (-.2, .034), (0, .018), (.2, .034), (.42, .026), (.5, .013)]
    vs = [c + x * a * w + y * b * h + Z * z for a, z in prof for b in (-.5, .5)]
    n = len(prof)
    faces(g, vs, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(n - 1)],
          [[spot(OPEN, prof[i][0] + .5, 1), spot(OPEN, prof[i + 1][0] + .5, 1), spot(OPEN, prof[i + 1][0] + .5, 0), spot(OPEN, prof[i][0] + .5, 0)] for i in range(n - 1)], c - Z)
    for b in (-.5, .5):
        faces(g, [c + x * a * w + y * b * h + Z * z for a, z in prof] + [c + x * .5 * w + y * b * h + Z * .008, c - x * .5 * w + y * b * h + Z * .008], [tuple(range(n + 2))],
              [[strip(PAPER, 0, a + .5, .2) for a, z in prof] + [strip(PAPER, 0, 1, .9), strip(PAPER, 0, 0, .9)]], c)


def sheet(m, c, x, y, w=.2, h=.28):
    """Folha escrita solta na mesa."""
    faces(tex(m, "objetos"), [c - x * w / 2 - y * h / 2, c + x * w / 2 - y * h / 2, c + x * w / 2 + y * h / 2, c - x * w / 2 + y * h / 2], [(0, 1, 2, 3)],
          [[spot(OPEN, .04, .97), spot(OPEN, .46, .97), spot(OPEN, .46, .03), spot(OPEN, .04, .03)]], c - Z)


def jar(m, q, row, s=1.0):
    """Pote de vidro (glass.gdshader) com o tempero pintado dentro; tampa de pano ou de rolha."""
    g, gl = tex(m, "objetos"), m.setdefault("copo", S.Mesh())
    k, i = FILL_OF[row]
    lathe(g, q, [(.046 * s, .008 * s), (.049 * s, .06 * s), (.047 * s, .098 * s)], tira(k, i), 8)
    top_(g, q + Z * .098 * s, .047 * s, lambda a, b: strip(k, i, .4, .2), 8)
    gl.tube([q + Z * z * s for z in (.002, .012, .115, .13, .145)], [.052 * s, .057 * s, .057 * s, .045 * s, .045 * s], 0, n=8)
    if row in (0, 4, 6):
        disc(g, q + Z * .138 * s, [(.064 * s, -.022 * s), (.050 * s, .010 * s), (.022 * s, .016 * s)], CAP, 8, wave=.004 * s)
    else:
        lathe(g, q + Z * .128 * s, [(.040 * s, 0), (.043 * s, .034 * s), (.003, .036 * s)], tira(PAPER, 1), 8)


def cup(m, c, glaze=FLORAL, tea=1, d=X, s=1.0):
    """Xicara ou caneca de louca. tea: fileira da cor da bebida, ou None."""
    g = tex(m, "objetos")
    lathe(g, c, [(.040 * s, 0), (.056 * s, .022 * s), (.060 * s, .092 * s)], tira(GLAZE, glaze), 10)
    lathe(g, c, [(.050 * s, .050 * s), (.053 * s, .092 * s)], tira(PAPER, 0), 10, inside=True)
    lathe(g, c, [(.060 * s, .092 * s), (.053 * s, .0921 * s)], tira(PAPER, 0), 10)
    top_(g, c + Z * .072 * s, .051 * s, hue(tea if tea is not None else 2))
    rod(g, [c + d * a * s + Z * z * s for a, z in ((.054, .024), (.092, .032), (.096, .062), (.055, .078))], .010 * s, tira(GLAZE, glaze))


def teapot(m, c, glaze=FLORAL, d=X, s=1.0):
    g = tex(m, "objetos")
    uv = tira(GLAZE, glaze)
    lathe(g, c, [(.058 * s, 0), (.098 * s, .040 * s), (.100 * s, .078 * s), (.056 * s, .118 * s)], uv, 10)
    lathe(g, c, [(.060 * s, .114 * s), (.050 * s, .132 * s), (.004, .140 * s)], uv, 10)
    lathe(g, c + Z * .136 * s, [(.010 * s, 0), (.018 * s, .014 * s), (.002, .026 * s)], tira(METAL, BRASS), 6)
    rod(g, [c + d * a * s + Z * z * s for a, z in ((.08, .045), (.135, .065), (.168, .118))], [.024 * s, .018 * s, .012 * s], uv, 6)
    rod(g, [c - d * a * s + Z * z * s for a, z in ((.085, .098), (.145, .106), (.150, .060), (.092, .038))], .012 * s, uv)


def kettle(m, c, metal=ENAMEL, d=X, s=1.0):
    g = tex(m, "objetos")
    uv = tira(METAL, metal)
    lathe(g, c, [(.098 * s, 0), (.112 * s, .030 * s), (.092 * s, .098 * s), (.050 * s, .128 * s)], uv, 10)
    lathe(g, c, [(.054 * s, .124 * s), (.046 * s, .140 * s), (.004, .146 * s)], uv, 10)
    lathe(g, c + Z * .142 * s, [(.012 * s, 0), (.018 * s, .014 * s), (.002, .026 * s)], hue(2), 6)
    rod(g, [c + d * a * s + Z * z * s for a, z in ((.09, .050), (.142, .074), (.170, .122))], [.026 * s, .018 * s, .013 * s], uv, 6)
    rod(g, [c + d * a * s + Z * z * s for a, z in ((-.082, .104), (-.070, .190), (0, .222), (.070, .190), (.082, .104))], .010 * s, hue(2))


def pan(m, c, r=.14, h=.13, metal=COPPER, d=X):
    """Panela com tampa e duas alcas."""
    g = tex(m, "objetos")
    lathe(g, c, [(r * .90, 0), (r, .02), (r, h)], tira(METAL, metal), 12)
    disc(g, c, [(r * 1.05, h), (r * 1.02, h + .014), (r * .5, h + .034), (r * .2, h + .037)], LID, 12)
    lathe(g, c + Z * (h + .034), [(.012, 0), (.022, .016), (.002, .030)], hue(2), 6)
    e = d.cross(Z)
    for s in (-1, 1): rod(g, [c + d * s * a + e * b + Z * (h * .72) for a, b in ((r * .97, -.045), (r + .035, -.035), (r + .035, .035), (r * .97, .045))], .010, tira(METAL, metal))


def frypan(m, c, n, r=.15, metal=IRON):
    """Frigideira pendurada pelo cabo; c: o meio dela, n: para a sala."""
    g = tex(m, "objetos")
    def one():
        lathe(g, P(0, 0, 0), [(r, 0), (r * .86, .045)], tira(METAL, metal), 12)
        disc(g, P(0, 0, 0), [(r * .86, .045), (r * .4, .046)], LID, 12)
        rod(g, [P(0, r * .92, .018), P(0, r + .10, .022), P(0, r + .21, .018)], [.016, .013, .017], tira(METAL, metal))
    facing(g, c, n, Z, one)


def jug(m, c, glaze=FLORAL, d=X, s=1.0):
    g = tex(m, "objetos")
    uv = tira(GLAZE, glaze)
    lathe(g, c, [(.060 * s, 0), (.098 * s, .050 * s), (.090 * s, .120 * s), (.052 * s, .205 * s), (.066 * s, .270 * s)], uv, 10)
    lathe(g, c, [(.044 * s, .215 * s), (.058 * s, .270 * s)], hue(2), 10, inside=True)
    lathe(g, c, [(.066 * s, .270 * s), (.058 * s, .2701 * s)], tira(PAPER, 0), 10)
    top_(g, c + Z * .22 * s, .046 * s, hue(2))
    rod(g, [c - d * a * s + Z * z * s for a, z in ((.055, .238), (.125, .232), (.135, .150), (.088, .085))], .013 * s, uv)


def basin(m, c, glaze=FLORAL, r=.2):
    g = tex(m, "objetos")
    lathe(g, c, [(r * .5, 0), (r * .85, .04), (r, .11)], tira(GLAZE, glaze), 12)
    lathe(g, c, [(r * .80, .055), (r * .94, .11)], tira(PAPER, 0), 12, inside=True)
    lathe(g, c, [(r, .11), (r * .94, .1101)], tira(PAPER, 0), 12)
    ring = [c + Z * .088 + P(math.cos(k * math.pi / 6), math.sin(k * math.pi / 6), 0) * r * .885 for k in range(12)]     # a agua e do jogo (fountain.gdshader)
    m.setdefault("agua", S.Mesh()).solid(ring, [tuple(range(12))], [[(0, 0)] * 12])


def ball(m, c, r, row):
    """Novelo de la."""
    j = {4: 0, 5: 1, 6: 2}.get(row, 3)
    lathe(tex(m, "objetos"), c, [(r * .25, -r * .95), (r * .8, -r * .6), (r, 0), (r * .8, r * .6), (r * .06, r * .97)], lambda a, b: sub(WOOL, j)(a, (b * 2) % 1.001), 8, per=4)


def scallop(m, c, s, a=0):
    """Concha em leque, deitada; a: para onde aponta o leque."""
    disc(tex(m, "objetos"), c, [(s, 0), (s * .82, s * .30), (s * .40, s * .46)], SCALLOP, 9, 1, .9, a)


def conch(m, c, s, d=X):
    """Buzio: cone de voltas, deitado."""
    g = tex(m, "objetos")
    uv = lambda a, b: spot(SCALLOP, .30 + .40 * b, .10 + .8 * a)
    rod(g, [c + d * s * t + Z * s * h for t, h in ((-.62, .10), (-.34, .34), (-.05, .40), (.02, .38), (.22, .30), (.26, .28), (.42, .20), (.60, .10))],
        [s * r for r in (.06, .32, .40, .33, .29, .22, .18, .02)], uv, 8)
    lathe(g, c + d.cross(Z) * s * .30 + Z * s * .10, [(s * .10, 0), (s * .22, s * .10), (s * .05, s * .30)], hue(4), 7)


def oil_lamp(m, c, s=1.0):
    """Lampiao: base e tampa de latao, vidro e chama."""
    g, gl = tex(m, "objetos"), m.setdefault("copo", S.Mesh())
    uv = tira(METAL, BRASS)
    lathe(g, c, [(.075 * s, 0), (.082 * s, .02 * s), (.060 * s, .055 * s), (.003, .058 * s)], uv, 10)
    gl.tube([c + Z * z * s for z in (.056, .10, .16, .205)], [.045 * s, .066 * s, .060 * s, .040 * s], 0, n=10)
    flame(m, c + Z * .062 * s, .11 * s)
    lathe(g, c, [(.052 * s, .200 * s), (.056 * s, .215 * s), (.030 * s, .245 * s), (.004, .250 * s)], uv, 10)
    e = X if s < 1.05 else Y
    rod(g, [c + e * a * s + Z * z * s for a, z in ((-.078, .02), (-.100, .15), (-.060, .27), (0, .305), (.060, .27), (.100, .15), (.078, .02))], .007 * s, uv)


def dial(m, c, n, up, r, k=COMPASS):
    """Bussola, barometro ou relogio: caixa de latao com o mostrador pintado."""
    g = tex(m, "objetos")
    def one():
        lathe(g, P(0, 0, 0), [(r * .96, 0), (r, .012), (r * .96, .034), (r * .84, .030)], tira(METAL, BRASS), 14)
        disc(g, P(0, 0, 0), [(r * .86, .0295), (r * .4, .0296)], k, 14)
    facing(g, c, n, up, one)


def paint_pot(m, c, row, s=1.0, to=X):
    """Potinho de tinta, com um escorrido do lado de to."""
    g = tex(m, "objetos")
    lathe(g, c, [(.046 * s, 0), (.050 * s, .10 * s), (.042 * s, .1001 * s)], tira(METAL, ENAMEL) if row == 0 else tira(PAPER, 0), 8)
    lathe(g, c, [(.041 * s, .08 * s), (.042 * s, .10 * s)], hue(2), 8, inside=True)
    top_(g, c + Z * .088 * s, .043 * s, hue(row), 8)
    e = to.cross(Z)
    q = c + to * .0505 * s
    faces(g, [q + e * a * s + Z * z * s for a, z in ((-.018, .103), (.020, .103), (.016, .060), (.006, .066), (-.004, .034), (-.014, .058))], [tuple(range(6))], [[hue(row)(0, 0)] * 6], c)


def cloths(m, c, x, y, w=.3, d=.24, pile=(0, 1, 2)):
    """Panos ou toalhas dobrados, um em cima do outro."""
    g = tex(m, "objetos")
    for i, j in enumerate(pile):
        uv = sub(CLOTHS, j)
        side = lambda a, b: uv(a, .1 + .16 * b)
        box(g, c + Z * .046 * i + x * .008 * (i % 2), x * (w / 2 - .008 * i), y * (d / 2 - .006 * i), Z * .043, side, side, uv)


def poster(m, c, n, up, w, h, name):
    """Mapa, carta ou desenho: uma folha pintada de cartazes.png, na frente do ponto c."""
    x0, y0, a, b = POSTERS[name]
    side = up.cross(n) * w / 2
    v = up * h / 2
    at_ = lambda s, t: ((x0 + .5 + s * (a - 1)) / 128, 1 - (y0 + .5 + t * (b - 1)) / 192)
    faces(tex(m, "cartazes"), [c - side - v, c + side - v, c + side + v, c - side + v], [(0, 1, 2, 3)], [[at_(0, 1), at_(1, 1), at_(1, 0), at_(0, 0)]], c - n)


def medal(m, c, n, up, r, name, k=14):
    """Como poster, mas redondo: bordado no aro, carinha."""
    x0, y0, a, b = POSTERS[name]
    side = up.cross(n)
    ring = [(math.cos(2 * math.pi * i / k), math.sin(2 * math.pi * i / k)) for i in range(k)]
    faces(tex(m, "cartazes"), [c + side * s * r + up * t * r for s, t in ring], [tuple(range(k))],
          [[((x0 + a / 2 + s * (a / 2 - .5)) / 128, 1 - (y0 + b / 2 - t * (b / 2 - .5)) / 192) for s, t in ring]], c - n)
