"""O fundo do mar (fundo.png): cascos naufragados, corais, algas e pedras. O navio fica deitado em X, a proa para +X; origem na quilha,
no meio dele. Uma pessoa tem 1,45 m: por dentro do casco da para nadar."""
W_WOOD, W_WOOD2, W_DARK, W_MOSS = px(0, 0, 64, 16), px(0, 16, 64, 16), px(0, 32, 64, 16), px(0, 48, 64, 16)
W_IN, W_RUST, W_ROCK, W_ROCK2 = px(0, 64, 64, 16), px(0, 80, 64, 16), px(0, 96, 64, 32), px(64, 96, 64, 32)
W_PINK, W_ORANGE, W_VIOLET, W_CREAM = px(64, 0, 32, 32), px(96, 0, 32, 32), px(64, 32, 32, 32), px(96, 32, 32, 32)
W_KELP, W_GRASS = px(64, 64, 32, 32), px(96, 64, 32, 32)
SHIP, BEAM, BAYS, ROWS_ = 9.0, 1.70, 12, 7      # comprimento, meia largura, vaos entre cavernas e tabuas de cada lado


def hull_at(u, t, s, out=0.0):
    """Ponto do costado: u da popa a proa, t da quilha a borda, s o lado."""
    w = BEAM * (1 - max(0, (u - .45) / .55) ** 2.4 * .97) * (.76 + .24 * min(1, u / .3))
    low = 1.0 * max(0, (u - .70) / .30) ** 2 + .30 * max(0, (.16 - u) / .16) ** 2
    top = 2.15 + 1.5 * (u - .42) ** 2 + .25 * max(0, u - .7)
    a = math.pi / 2 * t
    p = V(((u - .5) * SHIP, s * w * math.sin(a) ** .72, low + (top - low) * (.25 * t + .75 * t ** 2.1)))
    return p + V((0, s * math.sin(a) * out, -math.cos(a) * out))


def strake(g, pts, uv, mid):
    """Uma tabua que acompanha o costado: pts = [(de baixo por fora, de cima por fora, de baixo por dentro, de cima por dentro)]."""
    for i, (p, q) in enumerate(zip(pts, pts[1:])):
        c = sum(p + q, V()) / 8
        for (a, b), (v0, v1) in (((0, 1), (0, 1)), ((2, 3), (0, 1)), ((0, 2), (0, .2)), ((1, 3), (.8, 1))):
            faces(g, [p[a], q[a], q[b], p[b]], [(0, 1, 2, 3)], [[uv(0, v0), uv(1, v0), uv(1, v1), uv(0, v1)]], c)
    for e, o in ((pts[0], pts[1]), (pts[-1], pts[-2])):
        faces(g, [e[0], e[1], e[3], e[2]], [(0, 1, 2, 3)], [[W_DARK(0, 0), W_DARK(.2, 0), W_DARK(.2, 1), W_DARK(0, 1)]], sum(o, V()) / 4)


def hull_(m, span, holes, rib_top=lambda i, s: 1.0, seed=3, deck=(), cabin=False, mast=None, arch=()):
    """Um pedaco do navio. span: vaos (de, ate); holes(i, j, s): falta esta tabua neste vao; rib_top: ate onde sobe cada caverna;
    deck: vaos com o piso de cima; arch: cavernas que ainda fecham por cima, ate o meio."""
    g, r = tex(m, "fundo"), random.Random(seed)
    i0, i1 = span
    at = lambda i: .015 + .97 * i / BAYS
    for s in (-1, 1):
        for j in range(ROWS_):
            i = i0
            while i < i1:
                if holes(i, j, s):
                    i += 1
                    continue
                k = i
                while k < i1 and not holes(k, j, s) and k - i < 4 + (j * 3 + i) % 3: k += 1
                a = at(i) + (.004 if i == i0 else r.uniform(-.020, .012) if holes(i - 1, j, s) else .002)
                b = at(k) - (.004 if k == i1 else r.uniform(-.020, .012) if holes(k, j, s) else .002)
                e, t0, t1 = .004 * ((i + j) % 2), (j + .03) / ROWS_, (j + .97) / ROWS_
                us = [a] + [at(n) for n in range(i + 1, k)] + [b]
                tone = W_MOSS if j < 2 or r.random() < .16 else (W_WOOD, W_WOOD2)[(i + j) % 2]
                strake(g, [(hull_at(u, t0, s, e + .06), hull_at(u, t1, s, e + .06), hull_at(u, t0, s, e), hull_at(u, t1, s, e)) for u in us], tone, None)
                i = k
    for i in range(i0, i1 + 1):                            # cavernas, por dentro
        if i in (0, BAYS): continue
        for s in (-1, 1):
            top = rib_top(i, s)
            n = max(3, round(9 * top))
            path = [hull_at(at(i), .05 + (top - .05) * k / n, s, -.075) for k in range(n + 1)]
            thick = [.080 - .022 * k / n for k in range(n + 1)]
            if i in arch:
                b, q = path[-1], path[-1].y
                path += [V((b.x, q * math.cos(a), b.z + 1.05 * math.sin(a))) for a in (.35, .75, 1.15, 1.45)]
                thick += [.075, .072, .068, .060]
            tubo(g, path, thick, X, (W_DARK, W_WOOD2)[i in arch], 6)
    n = (i1 - i0) * 2                                      # quilha, e a roda de proa se a ponta estiver neste pedaco
    keel = [hull_at(at(i0 + k / 2), 0, 1, .10) for k in range(n + 1)]
    if i1 == BAYS: keel += [hull_at(1.005, t, 1, 0) * 1.0 + V((.10, 0, 0)) for t in (.35, .7, 1.0, 1.12)]
    for p in keel: p.y = 0
    tubo(g, keel, .11, Y, W_MOSS, 6)
    if i0 == 0:                                            # popa fechada
        for j in range(ROWS_):
            t0, t1 = (j + .02) / ROWS_, (j + .98) / ROWS_
            a, b = hull_at(.012, t0, 1), hull_at(.012, t1, 1)
            if holes(0, j, 0): continue
            P_ = lambda y, z, x: V((a.x + x, y, z))
            strake(g, [tuple(P_(s * q.y, q.z, x) for x in (-.05, .02) for q in (a, b)) for s in (-1, 1)], (W_WOOD2, W_WOOD)[j % 2], None)
    for i in deck:                                         # piso de cima: tabuas de lado a lado sobre dois barrotes
        for k in range(3):
            u = at(i) + (k + .5) / 3 * .97 / BAYS
            p = hull_at(u, .80, 1, -.10)
            z = 1.52 + .004 * (k % 2)
            cut = r.choice((1, 1, 1, .55, .3))
            plank_(g, V((p.x, -p.y, z)), V((p.x, p.y * (2 * cut - 1), z)), .225, .06, Z, (W_WOOD, W_WOOD2)[(i + k) % 2], (0, .12 if cut < 1 else 0), 3 if cut < 1 else 1, i * 7 + k, W_DARK)
    if cabin:
        cx, w, d, z0, h = -2.35, .92, .85, 1.56, 1.35
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            plank_(g, V((cx + a * d, b * w, z0)), V((cx + a * d, b * w, z0 + h)), .15, .15, X, W_DARK, end=W_DARK)
        for k in range(5):
            z = z0 + .14 + k * .26
            for b in (-1, 1):
                if k in (2, 3) and b < 0: continue          # janela arrombada
                plank_(g, V((cx - d + .08, b * (w - .004 * (k % 2)), z)), V((cx + d - .08, b * (w - .004 * (k % 2)), z)), .245, .06, Y, (W_WOOD, W_WOOD2)[k % 2], end=W_DARK)
            plank_(g, V((cx - d + .004 * (k % 2), -w + .08, z)), V((cx - d + .004 * (k % 2), w - .08, z)), .245, .06, X, (W_WOOD2, W_WOOD)[k % 2], end=W_DARK)
        for k in range(8):
            x = cx - d - .10 + k * .27
            if k == 5: continue
            plank_(g, V((x, -w - .16, z0 + h + .06 + .004 * (k % 2))), V((x, w + .16 - (.5 if k == 4 else 0), z0 + h + .06 + .004 * (k % 2))), .255, .07, Z, (W_MOSS, W_WOOD, W_WOOD2)[k % 3], (0, .15 if k == 4 else 0), 3 if k == 4 else 1, k, W_DARK)
    if mast:
        x, tall, lean = mast
        top = V((x + lean, .10, 1.2 + tall))
        base = V((x, 0, .35))
        d = top - base
        tubo(g, [base, base + d * .5, base + d * .97, top], [.17, .155, .14, .02], Y, W_WOOD, 8)
        for q in (.40, .72): tubo(g, [base + d * (q - .025), base + d * (q + .025)], .178, Y, W_RUST, 8)


def tip_(m, draw, roll=0, pitch=0, yaw=0, move=(0, 0, 0)):
    """Desenha e depois tomba: roll em volta do comprimento, pitch a proa para baixo."""
    had = {k: set(g.bm.verts) for k, g in m.items()}
    draw()
    rot = Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(pitch), 4, "Y") @ Matrix.Rotation(math.radians(roll), 4, "X")
    for k, g in m.items():
        bmesh.ops.transform(g.bm, matrix=Matrix.Translation(V(move)) @ rot, verts=[v for v in g.bm.verts if v not in had.get(k, ())])


def wreck_split(m, c=None, f=None):
    """Partido ao meio: a proa de pe e a popa tombada, com as cavernas a mostra no rasgo."""
    ragged = lambda edge, way: (lambda i, j, s: (i - edge) * way > -((j * 5 + (s > 0) * 3) % 3) - .5 or (i * 7 + j * 3 + s) % 17 == 0)
    tip_(m, lambda: hull_(m, (6, 12), ragged(6, -1), lambda i, s: .95 if i > 7 else .72 + .14 * s, 3, deck=(9, 10)), 9, -9, 0, (1.05, 0, -.30))
    tip_(m, lambda: hull_(m, (0, 6), ragged(5, 1), lambda i, s: .95 if i < 5 else .72, 8, deck=(0, 1)), -30, 6, 20, (-1.0, .75, -.05))
    g = tex(m, "fundo")
    for k, (x, y, a) in enumerate(((.1, -1.7, .4), (.9, -2.3, 1.3), (-.7, 1.9, 2.0))):
        d = V((math.cos(a), math.sin(a), .10))
        plank_(g, V((x, y, .05)) - d * .7, V((x, y, .05)) + d * .7, .24, .06, Z, (W_WOOD, W_WOOD2, W_MOSS)[k], (.15, .1), 3, k, W_DARK)


def wreck_bones(m, c=None, f=None):
    """Quase so o esqueleto, deitado de lado: as cavernas em arco formam um corredor."""
    holes = lambda i, j, s: j > (2 if s < 0 else 3) + (i * 5 % 3) - (i in (5, 6)) * 2 or (i in (7, 8) and j > 0 and s < 0)
    tops = lambda i, s: 1.0 if i in (2, 3, 4, 5, 7, 8, 9) else (.62, .80)[i % 2]
    tip_(m, lambda: hull_(m, (0, 12), holes, tops, 5, arch=(2, 3, 4, 5, 7, 8, 9)), -13, 3, 0, (0, .2, -.30))
    tip_(m, lambda: tubo(tex(m, "fundo"), [V((-2.6, 0, .16)), V((0, 0, .17)), V((2.5, 0, .14)), V((2.6, 0, .14))], [.17, .16, .13, .02], Y, W_WOOD, 8), 0, 0, 14, (1.0, -2.35, 0))


def wreck_whole(m, c=None, f=None):
    """Quase inteiro, de proa para cima, com cabine, mastro quebrado e um rombo no costado por onde se entra."""
    holes = lambda i, j, s: s < 0 and (i, j) in {(6, 2), (6, 3), (6, 4), (7, 1), (7, 2), (7, 3), (7, 4), (7, 5), (8, 2), (8, 3), (8, 4), (5, 3)} or (i * 11 + j * 5 + s) % 29 == 0 or j == 6 and i in (4, 9)
    tip_(m, lambda: hull_(m, (0, 12), holes, lambda i, s: .96 if not (s < 0 and i in (7, 8)) else .24, 4, deck=(0, 1, 2, 3, 4, 8, 9, 10), cabin=True, mast=(.55, 2.2, .5)), 13, -7, 0, (0, 0, -.42))


# ------------------------------------------------------------------ corais, algas e pedras
def dome_(g, c, r, h, uv, seed=0, n=9, rough=.12):
    rnd_, rings = random.Random(seed), []
    wob = [1 + rnd_.uniform(-rough, rough) for _ in range(n)]
    for t in (0, .35, .7, .92): rings.append([c + V((math.cos(math.tau * k / n) * r * wob[k], math.sin(math.tau * k / n) * r * wob[k], 0)) * math.cos(t * math.pi / 2) + Z * h * math.sin(t * math.pi / 2) for k in range(n)])
    for i, (a, b) in enumerate(zip(rings, rings[1:])):
        for k in range(n):
            q, u0, u1 = (k + 1) % n, 1 - abs(1 - 2 * k / n), 1 - abs(1 - 2 * (k + 1) / n)
            faces(g, [a[k], a[q], b[q], b[k]], [(0, 1, 2, 3)], [[uv(u0, i / 4), uv(u1, i / 4), uv(u1, (i + 1) / 4), uv(u0, (i + 1) / 4)]], c)
    faces(g, rings[-1], [tuple(range(n))], [[uv(.5 + .3 * math.cos(math.tau * k / n), .85 + .14 * math.sin(math.tau * k / n)) for k in range(n)]], c)


def coral_tubes(g, c, s, uv, seed=0):
    r = random.Random(seed)
    for k in range(7):
        a, far = k * 2.4, .06 + .045 * k
        p = c + V((math.cos(a), math.sin(a), 0)) * far * s
        d = V((math.cos(a) * .25, math.sin(a) * .25, 1)) * s * (.62 - .055 * k + r.uniform(0, .1))
        ref = d.cross(V((math.cos(a), math.sin(a), 0))).normalized()
        tubo(g, [p, p + d * .5, p + d * .9, p + d, p + d * .93], [.055 * s, .065 * s, .085 * s, .080 * s, .045 * s], ref, uv, 8)


def coral_branch(g, c, s, uv, seed=0):
    """Galhos grossos num leque."""
    r = random.Random(seed)
    turn = r.uniform(0, 3)
    side, n = V((math.cos(turn), math.sin(turn), 0)), V((-math.sin(turn), math.cos(turn), 0))
    def grow(p, a, long, thick, left):
        q = p + (side * math.sin(a) + Z * math.cos(a)) * long
        tubo(g, [p, p.lerp(q, .5), q, q + (q - p) * .06], [thick, thick * .85, thick * .78, thick * .35], n, uv, 6)
        if left:
            for e in (-1, 1): grow(p.lerp(q, .92), a + e * r.uniform(.32, .60), long * r.uniform(.68, .85), thick * .76, left - 1)
    grow(c - Z * .05, r.uniform(-.1, .1), .30 * s, .062 * s, 3)


def kelp_(g, c, tall, seed=0):
    """Fitas largas que sobem ondulando."""
    r = random.Random(seed)
    for k in range(5):
        a = k * 1.9 + r.uniform(-.3, .3)
        d, h = V((math.cos(a), math.sin(a), 0)), tall * r.uniform(.6, 1)
        n, w = 8, .105
        mid = [c + d * (.10 + .13 * (q / n) ** 2 * tall * .5) + d.cross(Z) * .10 * math.sin(q * 1.1 + k) + Z * h * q / n for q in range(n + 1)]
        wide = d.cross(Z).lerp(d, .35 * math.sin(k)).normalized()
        for q in range(n):
            w0, w1 = (w * (.55 + .9 * math.sin(math.pi * min(1, (e / n) * .92 + .06))) * (1 if e < n else .12) for e in (q, q + 1))
            pts = [mid[q] - wide * w0, mid[q] + wide * w0, mid[q + 1] + wide * w1, mid[q + 1] - wide * w1]
            for e in (-1, 1):
                nrm = (pts[1] - pts[0]).cross(pts[3] - pts[0]).normalized() * e
                faces(g, [p + nrm * .006 for p in pts], [(0, 1, 2, 3)], [[W_KELP(0, q / n), W_KELP(1, q / n), W_KELP(1, (q + 1) / n), W_KELP(0, (q + 1) / n)]], sum(pts, V()) / 4 - nrm)


def rock_(g, c, r, h, seed=0): dome_(g, c - Z * .1, r, h, (W_ROCK, W_ROCK2)[seed % 2], seed, 8, .22)


WRECKS = {"A": wreck_split, "B": wreck_bones, "C": wreck_whole}
