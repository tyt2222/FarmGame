"""A mesa de trabalho do quarto do barco, onde o jogador cria coisas, e os materiais miudos: corda, pregos e isca. Texturas: sucata.png
(madeira do mar) e ferraria.png. As versoes da mesa entram na oficina; o jogo usa a escolhida em tools/build_trawler.py."""
BENCH_W, BENCH_D, BENCH_H = 1.10, .60, .80      # largura, fundo e altura do tampo: a mesma caixa nas tres


def prism_(g, pts, n, t, uv, edge):
    """Chapa: o contorno pts (num plano so) com espessura t ao longo de n."""
    mid = sum(pts, V()) / len(pts)
    u = (pts[1] - pts[0]).normalized()
    v = n.cross(u)
    s, r = [(p - mid).dot(u) for p in pts], [(p - mid).dot(v) for p in pts]
    at = lambda i: uv((s[i] - min(s)) / (max(s) - min(s)), (r[i] - min(r)) / (max(r) - min(r)))
    k = len(pts)
    for e in (-.5, .5): faces(g, [p + n * t * e for p in pts], [tuple(range(k))], [[at(i) for i in range(k)]], mid)
    for i in range(k):
        j = (i + 1) % k
        faces(g, [pts[i] - n * t / 2, pts[j] - n * t / 2, pts[j] + n * t / 2, pts[i] + n * t / 2], [(0, 1, 2, 3)], [[edge(0, 0), edge(1, 0), edge(1, 1), edge(0, 1)]], mid)


def hand_saw(m, o, u, v, s=1.0):
    """Serrote: o cabo em o, a lamina ao longo de u e as costas dela para v."""
    n = u.cross(v).normalized()
    p = lambda a, b: o + u * a * s + v * b * s
    prism_(tex(m, "ferraria"), [p(.05, -.055), p(.44, -.022), p(.44, .040), p(.05, .062)], n, .008 * s, U_STEEL, U_IRON)
    prism_(tex(m, "sucata"), [p(-.045, -.075), p(.045, -.062), p(.085, .0), p(.075, .066), p(-.015, .080), p(-.075, .035), p(-.035, -.005)], n, .030 * s, Q_RED, Q_RED)


def hand_hammer(m, o, d, down, s=1.0):
    """Martelo: a cabeca em o, ao longo de d, e o cabo para down."""
    hammer_head(m, o, d, s)
    tubo(tex(m, "ferraria"), [o + down * a * s for a in (.02, .10, .22, .30)], [.015 * s, .014 * s, .018 * s, .017 * s], d, U_HANDLE, 8)


def rope_coil(m, c, r=.085, turns=3, t=.017):
    """Corda enrolada no chao, com a ponta solta."""
    g = tex(m, "sucata")
    for k in range(turns):
        rr = r - .006 * (k % 2)
        rope_(g, [c + Z * (t + k * t * 1.55) + (X * math.cos(math.tau * i / 14) + Y * math.sin(math.tau * i / 14)) * rr for i in range(14)], t, Z, True)
    rope_(g, [c + X * r + Z * (t * 1.55 * turns + t * .6), c + X * (r + .035) - Y * .03 + Z * t * 2.4, c + X * (r + .055) - Y * .075 + Z * t * 1.05, c + X * (r + .05) - Y * .125 + Z * t * 1.05], [t, t, t, t * .8], Z)


def nail(m, a, d, s=1.0):
    """Prego grande: a cabeca em a, a ponta para d."""
    g, ref = tex(m, "ferraria"), (d.cross(Z) if abs(d.z) < .9 else X).normalized()
    tubo(g, [a, a + d * .010 * s], .020 * s, ref, U_IRON, 8)
    tubo(g, [a + d * .009 * s, a + d * .105 * s, a + d * .135 * s], [.0085 * s, .0080 * s, .0012 * s], ref, U_STEEL, 6)


def nail_pile(m, c):
    for k, (x, y, z, turn) in enumerate(((-.050, -.020, .020, .15), (-.030, .035, .020, -.40), (.055, .010, .034, 2.65), (.010, -.050, .036, 1.25), (-.045, .010, .052, .55))):
        nail(m, c + X * x + Y * y + Z * z, P(math.cos(turn), math.sin(turn), -.10).normalized())


def bait_tub(m, c, f):
    """Baldinho de madeira com rabos de peixe para fora."""
    g, s, x = tex(m, "sucata"), tex(m, "ferraria"), Z.cross(f)
    torno(g, c, [(.060, 0), (.078, .105)], Q_PINE, 12)
    torno(g, c, [(.069, .088), (.0695, .089)], Q_BARK, 12)
    for z, r in ((.022, .0655), (.078, .0750)): rope_(g, [c + Z * z + (x * math.cos(math.tau * i / 12) + f * math.sin(math.tau * i / 12)) * r for i in range(12)], .0075, Z, True)
    for a, b, lean, turn in ((-.026, .012, -.22, .3), (.030, .008, .25, -.35), (.002, -.026, .02, .1)):
        up = (Z + x * lean).normalized()
        side = (x * math.cos(turn) + f * math.sin(turn)).normalized()
        side = (side - up * side.dot(up)).normalized()
        o = c + x * a + f * b + Z * .080
        n = side.cross(up).normalized()
        tubo(s, [o, o + up * .035, o + up * .066], [.022, .017, .008], n, U_STEEL, 7, .7)
        prism_(s, [o + up * .060 - side * .007, o + up * .060 + side * .007, o + up * .118 + side * .042, o + up * .092, o + up * .118 - side * .042], n, .007, U_STEEL, U_STEEL)


# ------------------------------------------------------------------ a mesa
def bench_top(g, q, tones, h, over=.0, jag=(0, 0), thick=.055):
    """Tampo de tabuas grossas lado a lado, cada uma de um tom."""
    n = len(tones)
    step = BENCH_D / n
    for k, uv in enumerate(tones):
        b, d = -BENCH_D / 2 + step * (k + .5), over * (.5 if k % 2 else -.3)
        plank_(g, q(-BENCH_W / 2 - min(d, 0), b, h - thick / 2), q(BENCH_W / 2 - max(d, 0), b, h - thick / 2), step - .004, thick - .002 * (k % 2), Z, uv, jag, 3 if jag[0] else 1, k + 3)


def bench_plain(m, c, f):
    """A: de marceneiro, com morsa, prateleira com madeira e as ferramentas em cima."""
    g, q, x = tex(m, "sucata"), frame_(c, f), Z.cross(f)
    bench_top(g, q, (Q_PINE, Q_PINE2, Q_PINE), BENCH_H)
    for a in (-1, 1):
        for b in (-1, 1): plank_(g, q(a * .46, b * .215, 0), q(a * .46, b * .215, BENCH_H - .058), .095, .095, f, Q_PLANK2)
        plank_(g, q(a * .46, -.165, .67), q(a * .46, .165, .67), .10, .055, x, Q_PLANK)
        plank_(g, q(a * .46, -.165, .20), q(a * .46, .165, .20), .07, .055, x, Q_PLANK)
    for b in (-1, 1): plank_(g, q(-.41, b * .222, .67), q(.41, b * .222, .67), .115, .045, f, Q_PLANK)
    for k, uv in enumerate((Q_WET, Q_PLANK, Q_WET)): plank_(g, q(-.52, -.105 + .105 * k, .252), q(.52, -.105 + .105 * k, .252), .098, .028, Z, uv)
    drift_bundle(m, q(-.02, 0, .345), f)
    vise(m, q(.36, .16, BENCH_H + .001), f, .82)
    hand_saw(m, q(-.44, -.12, BENCH_H + .017), (x * .97 + f * .24).normalized(), (f * .97 - x * .24).normalized(), .95)
    d = (x * .35 + f).normalized()
    hand_hammer(m, q(-.12, .16, BENCH_H + .036), d, Z.cross(d).normalized(), .85)


def bench_board(m, c, f):
    """B: com painel atras para pendurar as ferramentas e duas gavetas."""
    g, q, x = tex(m, "sucata"), frame_(c, f), Z.cross(f)
    bench_top(g, q, (Q_PLANK2, Q_PLANK, Q_PLANK2, Q_PLANK), BENCH_H)
    for a in (-1, 1):
        for b in (-1, 1): plank_(g, q(a * .475, b * .235, 0), q(a * .475, b * .235, BENCH_H - .058), .085, .085, f, Q_WET)
        plank_(g, q(a * .475, -.19, .665), q(a * .475, .19, .665), .145, .05, x, Q_PLANK)
        plank_(g, q(a * .505, -.263, BENCH_H - .06), q(a * .505, -.263, 1.44), .075, .060, f, Q_WET)      # montante do painel
    plank_(g, q(-.43, -.235, .665), q(.43, -.235, .665), .145, .045, f, Q_PLANK)
    cube_(g, q, -.43, .43, -.21, .215, .60, .738, Q_DARK)                                                  # miolo das gavetas
    for a in (-1, 1):
        plank_(g, q(a * .215 - .195, .225, .668), q(a * .215 + .195, .225, .668), .125, .030, f, Q_BLUE)
        tubo(tex(m, "ferraria"), [q(a * .215, .236, .668), q(a * .215, .252, .668), q(a * .215, .272, .668)], [.012, .013, .024], Z, U_GOLD, 8)
    for k, uv in enumerate((Q_PINE, Q_PINE2, Q_PINE, Q_PINE2)): plank_(g, q(-.465, -.268, .885 + .132 * k), q(.465, -.268, .885 + .132 * k), .127, .026, f, uv)
    plank_(g, q(-.56, -.262, 1.458), q(.56, -.262, 1.458), .095, .040, Z, Q_WET)
    peg = lambda a, z: tubo(tex(m, "ferraria"), [q(a, -.258, z), q(a, -.205, z + .006)], .008, Z, U_IRON, 6)
    for a, z in ((-.375, 1.245), (.13, 1.325), (.36, 1.30)): peg(a, z)
    hand_saw(m, q(-.355, -.222, 1.235), (x * .985 - Z * .17).normalized(), (Z * .985 + x * .17).normalized(), .92)
    hand_hammer(m, q(.13, -.215, 1.355), x, -Z, .95)
    rope_(g, [q(.36 + .070 * math.sin(math.tau * i / 14), -.226, 1.225 + .088 * math.cos(math.tau * i / 14)) for i in range(14)], .015, f, True)
    rope_(g, [q(.36 + .058 * math.sin(math.tau * i / 14), -.200, 1.232 + .078 * math.cos(math.tau * i / 14)) for i in range(14)], .014, f, True)
    vise(m, q(.36, .16, BENCH_H + .001), f, .78)


def bench_salvage(m, c, f):
    """C: de achados do mar: tampo de tabuas desiguais em cima de um barril e de um cavalete amarrado com corda."""
    g, q, x = tex(m, "sucata"), frame_(c, f), Z.cross(f)
    bench_top(g, q, (Q_PLANK, Q_BLUE, Q_PLANK2, Q_WET), BENCH_H, .05, (.028, .034))
    top = BENCH_H - .060
    turn = Matrix.Rotation(math.pi / 2, 3, f)
    grow = top / .54
    before = len(g.bm.verts)
    cask(m, V((0, 0, 0)), f)
    for v in g.bm.verts[:][before:]: v.co = q(-.265, 0, top / 2) + (turn @ v.co) * grow * .985
    for a in (.336, .424):
        s = 1 if a > .4 else -1
        lo, hi = q(a, -.255 * s, .0), q(a, .225 * s, top - .02)
        d = (hi - lo).normalized()
        tubo(g, [lo + d * .02, lo + d * (hi - lo).length * .5, hi], [.045, .042, .040], x, Q_BARK, 8)
    band_(g, q(.38, -.008, .375), x, Z, .102, .058, .017)
    band_(g, q(.38, .024, .395), x, Z, .100, .058, .016)
    plank_(g, q(.38, -.27, top - .03), q(.38, .27, top - .03), .25, .045, Z, Q_PLANK)
    rope_coil(m, q(.30, -.14, BENCH_H + .001), .085, 3, .016)
    hand_saw(m, q(-.44, -.13, BENCH_H + .017), (x * .985 + f * .17).normalized(), (f * .985 - x * .17).normalized(), .95)
    d = (x * .5 + f).normalized()
    hand_hammer(m, q(.06, .15, BENCH_H + .036), d, Z.cross(d).normalized(), .85)
    for a, bb, t in ((.27, .16, .4), (.33, .11, 1.1), (.40, .17, 2.6)): nail(m, q(a, bb, BENCH_H + .021), P(math.cos(t), math.sin(t), -.10).normalized(), .8)


OFICINA.update({
    "bancada": {k: d for k, d in (("A", bench_plain), ("B", bench_board), ("C", bench_salvage))},
    "materiais": {"A": lambda m, c, f: rope_coil(m, c), "B": lambda m, c, f: nail_pile(m, c), "C": bait_tub},
})
