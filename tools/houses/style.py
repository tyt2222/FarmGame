"""Passada de estilo (fazenda cozy): trepadeiras, flores, vasos, lampiao e outros enfeites.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


# ------------------------------------------------------------------ estilo: plantas e enfeites (fazenda cozy)
def along(path, step):
    """Pontos a cada step ao longo de path."""
    pts, left = [path[0]], 0.0
    for a, b in zip(path, path[1:]):
        d = (b - a).length
        t = step - left
        while t <= d:
            pts.append(a.lerp(b, t / d))
            t += step
        left = d - (t - step)
    return pts


def vine(o, rnd, path, leaves=.85, size=1.0):
    """Trepadeira: cipo fino com folhas em losango alternadas, viradas para fora em angulos sorteados."""
    o.tube(path, .009, 6, n=4)
    pts = along(path, .065)
    for i, q in enumerate(pts[1:], 1):
        if rnd.random() > leaves: continue
        d = (q - pts[i - 1]).normalized()
        side = d.cross(Z if abs(d.z) < .9 else X).normalized() * (1 if i % 2 else -1)
        out = (side * .8 + d * rnd.uniform(-.2, .5) + Z * rnd.uniform(-.6, .1)).normalized()
        up = (d.cross(out) + V((rnd.uniform(-.3, .3), rnd.uniform(-.3, .3), .4))).normalized()
        if abs(up.dot(out)) > .9: up = Z if abs(out.z) < .9 else X
        s = size * rnd.uniform(.8, 1.2)
        o.beam([q, q + out * .05 * s, q + out * .1 * s], [(.02 * s, .012), (.07 * s, .012), (.012 * s, .012)], 6, up=up)


def climb(o, rnd, base, top, r=.1, turns=1.6):
    """Trepadeira subindo enrolada num poste, de base ate top."""
    n = 18
    path = []
    for i in range(n + 1):
        t = i / n
        a = turns * 2 * math.pi * t + rnd.uniform(-.2, .2)
        path.append(base.lerp(top, t) + P(math.cos(a) * r, math.sin(a) * r, 0))
    vine(o, rnd, path)


def hang(o, rnd, start, length, sway=X):
    """Trepadeira caindo de start, balancando um pouco para o lado sway."""
    path = [start + Z * -length * t + sway * .04 * math.sin(t * 5 + rnd.random() * 3) for t in (i / 6 for i in range(7))]
    vine(o, rnd, path, leaves=.95, size=.9)


def flowers(o, rnd, c, spread, n, rows=(4, 0, 3, 5)):
    """Tufo de flores: talos verdes, folhas e flores redondas coloridas."""
    for k in range(n):
        b = c + P(rnd.uniform(-spread[0], spread[0]), rnd.uniform(-spread[1], spread[1]), 0)
        h = rnd.uniform(.12, .2)
        tip = b + P(rnd.uniform(-.03, .03), rnd.uniform(-.03, .03), h)
        o.tube([b, tip], .016, 6, n=4)
        o.tube([tip - Z * .03, tip, tip + Z * .03], [.04, .065, .035], rnd.choice(rows), n=6)
        o.tube([tip + Z * .029, tip + Z * .042], .025, 3, n=5)  # miolo
    for k in range(max(2, n // 2)):  # folhas em volta
        b = c + P(rnd.uniform(-spread[0], spread[0]), rnd.uniform(-spread[1], spread[1]), .02)
        a = rnd.uniform(0, 2 * math.pi)
        out = V((math.cos(a), math.sin(a), .5)).normalized()
        o.beam([b, b + out * .08, b + out * .16], [(.03, .016), (.1, .016), (.02, .016)], 6, up=Z.cross(out).cross(out).normalized() * -1)


def flower_box(o, rnd, mid, along_, n, half, z):
    """Floreira embaixo da janela: caixa de tabua, terra e flores caindo pela frente."""
    c = mid + n * .17 + Z * z
    o.beam([c - along_ * (half + .08), c + along_ * (half + .08)], (.2, .16), 3, up=Z)
    o.beam([c - along_ * (half + .06) + Z * .085, c + along_ * (half + .06) + Z * .085], (.16, .02), 2, up=Z)  # terra acima da borda
    for s in (-1, 1):  # maos-francesas
        b = mid + along_ * s * (half - .05)
        o.beam([b + n * .065 + Z * (z - .3), b + n * .2 + Z * (z - .085)], (.04, .04), 3, up=along_)
    k = max(2, int(half * 5))
    for i in range(k):  # as mesmas flores do gramado, em miniatura
        sprout(c + along_ * (half * .8 * (2 * i / (k - 1) - 1)) + Z * .097, "flores_%d" % rnd.randrange(5), rnd.uniform(.48, .56))
    for k in range(int(half * 3) + 1):  # folhas caindo pela frente
        b = c + along_ * rnd.uniform(-half, half) + n * .09 + Z * .07
        hang(o, rnd, b, rnd.uniform(.12, .3), along_)


PLANTS, SPECIES, SOIL = [], {}, []   # vasos e floreiras: (onde, especie, escala); as malhas vem do gramado (build_shore.meadow)


def sprout(c, kind, scale, out=Z):
    PLANTS.append((c.copy(), kind, scale, out))


def load_species():
    before = set(bpy.data.objects)
    S.meadow()
    for ob in set(bpy.data.objects) - before:
        if ob.name.startswith(("flores_", "folhagem", "muda_")):
            SPECIES[ob.name] = ob.data.copy()
        bpy.data.objects.remove(ob)


def potted(name):
    """Junta as plantas dos vasos numa peca so, com a textura da vegetacao."""
    if not PLANTS: return
    bm = bmesh.new()
    for k, (c, kind, scale, out) in enumerate(PLANTS):
        me = SPECIES[kind].copy()
        tall = max(.001, max(v.co.z for v in me.vertices))
        col = me.color_attributes["Col"].data
        for poly in me.polygons:   # no vaso a base fica presa: so o alto balanca
            for l in poly.loop_indices:
                z = me.vertices[me.loops[l].vertex_index].co.z
                col[l].color = (col[l].color[0], .7 * max(0, (z / tall - .3) / .7) ** 2, col[l].color[2], 1)
        for v in me.vertices:      # folha caida nao atravessa a terra
            v.co.z = max(v.co.z, 0)
        me.transform(Matrix.Translation(c) @ Z.rotation_difference(out).to_matrix().to_4x4() @ Matrix.Rotation(k * 2.4, 4, "Z") @ Matrix.Scale(scale, 4))
        if LEAN:
            for v in me.vertices:
                if v.co.z > 0: v.co.x += LEAN * v.co.z
        bm.from_mesh(me)
    out = bpy.data.meshes.new(name + "_plantas")
    bm.to_mesh(out)
    bm.free()
    out.materials.clear()
    out.materials.append(B.MAT)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(out.name, out))


def pot(o, rnd, c, h=.28, plant="flores"):
    """Vaso de barro com planta."""
    o.tube([c, c + Z * .04, c + Z * (h - .04), c + Z * h], [.1, .11, .15, .16], 4, n=10)
    o.tube([c + Z * (h - .02), c + Z * (h + .01)], [.165, .165], 4, n=10)
    o.tube([c + Z * (h - .03), c + Z * (h - .025)], [.14, .14], 2, n=10)  # terra
    SOIL.append(c + Z * (h + .006))
    if plant == "flores":
        sprout(c + Z * (h + .012), "flores_%d" % rnd.randrange(5), .55)
    else:  # folhagem grande
        sprout(c + Z * (h + .02), "folhagem", .45)


def lantern(o, top, drop=.25):
    """Lampiao de latao pendurado: corrente, tampa, vidro claro e base."""
    o.tube([top, top - Z * drop], .008, 2, n=4)
    c = top - Z * (drop + .14)
    o.tube([c + Z * .14, c + Z * .1, c + Z * .07], [.02, .07, .09], 3, n=8)
    o.tube([c - Z * .07, c + Z * .07], .065, 0, n=8)  # vidro com a luz
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        q = c + P(math.cos(a) * .072, math.sin(a) * .072, 0)
        o.tube([q - Z * .075, q + Z * .075], .011, 3, n=4)
    o.tube([c - Z * .1, c - Z * .07], [.08, .08], 3, n=8)


def dress(name, g, o, rnd):
    """A passada de estilo de cada palafita: trepadeiras nos esteios e caindo do telhado, floreira, vasos e lampiao."""
    tie = (lambda x: shed_z(x) - .21) if SHED else (lambda x: EAVE - .08)
    over = .4
    eave_x = W + over
    front = ROOF_Y[0] - .03
    if name == "marina":
        climb(o, rnd, P(-(W - .08), .12, .02), P(-(W - .08), .12, tie(-W) - .1))
        vine(o, rnd, [P(-(W - .08), .04, tie(-W) - .02), P(-.9, .04, tie(-W) - .1), P(-.5, .04, tie(-W) - .03)])
        for x in (-1.9, -1.7, -1.35):
            hang(o, rnd, P(x, .04, tie(x) - .08), rnd.uniform(.2, .45))
        flower_box(o, rnd, P(WIN_FRONT[0], Y0, 0), X, -Y, WIN_FRONT[1], WIN_FRONT[2] - .27)
        pot(o, rnd, P(1.6, Y0 - .22, 0))
        lantern(o, P(.75, .12, tie(.75) - .075))
    elif name == "jonah":
        for sx in (-1, 1):
            climb(o, rnd, P(sx * (W - .08), .12, .02), P(sx * (W - .08), .12, tie(0) - .1), turns=2.0)
        vine(o, rnd, [P(-(W - .08), .04, tie(0) - .03), P(-.3, .04, tie(0) - .12), P(.4, .04, tie(0) - .05), P(W - .08, .04, tie(0) - .02)])
        for x in (-1.3, -.6, .1, .7, 1.3):
            hang(o, rnd, P(x, .04, tie(0) - .1), rnd.uniform(.2, .6))
        flower_box(o, rnd, P(WIN_FRONT[0], Y0, 0), X, -Y, WIN_FRONT[1], WIN_FRONT[2] - .27)
        pot(o, rnd, P(-1.73, Y0 - .23, 0), plant="folhas")   # na ponta do banco, fora do caminho
        lantern(o, P(-1.2, .12, tie(0) - .075), .2)
    elif name == "barlow":
        for x, h, z0, z1 in WIN_FRONT:
            flower_box(o, rnd, P(x, Y0, 0), X, -Y, h, z0 - .27)
        for sx in (-1, 1):
            climb(o, rnd, P(sx * (W - .06), .06, .14), P(sx * (W - .06), .06, PORCH_Z[0] - .05), r=.11, turns=1.8)
        for x in (-2.2, -1.5, 1.6, 2.3):
            hang(o, rnd, P(x, -.2, PORCH_Z[0] + .05), rnd.uniform(.2, .45))
        lantern(o, P(.5, Y0 - .3, PORCH_Z[0] + (PORCH_Z[1] - PORCH_Z[0]) * (Y0 - .3 + .3) / (Y0 + .3) - .015), .12)  # no caibro
    else:  # rook: so o mar trouxe plantas; a trepadeira sobe o mastro da roldana e cai do casco
        climb(o, rnd, P(-FW - .12, .3, -.4), P(-FW - .12, .3, 1.7), r=.08, turns=2.2)
        climb(o, rnd, P(W - .08, .12, .02), P(W - .08, .12, tie(W) - .1), turns=1.4)
        pot(o, rnd, P(-1.84, 1.1, 0), plant="folhas")   # no canto, fora do caminho da escada
        lantern(o, P(.7, .12, tie(.7) - .075), .2)


def chain(o, path, row=2, step=.055):
    """Corrente de ferro: elos alternando o plano, ao longo de path."""
    pts, left = [path[0]], 0.0
    for a, b in zip(path, path[1:]):
        d = (b - a).length
        t = step - left
        while t <= d:
            pts.append(a.lerp(b, t / d))
            t += step
        left = d - (t - step)
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        d = (b - a).normalized()
        side = d.cross(Z if abs(d.z) < .9 else X).normalized()
        if i % 2:
            side = d.cross(side).normalized()
        c = (a + b) / 2
        o.tube([c + d * math.cos(k * math.pi / 4) * .042 + side * math.sin(k * math.pi / 4) * .022 for k in range(8)], .007, row, n=4, closed=True)


def crate(g, c, w=.55, d=.4, h=.3):
    """Caixote de ripas: as cabeceiras entram entre as laterais, o fundo por dentro."""
    g.beam([c + P(-w / 2 + .01, 0, .014), c + P(w / 2 - .01, 0, .014)], (d - .02, .024), 2, up=Z)
    for s in (-1, 1):
        g.beam([c + P(-w / 2 - .01, s * d / 2, h / 2), c + P(w / 2 + .01, s * d / 2, h / 2)], (h, .02), 3, up=Y)
        g.beam([c + P(s * w / 2, -d / 2 + .01, h / 2 - .003), c + P(s * w / 2, d / 2 - .01, h / 2 - .003)], (h - .006, .02), 3, up=X)
