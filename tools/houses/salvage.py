"""O que boia no mar e o gancho que puxa (sucata.png). As versoes entram na oficina; o jogo usa as de tools/build_salvage.py.
Gancho: origem no aro, onde amarra a corda, e as garras para baixo. O resto: origem na linha d'agua."""
Q_PLANK, Q_PLANK2, Q_WET, Q_BARK = px(0, 0, 64, 16), px(0, 16, 64, 16), px(0, 32, 64, 16), px(0, 48, 64, 24)
Q_PINE, Q_PINE2, Q_BLUE, Q_RED = px(64, 24, 64, 16), px(64, 40, 64, 16), px(64, 56, 64, 16), px(64, 72, 64, 16)
Q_RINGS, Q_CUT, Q_ROPE, Q_IRON, Q_RUST, Q_DARK = px(64, 0, 24, 24), px(88, 0, 40, 12), px(0, 72, 64, 12), px(0, 84, 64, 12), px(0, 96, 64, 12), px(88, 12, 16, 12)
Q_SHANK = px(0, 108, 64, 16)


def lash(uv): return lambda a, b: uv(b, a)      # tubo: a volta vai na altura do pedaco, o comprimento na largura


def plank_(g, a, b, w, h, up, uv, jag=(0, 0), k=1, seed=0, end=Q_CUT):
    """Tabua de a ate b. jag: quanto cada ponta esta lascada, em k tiras."""
    r = random.Random(seed)
    d = (b - a).normalized()
    s, L = d.cross(up).normalized(), (b - a).length
    up = s.cross(d).normalized()
    cut = [[(r.uniform(.45, 1) if i % 2 else r.uniform(0, .3)) * jag[e] for i in range(k + 1)] for e in (0, 1)]
    at = lambda e, i, z: (a + d * cut[0][i] if e == 0 else b - d * cut[1][i]) + s * w * (i / k - .5) + up * h * z
    mid, t = (a + b) / 2, lambda e, i: (.02 + .96 * cut[0][i] / L) if e == 0 else (.98 - .96 * cut[1][i] / L)
    for i in range(k):
        for z in (-.5, .5):
            faces(g, [at(0, i, z), at(1, i, z), at(1, i + 1, z), at(0, i + 1, z)], [(0, 1, 2, 3)], [[uv(t(0, i), i / k), uv(t(1, i), i / k), uv(t(1, i + 1), (i + 1) / k), uv(t(0, i + 1), (i + 1) / k)]], at(0, i, z) - up * z * 9)
        for e in (0, 1):
            faces(g, [at(e, i, -.5), at(e, i + 1, -.5), at(e, i + 1, .5), at(e, i, .5)], [(0, 1, 2, 3)], [[end(i / k, 0), end((i + 1) / k, 0), end((i + 1) / k, 1), end(i / k, 1)]], mid)
    for i in (0, k):
        faces(g, [at(0, i, -.5), at(1, i, -.5), at(1, i, .5), at(0, i, .5)], [(0, 1, 2, 3)], [[uv(.02, .02), uv(.98, .02), uv(.98, .22), uv(.02, .22)]], mid)


def rope_(g, path, r, ref, closed=False, n=7): tubo(g, path, r, ref, Q_ROPE, n, closed=closed)


def band_(g, c, u, v, a, b, r):
    """Volta de corda em torno de uma pilha: retangulo de cantos cortados."""
    k = .72
    pts = [c + u * x * a + v * y * b for x, y in ((1, k), (k, 1), (-k, 1), (-1, k), (-1, -k), (-k, -1), (k, -1), (1, -k))]
    rope_(g, pts, r, u.cross(v), True)


# ------------------------------------------------------------------ madeira
def drift_plank(m, c, f):
    """Tabuas quebradas, uma por cima da outra."""
    g, x = tex(m, "sucata"), Z.cross(f)
    plank_(g, c - x * .46, c + x * .46, .20, .055, Z, Q_PLANK, (.10, .14), 5, 4)
    d = (x + f * .34).normalized()
    plank_(g, c - d * .30 + Z * .052 + f * .01, c + d * .33 + Z * .052 + f * .01, .14, .045, Z, Q_WET, (.09, .03), 4, 9)


def drift_log(m, c, f):
    """Tora de pontas serradas, com um toco de galho."""
    g, x = tex(m, "sucata"), Z.cross(f)
    prof = [(-.44, .092), (-.415, .108), (-.20, .112), (.05, .104), (.28, .110), (.415, .102), (.44, .088)]
    ring = lambda a, r, n=10: [c + x * a + f * (.014 * math.sin(a * 5)) + (f * math.cos(2 * math.pi * (i + .5) / n) + Z * math.sin(2 * math.pi * (i + .5) / n)) * r for i in range(n)]
    round_ = lambda p, o: 1 - abs(1 - 2 * ((math.atan2(o.z, o.dot(f)) / (2 * math.pi)) % 1))
    face_ = lambda p, o: Q_RINGS(.5 + (p - c).dot(f) / .23, .5 + (p - c).z / .23)
    stuffed(g, [ring(a, r) for a, r in prof], lambda p, o: Q_BARK(.5 + (p - c).dot(x) / .92, round_(p, p - c - x * (p - c).dot(x))), (face_, face_))
    d = (Z * .8 + x * .5 + f * .25).normalized()
    tubo(g, [c + x * .10 + d * t for t in (.06, .15, .185)], [.036, .031, .026], d.cross(f).normalized(), Q_BARK, 7)


def drift_bundle(m, c, f):
    """Feixe de tabuas amarrado com corda."""
    g, x = tex(m, "sucata"), Z.cross(f)
    for k, (b, z, a0, a1, t) in enumerate(((-.085, -.032, -.44, .42, Q_PLANK), (.085, -.030, -.41, .45, Q_WET), (-.080, .028, -.40, .44, Q_PINE), (.088, .030, -.45, .40, Q_PLANK2), (.004, .086, -.38, .37, Q_PLANK))):
        plank_(g, c + x * a0 + f * b + Z * z, c + x * a1 + f * b + Z * z, .160, .054, Z, t, (.012, .012), 1, k)
    for a in (-.24, .23):
        pts = [c + x * a + f * b + Z * z for b, z in ((.176, -.052), (.176, .048), (.092, .118), (-.092, .118), (-.176, .048), (-.176, -.052), (-.150, -.070), (.150, -.070))]
        rope_(g, pts, .017, x, True)
    k = c + x * .23 + Z * .128
    for s in (-1, 1): rope_(g, [k, k + x * s * .035 + f * .035 + Z * .022, k + x * s * .070 + f * .07 - Z * .006], [.017, .015, .012], (x * s * .7 - f * .7).normalized())


# ------------------------------------------------------------------ caixas
def crate_(g, c, f, tones, frame, half=.23, brace=True, lid=True):
    x = Z.cross(f)
    H = half
    for u, v in ((x, f), (f, x), (Z, x)):                    # miolo escuro, para nao se ver o outro lado pelas juntas
        n = u.cross(v).normalized()
        for s in (-1, 1): faces(g, [c + n * s * (H - .032) + u * i * (H - .032) + v * j * (H - .032) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [(0, 1, 2, 3)], [[Q_DARK(0, 0), Q_DARK(1, 0), Q_DARK(1, 1), Q_DARK(0, 1)]], c)
    step, over = 2 * (H - .012) / 4, 2 * (H + .004) / 4
    for i, n in enumerate((f, x, -f, -x)):
        s = Z.cross(n)
        out = H - .016 + .0015 * (i % 2)
        for k in range(4):
            z = -H + .012 + step * (k + .5)
            plank_(g, c + n * out - s * (H - .03) + Z * z, c + n * out + s * (H - .03) + Z * z, step - .010, .026, n, tones[(k + i) % len(tones)], seed=k)
        q = c + n * (H - .006) + s * (H - .006)                  # montante da quina
        plank_(g, q - Z * (H + .008), q + Z * (H + .008), .076, .076, n, frame)
        if brace:
            t = 1 if i % 2 else -1
            plank_(g, c + n * (out + .018) - s * t * (H - .045) - Z * (H - .05), c + n * (out + .018) + s * t * (H - .045) + Z * (H - .05), .058, .022, n, frame)
    for s in (-1, 1):
        for k in range(4):
            b = -H - .004 + over * (k + .5)
            plank_(g, c + Z * s * (H - .004) + f * b - x * (H + .004), c + Z * s * (H - .004) + f * b + x * (H + .004), over - .010, .025, Z * s, tones[(k + 1) % len(tones)], seed=k)
    if lid:
        for e in (-1, 1): plank_(g, c + Z * (H + .0245) + x * e * (H - .016) - f * (H + .040), c + Z * (H + .0245) + x * e * (H - .016) + f * (H + .040), .070, .030, Z, frame)


def crate_plain(m, c, f): crate_(tex(m, "sucata"), c, f, (Q_PINE, Q_PINE2), Q_PLANK2)


def crate_blue(m, c, f):
    """Caixote pintado, com alca de corda dos lados."""
    g, x = tex(m, "sucata"), Z.cross(f)
    crate_(g, c, f, (Q_PINE, Q_BLUE, Q_PINE2, Q_BLUE), Q_PINE2, brace=False)
    for s in (-1, 1):
        p = c + x * s * .245 + Z * .08
        rope_(g, [p + f * a + x * s * b + Z * z for a, b, z in ((-.10, 0, .02), (-.085, .035, -.02), (-.035, .050, -.055), (.035, .050, -.055), (.085, .035, -.02), (.10, 0, .02))], .017, (Z * .55 + x * s * .75).normalized())


def cask(m, c, f):
    """Barrilzinho deitado, com aros de ferro."""
    g, x = tex(m, "sucata"), Z.cross(f)
    n, H = 12, .27
    rad = lambda a: .205 - .055 * (a / H) ** 2
    cut = [-H, -.18, -.06, .06, .18, H]
    ring = lambda a, r: [c + x * a + (f * math.cos(2 * math.pi * (i + .5) / n) + Z * math.sin(2 * math.pi * (i + .5) / n)) * r for i in range(n)]
    for a0, a1 in zip(cut, cut[1:]):
        p, q = ring(a0, rad(a0)), ring(a1, rad(a1))
        for i in range(n):
            j, t = (i + 1) % n, (Q_PINE, Q_PLANK, Q_PINE2)[i % 3]
            faces(g, [p[i], p[j], q[j], q[i]], [(0, 1, 2, 3)], [[t(.5 + a0 / .56, .05), t(.5 + a0 / .56, .95), t(.5 + a1 / .56, .95), t(.5 + a1 / .56, .05)]], c + x * (a0 + a1) / 2)
    for s in (-1, 1):
        faces(g, ring(s * (H - .016), rad(H) - .002), [tuple(range(n))], [[Q_RINGS(.5 + .48 * math.cos(2 * math.pi * i / n), .5 + .48 * math.sin(2 * math.pi * i / n)) for i in range(n)]], c)
        inner, edge = ring(s * (H - .016), rad(H) - .022), ring(s * H, rad(H) - .020)
        out = ring(s * H, rad(H))
        for i in range(n):
            j = (i + 1) % n
            faces(g, [out[i], out[j], edge[j], edge[i]], [(0, 1, 2, 3)], [[Q_CUT(0, 0), Q_CUT(.3, 0), Q_CUT(.3, 1), Q_CUT(0, 1)]], c)
            faces(g, [edge[i], edge[j], inner[j], inner[i]], [(0, 1, 2, 3)], [[Q_PLANK2(0, .1), Q_PLANK2(.2, .1), Q_PLANK2(.2, .5), Q_PLANK2(0, .5)]], (edge[i] + edge[j]) / 2 * 2 - c - x * s * H)
        for a in (.215, .085):
            lo, hi = a - .020, a + .020
            hoop_ = [ring(s * lo, rad(lo) - .002), ring(s * lo, rad(lo) + .010), ring(s * hi, rad(hi) + .010), ring(s * hi, rad(hi) - .002)]
            for u, v, b in zip(hoop_, hoop_[1:], (0, .3, .8)):
                for i in range(n):
                    j = (i + 1) % n
                    faces(g, [u[i], u[j], v[j], v[i]], [(0, 1, 2, 3)], [[Q_RUST(i / n, b), Q_RUST((i + 1) / n, b), Q_RUST((i + 1) / n, b + .2), Q_RUST(i / n, b + .2)]], c + x * s * a + ((u[i] + v[j]) / 2 - c - x * s * a) * (.5 if b == .3 else .999))


# ------------------------------------------------------------------ ganchos
def ring_(g, c, r, t, n, uv=Q_IRON):
    u = n.cross(Z) if abs(n.z) < .8 else X
    u = u.normalized(); v = n.cross(u)
    tubo(g, [c + (u * math.cos(2 * math.pi * k / 12) + v * math.sin(2 * math.pi * k / 12)) * r for k in range(12)], t, n, uv, 7, closed=True)


def claw(g, c, d, z, reach, rise, r, uv=Q_IRON):
    """Garra que sai da haste, faz a curva por baixo e sobe afinando ate a ponta."""
    path = [c + d * reach * (1 - math.cos(t)) * .5 * 1.0 + Z * (z - rise * .42 * math.sin(t)) for t in (math.pi * k / 7 for k in range(8))]
    path += [c + d * reach * 1.05 + Z * (z + rise * .32), c + d * reach * 1.16 + Z * (z + rise * .62)]
    radii = [r, r, r * 1.05, r * 1.05, r * 1.05, r, r, r * .95, r * .75, r * .12]
    tubo(g, path, radii, d.cross(Z).normalized(), uv, 7)


def tail_rope(g, c):
    """Volta da corda no aro e o no; a corda de verdade e desenhada pelo jogo."""
    rope_(g, [c + Z * h + X * a for a, h in ((0, .055), (.018, .035), (.020, .006), (0, -.012), (-.020, .006), (-.018, .035))], .0085, Y, True)
    tubo(g, [c + Z * h for h in (.040, .052, .072, .084)], [.012, .019, .019, .012], Y, Q_ROPE, 8)


def grapnel(m, c, f):
    """Fateixa de ferro, quatro garras."""
    g, x = tex(m, "sucata"), Z.cross(f)
    ring_(g, c - Z * .018, .024, .0075, f)
    tubo(g, [c - Z * h for h in (.040, .052, .15, .245, .268)], [.012, .017, .016, .021, .017], f, Q_IRON, 8)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        claw(g, c, x * math.cos(a) + f * math.sin(a), -.235, .125, .13, .0145)
    tail_rope(g, c)


def wood_grapnel(m, c, f):
    """Haste de madeira com cintas de ferro e tres garras largas."""
    g, x = tex(m, "sucata"), Z.cross(f)
    ring_(g, c - Z * .018, .024, .0075, f)
    tubo(g, [c - Z * h for h in (.036, .046, .10, .20, .262, .272)], [.020, .030, .033, .036, .034, .024], f, Q_SHANK, 10)
    for h in (.064, .222): tubo(g, [c - Z * (h + k) for k in (-.014, -.012, .012, .014)], [.032, .0405, .0415, .034], f, Q_RUST, 10)
    rope_(g, [c - Z * (.112 + .0135 * k / 8) + (x * math.cos(k * math.pi / 4) + f * math.sin(k * math.pi / 4)) * .037 for k in range(33)], .0085, Z, n=6)
    for k in range(3):
        a = math.pi / 2 + k * math.tau / 3
        claw(g, c, x * math.cos(a) + f * math.sin(a), -.222, .150, .15, .0165, Q_RUST)
    tail_rope(g, c)


def boat_hook(m, c, f):
    """Um gancho so, grande, com cabo de madeira pintado."""
    g, x = tex(m, "sucata"), Z.cross(f)
    ring_(g, c - Z * .018, .024, .0075, f)
    tubo(g, [c - Z * h for h in (.036, .046, .10, .135, .145)], [.018, .029, .033, .030, .020], f, Q_RED, 10)
    path = [c - Z * .14, c - Z * .185] + [c + x * (.062 - .062 * math.cos(t)) - Z * (.20 + .070 * math.sin(t)) for t in (math.pi * k / 8 for k in range(1, 9))] + [c + x * .130 - Z * .165, c + x * .146 - Z * .125]
    tubo(g, path, [.016, .0165] + [.0185, .020, .021, .021, .0205, .020, .019, .018] + [.013, .002], f, Q_IRON, 8)
    tail_rope(g, c)


UP_ = .345
OFICINA.update({
    "gancho": {k: lambda m, c, f, d=d: turned_(m, lambda: d(m, c + Z * UP_, f), 28) for k, d in (("A", grapnel), ("B", wood_grapnel), ("C", boat_hook))},
    "madeira": {k: lambda m, c, f, d=d, z=z: turned_(m, lambda: d(m, c + Z * z, f), 30) for k, d, z in (("A", drift_plank, .03), ("B", drift_log, .115), ("C", drift_bundle, .09))},
    "caixa": {k: lambda m, c, f, d=d, z=z: turned_(m, lambda: d(m, c + Z * z, f), 30) for k, d, z in (("A", crate_plain, .25), ("B", crate_blue, .25), ("C", cask, .218))},
})
