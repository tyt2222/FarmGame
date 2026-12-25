"""O bau que o jogador vai ter (bau.png): caixa e tampa separadas, para abrir. As versoes entram na oficina.
Caixa: origem no meio do fundo, a frente para f. Tampa: origem na dobradica, atras; f e up giram com ela."""
K_WOOD, K_WOOD2, K_LID, K_LID2 = px(0, 0, 64, 16), px(0, 16, 64, 16), px(0, 32, 64, 16), px(0, 48, 64, 16)
K_DARK, K_IN, K_IRON, K_SHINE = px(0, 64, 64, 16), px(0, 80, 64, 16), px(64, 0, 64, 16), px(64, 16, 64, 16)
K_STEEL, K_HOLE, K_PALE, K_PALE2 = px(64, 32, 32, 16), px(96, 32, 16, 16), px(64, 48, 64, 16), px(64, 64, 64, 16)
TRUNKS = {      # size: largura, fundo e altura da caixa; rise: altura da tampa; n: tabuas dela; post: a moldura, que sobe pelos cantos e da a volta na tampa; rails: ela tambem corre pela emenda; band: a faixa do meio
    "A": dict(size=(.70, .46, .32), box=(K_WOOD, K_WOOD2, K_WOOD), lid=(K_LID, K_LID2), post=K_DARK, rise=.20, n=6, rails=False, band=None),
    "B": dict(size=(.70, .46, .32), box=(K_WOOD, K_WOOD2, K_WOOD), lid=(K_LID, K_LID2), post=K_DARK, rise=.20, n=6, rails=True, band=(K_DARK, K_DARK)),
    "C": dict(size=(.70, .46, .32), box=(K_WOOD, K_WOOD2, K_WOOD), lid=(K_LID, K_LID2), post=K_DARK, rise=.20, n=6, rails=True, band=(K_IRON, K_SHINE)),
}


def trunk_box(m, c, f, kind):
    k, g, x = TRUNKS[kind], tex(m, "bau"), Z.cross(f)
    w, d, h = (v * q for v, q in zip(k["size"], (.5, .5, 1)))
    for i, t in enumerate(k["box"]):                       # tres tabuas de cada lado, com uma frestinha de sombra
        z, e = .040 + (h - .040) * (i + .5) / 3, .004 * (i % 2)
        for s in (-1, 1):
            y = c + f * s * (d - .024 - e) + Z * z
            plank_(g, y - x * (w - .03), y + x * (w - .03), (h - .040) / 3 - .005, .036, f, t, end=K_DARK)
            y = c + x * s * (w - .024 - e) + Z * (z - .007)
            plank_(g, y - f * (d - .03), y + f * (d - .03), (h - .040) / 3 - .005, .036, x, t, end=K_DARK)
    wall = lambda s, t: [c + x * a * (w - .054) + f * b * (d - .054) + Z * z for a, b in ((s, t), (s, -t)) for z in (.05, h - .008)]
    A, B_ = w - .054, d - .054                             # forro escuro
    for u, v, a, b in ((x, f, A, B_), (x, -f, A, B_), (f, x, B_, A), (f, -x, B_, A)):
        faces(g, [c + u * -a + v * b + Z * .05, c + u * a + v * b + Z * .05, c + u * a + v * b + Z * (h - .008), c + u * -a + v * b + Z * (h - .008)], [(0, 1, 2, 3)], [[K_IN(0, 0), K_IN(1, 0), K_IN(1, 1), K_IN(0, 1)]], c + v * 9)
    faces(g, [c + x * a * A + f * b * B_ + Z * .05 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [(0, 1, 2, 3)], [[K_IN(0, 0), K_IN(1, 0), K_IN(1, 1), K_IN(0, 1)]], c - Z * 9)
    for a in (-1, 1):                                      # cantos e rodape
        for b in (-1, 1):
            p = c + x * a * (w - .020) + f * b * (d - .020)
            plank_(g, p, p + Z * (h + .002), .060, .060, f, k["post"], end=K_DARK)
    for s in (-1, 1):
        y = c + f * s * (d - .016) + Z * .027
        plank_(g, y - x * (w - .034), y + x * (w - .034), .044, .042, f, K_DARK, end=K_DARK)
        y = c + x * s * (w - .016) + Z * .029
        plank_(g, y - f * (d - .034), y + f * (d - .034), .038, .042, x, K_DARK, end=K_DARK)
    if k["rails"]:
        for s in (-1, 1):
            y = c + f * s * (d - .016) + Z * (h - .030)
            plank_(g, y - x * (w - .034), y + x * (w - .034), .047, .042, f, k["post"], end=K_DARK)
            y = c + x * s * (w - .016) + Z * (h - .030)
            plank_(g, y - f * (d - .042), y + f * (d - .042), .046, .042, x, k["post"], end=K_DARK)
    if k["band"]:
        for q in (-1, 1):
            y = c + f * q * (d + .001)
            plank_(g, y + Z * .010, y + Z * (h + .002), .076, .024, f, k["band"][0], end=K_DARK)
    y = c + f * (d + .010) + Z * (h - .012)                # a fechadura: placa de cinco lados, com a ponta por cima da emenda
    shape = [(-.060, -.085), (.060, -.085), (.078, .040), (0, .088), (-.078, .040)]
    ring = lambda q, z: [y + x * a * q + Z * (b * q) + f * z for a, b in shape]
    lo, mid, hi, pit = ring(1, -.012), ring(1, .020), ring(.86, .032), ring(.76, .028)
    for a, b, t in ((lo, mid, K_IRON), (mid, hi, K_STEEL), (hi, pit, K_STEEL)):
        for i in range(5):
            e = (i + 1) % 5
            faces(g, [a[i], a[e], b[e], b[i]], [(0, 1, 2, 3)], [[t(.1, .1), t(.9, .1), t(.9, .5), t(.1, .5)]], y - f * (.05 if t is K_IRON or a is mid else 9))
    faces(g, pit, [tuple(range(5))], [[K_IRON(.02 + (b + .09) * 2, .5 + a * 2.4) for a, b in shape]], y - f)
    disc(g, y + f * .027 + Z * .014, f, .019, .006, K_HOLE, 8)
    plank_(g, y + f * .029 - Z * .042, y + f * .029 + Z * .010, .018, .006, f, K_HOLE, end=K_HOLE)


def disc(g, c, n, r, t, uv, k=14):
    """Chapa redonda de espessura t, virada para n, com a borda quebrada."""
    u = n.cross(Z).normalized(); v = n.cross(u)
    ring = lambda q, z: [c + (u * math.cos(math.tau * i / k) + v * math.sin(math.tau * i / k)) * q + n * z for i in range(k)]
    a, b, e = ring(r, 0), ring(r, t * .7), ring(r - t * .3, t)
    faces(g, e, [tuple(range(k))], [[uv(.5 + .4 * math.cos(math.tau * i / k), .5 + .4 * math.sin(math.tau * i / k)) for i in range(k)]], c - n)
    for p, q in ((a, b), (b, e)):
        for i in range(k):
            j = (i + 1) % k
            faces(g, [p[i], p[j], q[j], q[i]], [(0, 1, 2, 3)], [[uv(i / k, .1), uv((i + 1) / k, .1), uv((i + 1) / k, .5), uv(i / k, .5)]], c)


def trunk_lid(m, h, f, up, kind):
    k, g, x = TRUNKS[kind], tex(m, "bau"), up.cross(f)
    w, d, n, rise = k["size"][0] / 2 - .006, k["size"][1], k["n"], k["rise"]
    outer = lambda o: [h + f * (d / 2 - math.cos(math.pi * i / n) * (d / 2 + o)) + up * ((rise + o) * math.sin(math.pi * i / n) ** .8) for i in range(n + 1)]
    mid = h + f * d / 2
    out, inn = outer(0), outer(-.034)
    for i in range(n):                                     # uma tabua por faixa
        t, e = k["lid"][i % 2], .004 * (i % 2)
        a, b, a2, b2 = out[i], out[i + 1], inn[i], inn[i + 1]
        W_ = w - e
        faces(g, [a - x * W_, a + x * W_, b + x * W_, b - x * W_], [(0, 1, 2, 3)], [[t(0, 0), t(1, 0), t(1, 1), t(0, 1)]], mid)
        faces(g, [a2 - x * W_, a2 + x * W_, b2 + x * W_, b2 - x * W_], [(0, 1, 2, 3)], [[K_IN(0, 0), K_IN(1, 0), K_IN(1, 1), K_IN(0, 1)]], mid + up * 9)
        for s in (-1, 1):
            faces(g, [a + x * s * W_, b + x * s * W_, b2 + x * s * W_, a2 + x * s * W_], [(0, 1, 2, 3)], [[K_DARK(i / n, .2), K_DARK((i + 1) / n, .2), K_DARK((i + 1) / n, .8), K_DARK(i / n, .8)]], mid)
    for p, q in ((out[0], inn[0]), (out[-1], inn[-1])):
        v = w - .046
        faces(g, [p - x * v, p + x * v, q + x * v, q - x * v], [(0, 1, 2, 3)], [[K_DARK(0, 0), K_DARK(1, 0), K_DARK(1, .4), K_DARK(0, .4)]], mid + up * 9)
    for s in (-1, 1):                                      # as cabeceiras, um pouco para dentro
        for e, uv, far in ((w - .014, k["box"][0], 0), (w - .049, K_IN, 9)):
            faces(g, [p + x * s * e for p in outer(-.030)], [tuple(range(n + 1))], [[uv(.1 + .8 * (p - h).dot(f) / d, .1 + .8 * (p - h).dot(up) / rise) for p in outer(-.030)]], mid + x * s * far * 9)
    def hoop(o, sw, st, deep, iron, shine):                # volta por cima da tampa
        top, low = outer(st), outer(-deep)
        for i in range(n):
            u0, u1 = i / n, (i + 1) / n
            quad = lambda a, b, far, uv: faces(g, [a[i] + o - x * sw / 2, a[i] + o + x * sw / 2, b[i + 1] + o + x * sw / 2, b[i + 1] + o - x * sw / 2], [(0, 1, 2, 3)], [[uv(u0, 0), uv(u0, 1), uv(u1, 1), uv(u1, 0)]], far)
            quad(top, top, mid + o, shine)
            if deep > .02: quad(low, low, mid + o + up * 9, iron)
            for q in (-1, 1):
                e = o + x * q * sw / 2
                faces(g, [low[i] + e, low[i + 1] + e, top[i + 1] + e, top[i] + e], [(0, 1, 2, 3)], [[iron(u0, .1), iron(u1, .1), iron(u1, .5), iron(u0, .5)]], mid + o)
        for p, q in ((low[0], top[0]), (low[-1], top[-1])):
            faces(g, [p + o - x * sw / 2, p + o + x * sw / 2, q + o + x * sw / 2, q + o - x * sw / 2], [(0, 1, 2, 3)], [[iron(0, 0), iron(0, 1), iron(.1, 1), iron(.1, 0)]], mid + up * 9)
    for s in (-1, 1):
        hoop(x * s * (k["size"][0] / 2 - .020), .060, .010, .040, k["post"], K_SHINE if k["post"] is K_IRON else K_DARK)      # a moldura dos cantos continua aqui
        if k["rails"]:
            y = mid + f * s * (d / 2 - .008) + up * .026
            plank_(g, y - x * (w - .030), y + x * (w - .030), .044, .030, f, k["post"], end=K_DARK)
            y = mid + x * s * (w - .006) + up * .026
            plank_(g, y - f * (d / 2 - .042), y + f * (d / 2 - .042), .042, .034, x, k["post"], end=K_DARK)
    if k["band"]: hoop(x * 0, .076, .013, 0, *k["band"])


def trunk(m, c, f, kind, open_=0):
    """O bau inteiro; open_: graus da tampa."""
    a = math.radians(open_)
    trunk_box(m, c, f, kind)
    trunk_lid(m, c - f * TRUNKS[kind]["size"][1] / 2 + Z * (TRUNKS[kind]["size"][2] + .007), f * math.cos(a) + Z * math.sin(a), Z * math.cos(a) - f * math.sin(a), kind)


OFICINA.update({
    "bau": {k: lambda m, c, f, k=k: turned_(m, lambda: trunk(m, c, f, k), 28) for k in "ABC"},
    "bau_aberto": {k: lambda m, c, f, k=k: turned_(m, lambda: trunk(m, c, f, k, 105), 28) for k in "ABC"},
})
