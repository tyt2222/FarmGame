"""Gera game/assets/shore.glb: enfeites da praia e do raso.
Uso: blender -b --factory-startup -P tools/build_shore.py

Altura 0 = nivel medio da agua; o que fica abaixo enterra no fundo. Cor de vertice: R sombra de contato,
G 0 = craca, B quina gasta que pega luz. Musgo e faixa molhada sao do shore.gdshader.
"""
import math, os, random, sys
import bpy, bmesh
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B

def life_ring(body, stripe, c, n, r, thick, rows=(0, 4)):
    """Boia salva-vidas: a rosca inteira e quatro faixas mais grossas que a abracam. n: para onde olha o furo."""
    body.hoop(c, n, r, thick, rows[0])
    for k in range(4):
        t = math.pi / 4 + k * math.pi / 2
        stripe.hoop(c, n, r, thick * 1.12, rows[1], t - .21, t + .21, m=60)


class Mesh(B.Mesh):
    """Como a do barco, mas tubos grossos repetem a fileira em volta (ida e volta, sem emenda) para o pixel nao esticar."""
    def tube(self, path, radii, row, n=6, closed=False, span=1, **kw):
        big = 2 * math.pi * (max(radii) if isinstance(radii, list) else radii)
        if closed or big < .34 and span == 1:
            return super().tube(path, radii, row, n=n, closed=closed, **kw)
        reps = max(2, 2 * round(big / (.19 * span) / 2))
        n = reps * max(1, round(n / reps))
        rings = []
        for i, p in enumerate(path):
            d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            x = d.cross(V((0, 0, 1)) if abs(d.z) < .8 else V((1, 0, 0))).normalized()
            y = d.cross(x)
            q = radii[i] if isinstance(radii, list) else radii
            rings.append([p + (x * math.cos(2 * math.pi * k / n) + y * math.sin(2 * math.pi * k / n)) * q for k in range(n)])
        u0 = random.random()
        tv = lambda f: 1 - (row + span * (.03 + .94 * f)) / 8
        faces, uvs, u = [], [], u0
        fold = lambda i: 1 - abs(i * reps / n % 2 - 1)  # vai e volta na fileira; as dobras caem sempre num vertice
        for j in range(len(rings) - 1):
            w = u + (path[j + 1] - path[j]).length / B.TILE
            for i in range(n):
                k = (i + 1) % n
                faces.append((j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i))
                uvs.append(((u, tv(fold(i))), (u, tv(fold(i + 1))), (w, tv(fold(i + 1))), (w, tv(fold(i)))))
            u = w
        for j in (0, len(rings) - 1):
            faces.append(tuple(j * n + i for i in range(n)))
            q = (radii[j] if isinstance(radii, list) else radii) / B.TILE
            uvs.append(tuple((u0 + q * math.cos(2 * math.pi * i / n), tv(.5 + min(.45, q * 8 / span) * math.sin(2 * math.pi * i / n))) for i in range(n)))
        self.solid([p for ring in rings for p in ring], faces, uvs)


def painted(ob):
    """Luz pintada: o que olha para baixo escurece um pouco, como nas roupas."""
    me = ob.data
    col = me.color_attributes["Col"].data
    for p in me.polygons:
        for l in p.loop_indices:
            a = col[l].color[0] * (.86 + .14 * p.normal.z)
            col[l].color = (a, a, a, 1)
    return ob


# pedra -> blocos (centro, raio x/y/z) e quantos grupos de craca
ROCKS = {
    "pedra_p1": ([((0, 0, -.06), (.30, .24, .30))], 2),
    "pedra_p2": ([((0, 0, -.08), (.22, .27, .26)), ((.22, -.10, -.14), (.15, .14, .19))], 2),
    "pedra_m1": ([((0, 0, -.10), (.56, .46, .68)), ((.46, .18, -.18), (.30, .32, .42))], 4),
    "pedra_m2": ([((0, 0, -.16), (.68, .50, .56)), ((-.48, -.16, -.22), (.30, .28, .36))], 4),
    "pedra_g1": ([((0, 0, -.10), (.80, .72, 1.42)), ((.70, .22, -.20), (.50, .52, .88)), ((-.52, -.50, -.25), (.46, .40, .60))], 7),
    "pedra_g2": ([((0, 0, -.15), (1.10, .72, 1.02)), ((-.80, .20, -.20), (.56, .56, .72)), ((.74, -.46, -.25), (.42, .38, .56))], 7),
}
DEEP = {"p": .75, "m": 1.15, "g": 1.7}  # ate onde desce


def block(center, size, deep, rnd):
    """Pedra lascada: bloco cortado por planos, com as quinas chanfradas. Devolve a malha e as faces de quina."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.4)
    cuts = [V((rnd.uniform(-.25, .25), rnd.uniform(-.25, .25), 1)).normalized()]
    for i in range(7):  # lados
        a = 2 * math.pi * (i + rnd.uniform(-.28, .28)) / 7
        cuts.append(V((math.cos(a), math.sin(a), rnd.uniform(-.05, .30))).normalized())
    for i in range(4):  # ombros
        a = 2 * math.pi * (i + rnd.uniform(-.3, .3)) / 4 + .4
        cuts.append(V((math.cos(a), math.sin(a), rnd.uniform(.75, 1.15))).normalized())
    for n in cuts:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        cut = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=n * rnd.uniform(.80, .98), plane_no=n, clear_outer=True)
        bmesh.ops.contextual_create(bm, geom=[e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)])
    pts = [v.co.copy() for v in bm.verts]
    bm.free()
    bm = bmesh.new()
    for p in pts: bm.verts.new(p)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.12)
    hull = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    bmesh.ops.delete(bm, geom=[g for g in hull["geom_interior"] + hull["geom_unused"] if isinstance(g, bmesh.types.BMVert)], context="VERTS")
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(9), verts=bm.verts[:], edges=bm.edges[:])
    for v in bm.verts:  # tamanho final; a metade de baixo abre ate enterrar no fundo
        z = v.co.z * size[2] if v.co.z > 0 else v.co.z * deep
        grow = 1 + .50 * min(1, max(0, -v.co.z))
        v.co = V((v.co.x * size[0] * grow, v.co.y * size[1] * grow, z)) + V(center)
    made = bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.055 * min(size) ** .5, segments=1, affect="EDGES", clamp_overlap=True)
    bm.normal_update()
    return bm, set(made["faces"])


def add(g, src, edge):
    """Junta na malha final com UV de caixa: cada face usa o eixo para onde mais aponta."""
    kind = g.bm.faces.layers.int.get("kind") or g.bm.faces.layers.int.new("kind")
    vs = {v: g.bm.verts.new(v.co) for v in src.verts}
    for f in src.faces:
        if max(v.co.z for v in f.verts) < -.9 and f.normal.z < -.5: continue  # fundo, nunca visto
        n = g.bm.faces.new([vs[v] for v in f.verts])
        n[kind] = 2 if f in edge else 0
        a = max(range(3), key=lambda i: abs(f.normal[i]) * (1.15 if i == 2 else 1))
        for l in n.loops:
            c = l.vert.co
            l[g.uv].uv = V(((c.y, c.x, c.x)[a], (c.z, c.z, c.y)[a])) / B.TILE


def barnacles(g, trees, groups, rnd, at=V((0, 0, 0)), few=(4, 7), low=-.06):
    """Cracas: cones truncados com a boca funda, em grupos na linha d'agua."""
    kind = g.bm.faces.layers.int.get("kind") or g.bm.faces.layers.int.new("kind")
    for _ in range(groups):
        a, z0 = rnd.uniform(0, 2 * math.pi), rnd.uniform(low, low + .20)
        for _ in range(rnd.randint(*few)):
            b, z = a + rnd.uniform(-.28, .28), z0 + rnd.uniform(-.08, .08)
            o = at + V((math.cos(b) * 4, math.sin(b) * 4, z))
            hits = [h for h in (t.ray_cast(o, -V((math.cos(b), math.sin(b), 0))) for t in trees) if h[0] is not None]
            if not hits: continue
            p, n = min(hits, key=lambda h: h[3])[:2]
            x = n.orthogonal().normalized(); y = n.cross(x)
            r, h = rnd.uniform(.020, .036), rnd.uniform(.020, .034)
            ring = lambda q, up: [g.bm.verts.new(p + n * up + (x * math.cos(2 * math.pi * k / 6) + y * math.sin(2 * math.pi * k / 6)) * q) for k in range(6)]
            base, top, hole = ring(r, -.006), ring(r * .55, h), ring(r * .30, h * .45)
            faces = []
            for lo, hi, shade in ((base, top, 1), (top, hole, 3)):
                faces += [(g.bm.faces.new((lo[k], lo[(k + 1) % 6], hi[(k + 1) % 6], hi[k])), shade, k) for k in range(6)]
            faces.append((g.bm.faces.new(hole), 3, 0))
            for f, shade, k in faces:
                f[kind] = shade
                for l in f.loops: l[g.uv].uv = (k / 6, 0)


def rock(name, blocks, groups, seed):
    rnd = random.Random(seed)
    g = Mesh()
    trees = []
    for i, (c, size) in enumerate(blocks):
        bm, edge = block(c, size, DEEP[name[6]], rnd)
        add(g, bm, edge)
        trees.append(B.BVHTree.FromBMesh(bm))
        bm.free()
    barnacles(g, trees, groups, rnd)
    return mark(B.finish(g, name))


def mark(ob):
    """Passa o tipo de cada face para a cor de vertice (ver o topo do arquivo)."""
    me = ob.data
    kinds, col = me.attributes["kind"].data if "kind" in me.attributes else None, me.color_attributes["Col"].data
    for p in me.polygons:
        k = kinds[p.index].value if kinds else 0
        for l in p.loop_indices:
            a = col[l].color[0] * (.45 if k == 3 else 1)
            col[l].color = (a, 0 if k in (1, 3) else 1, 1 if k == 2 else 0, 1)
    return ob


# ---------------------------------------------------------------- pier. Origem na beira da agua, mar em -Y. Ver PIER em shore.gd
DECK, WIDE, END, HEAD = .52, 1.15, 10.6, (-3.1, 7.55)     # ponta: ate onde vai para o lado e onde comeca
POSTS = [(x, z) for z in (-.8, 1.2, 3.2, 5.2, 7.4) for x in (-.98, .98)] + [(.98, 9.0), (-2.90, 7.72), (-2.90, 10.36), (-.96, 10.36), (.94, 10.36)]
LAMP = 14  # o ultimo e o mourao do lampiao


def pier():
    rnd = random.Random(8)
    random.seed(8)
    j = lambda k: rnd.uniform(-k, k)
    P = lambda x, z, h: V((x, -z, h))
    g, piles = Mesh(), Mesh()

    def board(x0, x1, z, w, h0, row, tilt=0.0):
        g.beam([P(x0, z + j(.008), h0 - tilt), P(x1, z + j(.008), h0 + tilt)], (w, .064), row)

    # rampa, passarela e ponta em L: tabuas atravessadas, cada uma com um tom e um comprimento
    z = -3.3
    while z < END - .05:
        w = min(rnd.uniform(.21, .29), END - z) if z < END - .30 else END - z
        mid = z + w / 2
        h = DECK - .032 - .40 * max(0, (-1.0 - mid) / 2.3) + j(.005)
        left = HEAD[0] if mid > HEAD[1] else -WIDE
        board(left + j(.03), WIDE + j(.03), mid, w - .016, h, rnd.choice((0, 1, 2, 4, 5, 0, 2)), j(.004))
        z += w
    for x in (-.86, 0, .86):  # longarinas
        g.beam([P(x, -3.3, DECK - .54), P(x, -1.0, DECK - .14), P(x, END - .1, DECK - .14)], (.13, .15), 3)
    g.beam([P(-2.90, HEAD[1] + .05, DECK - .14), P(-2.90, END - .1, DECK - .14)], (.13, .15), 3)
    for q in (-.8, 1.2, 3.2, 5.2, 7.72, 9.0, 10.36):  # travessas nos mouroes
        g.beam([P(-3.02 if q > 7.5 else -1.10, q + .15, DECK - .28), P(1.10, q + .15, DECK - .28)], (.11, .14), 6)
    for q in (3.2, 7.4):  # escoras em X
        g.beam([P(-.96, q - .13, -.60), P(.96, q - .13, .26)], (.055, .105), 1)
        g.beam([P(.96, q - .19, -.60), P(-.96, q - .19, .26)], (.055, .105), 4)

    tops = []
    for i, (x, q) in enumerate(POSTS):
        up = 2.15 if i == LAMP else .56 + j(.06)
        r = rnd.uniform(.112, .128)
        lean = V((j(.03), j(.03), 0))
        top = P(x, q, DECK + up)
        piles.tube([P(x, q, -2.5) - lean, P(x, q, 0), top - V((0, 0, .03)), top], [r * 1.12, r * 1.04, r * .96, r * .74], (3, 6, 1)[i % 3], n=7)
        tops.append(top)
    trees = [B.BVHTree.FromBMesh(piles.bm)]
    for x, q in POSTS:
        barnacles(piles, trees, 1, rnd, at=P(x, q, 0), few=(3, 5), low=-.08)

    # cordas: volta nos mouroes e guarda-corpo frouxo do lado oposto ao do barco
    up = V((0, 0, 1))
    for i in (0, 2, 4, 6, 8, 11, 12):
        g.coil(tops[i] - up * .16, up, .134, .023, 2, .046, n=8)
    for i in (5, 13):
        g.coil(tops[i] - up * .24, up, .136, .024, 4, .048, n=8)
    for a, b in ((0, 2), (2, 4), (4, 6), (6, 8), (8, 11), (11, 12)):
        p, q = tops[a] - up * .16, tops[b] - up * .16
        g.tube([p.lerp(q, k / 6) - up * .22 * 4 * (k / 6) * (1 - k / 6) for k in range(7)], .023, 7, n=5, stretch=2)
    c = P(-2.25, 8.35, DECK + .020)  # rolo de corda no chao
    for r, h in ((.25, 0), (.20, .004), (.15, .004), (.225, .040), (.175, .042), (.205, .080)):
        g.tube([c + V((math.cos(a) * r, math.sin(a) * r, h)) for a in [2 * math.pi * k / 10 for k in range(10)]], .023, 7, n=5, closed=True, stretch=2)

    # braco do lampiao, com a mao-francesa
    t = tops[LAMP]
    g.beam([t + V((.14, 0, -.16)), t + V((-.66, 0, -.11))], (.085, .085), 3)
    g.beam([t + V((-.02, 0, -.58)), t + V((-.42, 0, -.16))], (.065, .065), 1)
    mark(B.finish(g, "pier", (piles,)))
    mark(B.finish(piles, "pier_estacas", (g,)))
    return t + V((-.56, 0, -.15))


def lantern(at):
    """Origem no gancho. Fileiras de fishing.png: 2 ferro, 7 cobre."""
    g, glass = Mesh(), Mesh()
    p = lambda h: V((0, 0, h))
    g.tube([p(.03), p(-.10)], .010, 2, n=5)
    g.tube([p(-.09), p(-.115), p(-.17), p(-.185)], [.028, .050, .105, .098], 7, n=6)
    g.tube([p(-.375), p(-.39), p(-.425)], [.088, .098, .080], 7, n=6)
    for k in range(6):
        d = V((math.cos(2 * math.pi * k / 6), math.sin(2 * math.pi * k / 6), 0)) * .080
        g.beam([p(-.18) + d, p(-.38) + d], (.014, .014), 2, up=d.normalized())
    glass.tube([p(-.18), p(-.28), p(-.38)], [.058, .070, .058], 5, n=6)
    for m, n in ((g, "lampiao"), (glass, "lampiao_luz")):
        ob = B.finish(m, n)
        ob.location, ob.scale = at, (1.35,) * 3


# ---------------------------------------------------------------- o que sobrou de um pier velho. Mar em -Y
OLD = [(-.62, 0, .50, .10, .04), (.60, .15, .22, -.05, .10), (-.55, 1.5, .95, -.06, -.08), (.66, 1.6, .62, .16, .05), (-.66, 3.1, .34, -.20, .12),
       (.58, 3.0, 1.18, .05, -.04), (-.50, 4.6, .70, .10, .16), (.70, 4.5, .28, .22, -.10)]  # x, mar, altura, inclinacao x e mar
PERCH = 5


def ruin():
    rnd = random.Random(4)
    random.seed(4)
    P = lambda x, z, h: V((x, -z, h))
    g, piles = Mesh(), Mesh()
    top = lambda i: P(OLD[i][0] + OLD[i][3] * OLD[i][2], OLD[i][1] + OLD[i][4] * OLD[i][2], OLD[i][2])
    for i, (x, z, h, a, b) in enumerate(OLD):
        r = rnd.uniform(.085, .108)
        at = lambda q: P(x + a * q, z + b * q, q)
        piles.tube([at(-2.3), at(0), at(h * .6), at(h)], [r * 1.15, r * 1.05, r * .97, r * .86], (3, 6, 1)[i % 3], n=7)
        if i != PERCH:  # topo lascado
            piles.bm.verts.ensure_lookup_table()
            peak = rnd.randrange(8)
            for k in range(8):
                far = min((k - peak) % 8, (peak - k) % 8)
                piles.bm.verts[-8 + k].co.z += (.15, .06, -.02, -.05, -.07)[far]
    piles.bm.normal_update()
    trees = [B.BVHTree.FromBMesh(piles.bm)]
    for x, z, *_ in OLD:
        barnacles(piles, trees, 1, rnd, at=P(x, z, 0), few=(4, 6), low=-.06)
    # travessas que ainda seguram e tabuas caidas
    g.beam([top(2) + P(-.20, -.11, -.26), top(3) + P(.22, -.11, -.10)], (.085, .12), 6)
    g.beam([top(5) + P(.10, .11, -.42), P(-.30, 3.5, -.12)], (.080, .11), 1)
    g.beam([P(-.86, -.35, .22), P(-.50, 1.55, .52)], (.20, .045), 2)
    g.beam([P(.30, 1.30, .50), P(.50, 3.05, .30)], (.19, .045), 4)
    g.beam([P(-.95, 4.2, -.10), P(-.20, 5.1, .42)], (.18, .045), 0)
    up = V((0, 0, 1))
    g.coil(top(3) - up * .16, up, .118, .020, 3, .040, n=7)  # corda arrebentada
    e = top(3) + P(.12, .02, -.18)
    g.tube([e, e + P(.06, .02, -.16), e + P(.03, .05, -.36), e + P(.10, .06, -.60)], [.020, .019, .019, .012], 7, n=5, stretch=2)
    mark(B.finish(g, "velho", (piles,)))
    mark(B.finish(piles, "velho_estacas", (g,)))
    return top(PERCH)


# ---------------------------------------------------------------- gaivota, de frente para -Y, origem nos pes. Fileiras de props.png
WHITE, GRAY, DARK, ORANGE, RED, BLUE, GREEN, ROPE = range(8)


def oval(g, rings, row, n=10):
    """Corpo de bicho ao longo de Y: rings = (y, z, meia largura, meia altura). A fileira vai do dorso (claro) a barriga (sombra)."""
    pts = [V((0, r[0], r[1])) for r in rings]
    vs, fs, us, u = [], [], [], [0]
    for i, (p, r) in enumerate(zip(pts, rings)):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        up = V((0, -d.z, d.y)) if d.y > 0 else V((0, d.z, -d.y))
        vs += [p + V((1, 0, 0)) * math.sin(2 * math.pi * k / n) * r[2] + up * math.cos(2 * math.pi * k / n) * r[3] for k in range(n)]
        if i: u.append(u[-1] + (p - pts[i - 1]).length / B.TILE)
    tv = lambda k: 1 - (row + .03 + .94 * (1 - math.cos(2 * math.pi * k / n)) / 2) / 8
    for j in range(len(rings) - 1):
        for k in range(n):
            q = (k + 1) % n
            fs.append((j * n + k, j * n + q, (j + 1) * n + q, (j + 1) * n + k))
            us.append(((u[j], tv(k)), (u[j], tv(k + 1)), (u[j + 1], tv(k + 1)), (u[j + 1], tv(k))))
    for j in (0, len(rings) - 1):
        fs.append(tuple(j * n + k for k in range(n)))
        us.append(tuple((u[j], tv(k)) for k in range(n)))
    g.solid(vs, fs, us)


def soft(ob, angle=62):
    """Bicho tem forma macia: so as dobras fortes ficam vivas."""
    ob.data.set_sharp_from_angle(angle=math.radians(angle))
    return ob


def gull():
    p = lambda x, y, z: V((x, y, z))
    body, head, shut = Mesh(), Mesh(), Mesh()
    oval(body, [(.215, .186, .026, .016), (.14, .184, .060, .048), (.04, .178, .092, .082), (-.06, .182, .102, .097),
                (-.125, .212, .083, .086), (-.150, .262, .061, .063), (-.158, .300, .051, .053), (-.162, .332, .046, .047), (-.162, .352, .030, .030)], WHITE)
    body.beam([p(0, .15, .192), p(0, .25, .184), p(0, .325, .176)], [(.060, .026), (.100, .018), (.128, .010)], WHITE)
    for s in (1, -1):
        body.tube([p(s * .040, .005, .115), p(s * .043, .016, .062), p(s * .043, .002, .008)], [.014, .0115, .0115], ORANGE, n=5)
        x = s * .043  # pe de pato
        top = [p(x, .022, .010), p(x - .042, -.066, .008), p(x, -.084, .008), p(x + .042, -.066, .008)]
        vs = top + [q - V((0, 0, .008)) for q in top]
        fs = [(0, 1, 2, 3), (7, 6, 5, 4)] + [(k, (k + 1) % 4, (k + 1) % 4 + 4, k + 4) for k in range(4)]
        body.solid(vs, fs, [[(vs[q].x / B.TILE, 1 - (ORANGE + .35 - vs[q].y * 2) / 8) for q in f] for f in fs])
        # asa fechada: abraca o lado e cruza a ponta escura sobre o rabo
        side = V((s, 0, .30)).normalized()
        shut.beam([p(s * .066, -.108, .222), p(s * .098, -.060, .214), p(s * .108, .015, .206), p(s * .088, .105, .202), p(s * .050, .195, .200)],
                  [(.050, .020), (.112, .032), (.138, .034), (.112, .030), (.060, .022)], GRAY, up=side)
        shut.beam([p(s * .066, .140, .190), p(s * .046, .215, .188)], [(.082, .020), (.058, .016)], WHITE, up=side)
        shut.beam([p(s * .050, .190, .203), p(s * .028, .285, .200), p(s * .004, .375, .196)], [(.056, .020), (.040, .016), (.010, .008)], DARK, up=side)
    # cabeca: origem no pescoco (0, -.160, .305). O pescoco e do corpo e termina dentro da cabeca, para girar sem abrir fresta
    oval(head, [(.050, .040, .020, .018), (.030, .048, .046, .042), (-.004, .054, .057, .054), (-.040, .050, .047, .045), (-.064, .040, .026, .027)], WHITE)
    oval(head, [(-.052, .038, .021, .020), (-.092, .038, .016, .017), (-.124, .035, .013, .016), (-.142, .020, .005, .009)], ORANGE, n=6)
    head.beam([p(0, -.112, .0215), p(0, -.128, .0205)], (.020, .010), RED)  # pinta vermelha do bico
    for s in (1, -1):
        head.beam([p(s * .0490, -.030, .062), p(s * .0555, -.031, .062)], (.021, .023), DARK)
        head.beam([p(s * .0550, -.034, .067), p(s * .0562, -.034, .067)], (.007, .008), WHITE)  # brilho do olho
    # em voo: corpo esticado, pescoco para a frente e pes recolhidos debaixo do rabo
    fly = Mesh()
    oval(fly, [(.225, .206, .030, .016), (.140, .204, .064, .046), (.030, .200, .092, .072), (-.080, .204, .094, .078),
               (-.165, .216, .076, .068), (-.225, .230, .058, .056), (-.275, .243, .044, .044), (-.300, .248, .026, .028)], WHITE)
    fly.beam([p(0, .15, .206), p(0, .25, .200), p(0, .335, .196)], [(.066, .026), (.118, .018), (.165, .010)], WHITE)
    for s in (1, -1):
        fly.beam([p(s * .030, .10, .152), p(s * .028, .20, .174), p(s * .028, .27, .182)], [(.016, .014), (.018, .014), (.034, .008)], ORANGE)
    for m, n in ((body, "gaivota"), (shut, "gaivota_dobrada"), (fly, "gaivota_voo")):
        soft(painted(B.finish(m, n)))
    soft(painted(B.finish(head, "gaivota_cabeca"))).location = p(0, -.160, .305)
    flat = V((0, 0, 1))
    for s, n in ((1, "e"), (-1, "d")):  # asa aberta em dois pedacos, cada um com a origem na junta
        a, b = Mesh(), Mesh()
        a.beam([p(0, -.010, 0), p(s * .14, -.040, .004), p(s * .32, -.048, 0)], [(.150, .034), (.165, .026), (.140, .018)], GRAY, up=flat)
        a.beam([p(0, .078, -.004), p(s * .14, .058, 0), p(s * .32, .036, -.002)], [(.050, .014), (.056, .012), (.050, .010)], WHITE, up=flat)
        b.beam([p(0, 0, 0), p(s * .16, .022, 0), p(s * .26, .050, 0)], [(.138, .018), (.108, .014), (.080, .012)], GRAY, up=flat)
        b.beam([p(0, .084, -.002), p(s * .16, .092, 0), p(s * .25, .098, 0)], [(.050, .010), (.044, .010), (.030, .008)], WHITE, up=flat)
        b.beam([p(s * .25, .048, .001), p(s * .36, .094, 0), p(s * .45, .146, 0)], [(.084, .013), (.056, .010), (.012, .006)], DARK, up=flat)
        soft(painted(B.finish(a, "gaivota_asa_" + n))).location = p(s * .070, -.030, .232)
        soft(painted(B.finish(b, "gaivota_ponta_" + n))).location = p(s * .32, -.048, 0)


def crab():
    """Caranguejo de frente para -Y. Patas em dois grupos alternados e garras com origem no ombro."""
    p = lambda x, y, z: V((x, y, z))
    g, legs = Mesh(), (Mesh(), Mesh())
    oval(g, [(.066, .060, .050, .014), (.040, .066, .092, .033), (.000, .070, .112, .042), (-.040, .068, .096, .036), (-.066, .060, .058, .018)], RED, n=10)
    for s in (1, -1):
        g.tube([p(s * .032, -.052, .085), p(s * .037, -.064, .122)], [.010, .008], RED, n=5)
        g.beam([p(s * .037, -.052, .132), p(s * .037, -.076, .132)], (.026, .028), DARK)
        g.beam([p(s * .041, -.0755, .138), p(s * .041, -.0770, .138)], (.008, .009), WHITE)
        for i, y in enumerate((-.022, .012, .044)):
            m = legs[(i + (s > 0)) % 2]
            m.tube([p(s * .080, y, .058), p(s * .150, y * 1.7, .092), p(s * .196, y * 2.3, .002)], [.015, .013, .005], RED, n=5)
    painted(B.finish(g, "caranguejo"))
    for m, n in zip(legs, "ab"):
        painted(B.finish(m, "caranguejo_patas_" + n))
    for s, n, k in ((1, "e", 1.25), (-1, "d", .95)):  # uma garra maior que a outra
        c = Mesh()
        q = lambda x, y, z: V((s * x, y, z)) * k
        c.tube([q(0, 0, 0), q(.048, -.022, .008), q(.040, -.056, .004)], [.015 * k, .014 * k, .016 * k], RED, n=5)
        c.beam([q(.040, -.048, .004), q(.046, -.082, .006), q(.034, -.118, .006), q(.008, -.144, .004)], [(.030 * k, .030 * k), (.056 * k, .042 * k), (.040 * k, .032 * k), (.008 * k, .010 * k)], RED)
        c.beam([q(.020, -.082, .000), q(.006, -.106, .000), q(-.004, -.130, .000)], [(.022 * k, .024 * k), (.020 * k, .020 * k), (.006 * k, .008 * k)], ORANGE)
        painted(B.finish(c, "caranguejo_garra_" + n)).location = p(s * .082, -.040, .064)


# ---------------------------------------------------------------- plantas. Cor de vertice G = quanto balanca (0 na raiz)
def sway(ob, weight):
    """B = altura relativa: a base nasce na sombra e a ponta pega luz."""
    me, col = ob.data, ob.data.color_attributes["Col"].data
    tall = max(v.co.z for v in me.vertices)
    for p in me.polygons:
        for l in p.loop_indices:
            co = me.vertices[me.loops[l].vertex_index].co
            col[l].color = (col[l].color[0], weight(co), max(0, min(1, co.z / tall)), 1)
    return ob


def ribbon(g, path, wide, row, side, fold=0.0, seam=V((0, 0, 1)), span=1):
    """Folha de duas abas ao longo de path. wide = meia largura em cada ponto (ou par esquerda/direita); fold = quanto as abas caem."""
    tv = lambda f: 1 - (row + span * (.03 + .94 * f)) / 8
    vs, fs, us, u = [], [], [], 0
    for i, p in enumerate(path):
        l, r = wide[i] if isinstance(wide[i], tuple) else (wide[i], wide[i])
        vs += [p - side * l - seam * fold * l, p, p + side * r - seam * fold * r]
    for i in range(len(path) - 1):
        v = u + (path[i + 1] - path[i]).length / B.TILE
        for k in (0, 1):
            fs.append((i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3))
            us.append(((u, tv(k / 2)), (u, tv(k / 2 + .5)), (v, tv(k / 2 + .5)), (v, tv(k / 2))))
        u = v
    g.solid(vs, fs, us)


def palm(name, seed, tall, lean):
    rnd = random.Random(seed)
    random.seed(seed)
    g = Mesh()
    n = 9
    at = lambda k: V((0, -lean * k ** 1.8, tall * k - .25 * (1 - k)))
    for i in range(n):  # gomos: cada um abre um pouco no topo, como aneis do tronco
        a, b = i / n, (i + 1) / n
        r = lambda k: .105 + .055 * (1 - k) ** 1.5 + .085 * max(0, 1 - k * 6) ** 2
        g.tube([at(a), at(b) + V((0, 0, .012))], [r(a) * .93, r(b) * 1.15], 2, n=7, span=2)
    top = at(1)
    count = 9
    for i in range(count):
        a = 2 * math.pi * (i + rnd.uniform(-.2, .2)) / count
        d = V((math.cos(a), math.sin(a), 0))
        s = d.cross(V((0, 0, 1)))
        size = rnd.uniform(1.45, 1.85)
        lift = rnd.uniform(.35, .75) if i % 2 else rnd.uniform(.05, .30)
        path, wide = [], []
        for j in range(12):  # folha em arco, com as pontas recortadas em dentes largos
            k = j / 11
            path.append(top + V((0, 0, .04)) + d * size * (k - .16 * k ** 3) + V((0, 0, size * (lift * k - (lift + .62) * k ** 2.1))))
            body = .25 * math.sin(math.pi * min(1, k * .88 + .10)) ** .7
            wide.append(.025 if j == 0 else .01 if j == 11 else body * (1.12 if j % 2 else .62))
        ribbon(g, path, wide, 0, s, fold=.55, span=2)
    for i in range(4):
        a = 2 * math.pi * i / 4 + .5
        c = top + V((math.cos(a) * .13, math.sin(a) * .13, -.10 - .04 * (i % 2)))
        g.tube([c + V((0, 0, h)) for h in (-.095, -.06, .0, .06, .085)], [.025, .075, .092, .070, .025], 7, n=7)
    ob = B.finish(g, name)
    base = top.z - .3
    return sway(ob, lambda co: .35 * max(0, co.z / tall) ** 2 + (.65 * min(1, V((co.x - top.x, co.y - top.y)).length / 1.5) ** 1.5 if co.z > base - .8 else 0))


def underwater():
    rnd = random.Random(12)
    random.seed(12)
    up = V((0, 0, 1))
    for v in range(2):  # capim-marinho
        g = Mesh()
        for i in range(9):
            a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(.01, .12)
            d = V((math.cos(a), math.sin(a), 0))
            h, out = rnd.uniform(.20, .36), rnd.uniform(.04, .13)
            path = [d * (r + out * k ** 2) + up * (h * k - .03) for k in (0, .4, .75, 1)]
            ribbon(g, path, [.020, .024, .016, .002], 4, d.cross(up), .3, d)
        sway(B.finish(g, "capim_%d" % v), lambda co: max(0, co.z / .36) ** 1.5)
    for v in range(2):  # alga de fita, com abas onduladas
        g = Mesh()
        for i in range(4):
            a = 2 * math.pi * i / 4 + rnd.uniform(-.4, .4)
            d = V((math.cos(a), math.sin(a), 0))
            h = rnd.uniform(.42, .62)
            path = [d * (.04 + .03 * math.sin(k * 7 + i) + .05 * k) + up * (h * k - .03) for k in [j / 7 for j in range(8)]]
            wide = [.014] + [(.058, .034) if j % 2 else (.034, .058) for j in range(1, 7)] + [.004]
            ribbon(g, path, wide, 5, d.cross(up), .35, d)
        sway(B.finish(g, "alga_%d" % v), lambda co: max(0, co.z / .6) ** 1.4)

    still = lambda co: 0
    g = Mesh()  # coral de galhos
    def branch(p, d, long, r, depth):
        q = p + d * long
        g.tube([p, q, q + d * r * .6], [r, r * .90, r * .5], 0, n=5)
        if depth:
            turn = rnd.uniform(0, math.pi)
            for k in range(2):
                a = turn + math.pi * k
                branch(p.lerp(q, .80), (d + V((math.cos(a), math.sin(a), .15)) * rnd.uniform(.55, .8)).normalized(), long * rnd.uniform(.62, .8), r * .78, depth - 1)
    for a in (0, 2.2, 4.3):
        branch(V((math.cos(a) * .05, math.sin(a) * .05, -.03)), V((math.cos(a) * .55, math.sin(a) * .55, 1)).normalized(), .15, .036, 2)
    sway(B.finish(g, "coral_galho"), still)

    g = Mesh()  # coral leque: placa grossa com a borda recortada
    for s, (turn, size) in enumerate(((0, 1), (1.1, .72))):
        x, y = V((math.cos(turn), math.sin(turn), 0)), V((-math.sin(turn), math.cos(turn), 0))
        o = V((0, 0, -.02)) + y * (.07 * s) + x * (.05 * s)
        rim = []
        for k in range(11):
            a = math.pi * (.06 + .88 * k / 10)
            r = size * (.34 if k % 2 else .28)
            rim.append(o + x * math.cos(a) * r + up * math.sin(a) * r * 1.05 + y * .05 * math.sin(a * 2))
        for k in range(10):
            g.beam([o + up * .01, (o + rim[k].lerp(rim[k + 1], .5)) * .5, rim[k].lerp(rim[k + 1], .5)],
                   [(.02, .030), ((rim[k + 1] - rim[k]).length * .62, .032), ((rim[k + 1] - rim[k]).length * 1.04, .022)], 0, up=y)
    sway(B.finish(g, "coral_leque"), still)

    g = Mesh()  # coral redondo: bolotas juntas
    for x, y, r in ((0, 0, .17), (.17, .05, .11), (-.13, .12, .12), (-.05, -.16, .10)):
        c = V((x, y, 0))
        g.tube([c + up * r * h for h in (-.3, .25, .62, .88, 1.0)], [r * 1.02, r * 1.05, r * .86, r * .50, r * .14], 0, n=8)
    sway(B.finish(g, "coral_bola"), still)

    g = Mesh()  # coral de tubos
    for i, (x, y, h) in enumerate(((0, 0, .34), (.085, .03, .25), (-.07, .06, .28), (.01, -.09, .20), (-.09, -.05, .15), (.10, -.06, .13))):
        b, t = V((x, y, -.03)), V((x * 1.7, y * 1.7, h))
        d = (t - b).normalized()
        g.tube([b, t - d * .03, t, t - d * .012, t - d * .07], [.034, .040, .050, .032, .022], 0, n=7)
    sway(B.finish(g, "coral_tubo"), still)

    g = Mesh()  # estrela-do-mar: cinco bracos gordinhos
    vs, fs, us = [V((0, 0, .042))], [], []
    for k in range(10):
        a, r = 2 * math.pi * k / 10, (.066 if k % 2 else .165)
        e = V((math.cos(a), math.sin(a), 0))
        vs += [e * r + up * .004, e * r * .62 + up * (.030 if k % 2 == 0 else .020)]
    uv = lambda p: (p.x / B.TILE, 1 - (.5 + p.y * 2.8) / 8)
    for k in range(10):
        o, i, o2, i2 = 1 + 2 * k, 2 + 2 * k, 1 + 2 * ((k + 1) % 10), 2 + 2 * ((k + 1) % 10)
        for f in ((0, i, i2), (i, o, o2, i2)):
            fs.append(f)
            us.append(tuple(uv(vs[q]) for q in f))
    g.solid(vs, fs, us)
    sway(B.finish(g, "estrela"), still)


# ---------------------------------------------------------------- miudezas da areia
def litter():
    rnd = random.Random(23)
    random.seed(23)
    up, still = V((0, 0, 1)), lambda co: 0
    g = Mesh()  # concha de leque
    rim, mid = [], []
    for k in range(11):
        a = math.pi * (-.12 + 1.24 * k / 10)
        r = .062 if k % 2 else .070
        rim.append(V((math.cos(a) * r, -math.sin(a) * r - .01, .004)))
        mid.append(V((math.cos(a) * r * .55, -math.sin(a) * r * .55 - .004, .030 if k % 2 else .024)))
    vs = [V((0, .018, .008))] + mid + rim
    tv = lambda f: 1 - (.06 + .88 * f) / 8
    fs, us = [], []
    for k in range(10):
        fs += [(0, 1 + k, 2 + k), (1 + k, 12 + k, 13 + k, 2 + k)]
        us += [((k * .03, tv(1)), (k * .03, tv(.5)), (k * .03 + .03, tv(.5))), ((k * .03, tv(.5)), (k * .03, tv(0)), (k * .03 + .03, tv(0)), (k * .03 + .03, tv(.5)))]
    g.solid(vs, fs, us)
    sway(B.finish(g, "concha"), still)

    g = Mesh()  # buzio: voltas que crescem
    oval(g, [(.095, .022, .004, .004), (.072, .024, .016, .016), (.066, .024, .012, .012), (.046, .028, .027, .026), (.038, .028, .022, .021),
             (.010, .034, .040, .036), (-.030, .032, .034, .031), (-.066, .022, .014, .014)], 0, n=8)
    sway(B.finish(g, "buzio"), still)

    for v in range(2):  # seixos
        g = Mesh()
        for i in range(3 + v):
            a, r = 2.1 * i + v, .075 * (i > 0)
            w, h = rnd.uniform(.028, .052), rnd.uniform(.016, .028)
            q = Mesh()
            oval(q, [(-w * 1.2, h * .6, w * .4, h * .4), (-w * .6, h * .8, w * .9, h), (w * .5, h * .8, w, h * 1.05), (w * 1.2, h * .6, w * .45, h * .5)], i, n=7)
            t = rnd.uniform(0, 6.28)
            for vert in q.bm.verts:
                vert.co = V((vert.co.x * math.cos(t) - vert.co.y * math.sin(t) + math.cos(a) * r, vert.co.x * math.sin(t) + vert.co.y * math.cos(t) + math.sin(a) * r, vert.co.z))
            add_raw(g, q)
        sway(B.finish(g, "seixo_%d" % v), still)

    for v in range(2):  # capim de duna
        g = Mesh()
        for i in range(13):
            a, r = rnd.uniform(0, 2 * math.pi), rnd.uniform(.01, .10)
            d = V((math.cos(a), math.sin(a), 0))
            h, out = rnd.uniform(.26, .50), rnd.uniform(.10, .30)
            path = [d * (r + out * k ** 2) + up * (h * (k - .30 * k ** 3) - .03) for k in (0, .35, .7, 1)]
            ribbon(g, path, [.020, .022, .015, .002], 4, d.cross(up), .4, d)
        sway(B.finish(g, "tufo_%d" % v), lambda co: max(0, co.z / .4) ** 1.5)

    # o mesmo capim em outros portes: rasteiro e miudo, alto e arqueado, ralo de poucas folhas
    more = random.Random(71)
    for v, (n, spread, tall, reach, wide) in enumerate(((11, .09, (.11, .23), (.07, .17), .017), (12, .07, (.48, .74), (.18, .42), .021), (6, .05, (.18, .36), (.08, .22), .018)), 2):
        g = Mesh()
        for i in range(n):
            a, r = 2 * math.pi * i / n + more.uniform(-.35, .35), more.uniform(.01, spread)
            d = V((math.cos(a), math.sin(a), 0))
            h, out = more.uniform(*tall), more.uniform(*reach)
            path = [d * (r + out * k ** 2) + up * (h * (k - .30 * k ** 3) - .03) for k in (0, .35, .7, 1)]
            ribbon(g, path, [wide * .9, wide, wide * .7, .002], 4, d.cross(up), .4, d)
        sway(B.finish(g, "tufo_%d" % v), lambda co: max(0, co.z / .4) ** 1.5)

    g = Mesh()  # montinho de alga seca
    for i in range(9):
        a = 2 * math.pi * i / 9 + rnd.uniform(-.2, .2)
        d = V((math.cos(a), math.sin(a), 0))
        long, hump = rnd.uniform(.14, .27), rnd.uniform(.03, .075)
        path = [d * (long * k - .03) + d.cross(up) * .035 * math.sin(k * 6 + i) + up * (.006 + hump * math.sin(math.pi * min(1, k * 1.05 + .15))) for k in [j / 5 for j in range(6)]]
        ribbon(g, path, [.020, .034, .026, .036, .024, .004], 5, d.cross(up), .25)
    sway(B.finish(g, "alga_seca"), still)

    g = Mesh()
    g.tube([V((0, 0, h)) for h in (.0, .035, .095, .155, .185)], [.028, .080, .098, .076, .026], 7, n=8)
    sway(B.finish(g, "coco"), still)

    # troncos trazidos pelo mar: tortos, com tocos de galho e as pontas gastas
    for name, seed, long, r, stubs in (("tronco_0", 3, 2.3, .165, 3), ("tronco_1", 9, 1.7, .125, 4), ("galho", 5, .85, .046, 3)):
        rnd = random.Random(seed)
        g = Mesh()
        bend = rnd.uniform(.10, .18) * long
        n = 7
        at = lambda k: V((bend * math.sin(math.pi * k * 1.35), long * (k - .5), r * .72 + (.16 * long * max(0, k - .62) ** 1.4 * 2)))
        rad = lambda k: r * (1 - .52 * k) * (1 + .10 * math.sin(k * 11 + seed))
        g.tube([at(-.02)] + [at(k / n) for k in range(n + 1)] + [at(1.03)], [rad(0) * .62] + [rad(k / n) for k in range(n + 1)] + [rad(1) * .45], rnd.choice((0, 2, 5)), n=8)
        for i in range(stubs):
            k = .22 + .62 * i / stubs + rnd.uniform(-.04, .04)
            a = rnd.uniform(.3, 1.3) * (1 if i % 2 else -1)
            d = V((math.sin(a), .55, math.cos(a) * .9)).normalized()
            w, q = rad(k), rnd.uniform(1.6, 3.4)
            g.tube([at(k), at(k) + d * w * q * .6, at(k) + d * w * q + V((0, w * .5, 0))], [w * .50, w * .40, w * .20], rnd.choice((0, 5)), n=6)
        mark(B.finish(g, name))


def bushes():
    """Moitas de forma solta: um miolo pequeno e folhudo de onde saem bracos de tamanhos diferentes, cada um com uma
    roseta grande de folhas largas na ponta. A silhueta vem dos bracos, nunca de uma bola. As mudas sao so rosetas no chao."""
    SHAPE = [.24, .82, 1.0, .74, 0]
    up = V((0, 0, 1))
    # miolos: (meio, raios, rosetas). bracos: (de que miolo, direcao e subida em graus, comprimento, folha, amarelada)
    plans = {
        "moita_0": ([((0, 0, .13), (.23, .20, .17), 9)], [
            (0, 75, 68, .44, .27, 0), (0, 10, 24, .46, .28, 0), (0, 62, 14, .34, .22, 0), (0, 128, 34, .42, .25, 0), (0, 205, 12, .50, .26, 1), (0, 262, 40, .36, .24, 0), (0, 318, 10, .38, .23, 0)]),
        "moita_1": ([((-.34, .08, .08), (.17, .16, .11), 5), ((0, -.03, .15), (.21, .19, .18), 7), ((.32, .10, .07), (.15, .14, .09), 4)], [
            (1, 100, 62, .38, .26, 0), (1, 280, 26, .40, .25, 0), (0, 170, 18, .36, .26, 0), (0, 115, 30, .30, .21, 0), (0, 245, 14, .30, .22, 1), (2, 5, 14, .38, .25, 0), (2, 70, 34, .28, .20, 0), (2, 300, 16, .26, .22, 0)]),
        "moita_2": ([((0, 0, .14), (.17, .17, .18), 7)], [
            (0, 40, 74, .66, .25, 0), (0, 150, 60, .52, .25, 0), (0, 262, 52, .56, .24, 0), (0, 335, 38, .44, .25, 0), (0, 95, 22, .36, .23, 0), (0, 205, 18, .38, .24, 0), (0, 300, 8, .32, .20, 1)]),
        "muda_0": ([], [(-1, 0, 90, .05, .25, 0), (-1, 25, 12, .30, .19, 0), (-1, 150, 10, .27, .16, 0)]),
        "muda_1": ([], [(-1, 0, 90, .07, .21, 0), (-1, 200, 10, .26, .18, 0)]),
    }
    for name, (cores, arms) in plans.items():
        rnd = random.Random(name)
        g = Mesh()

        def rosette(c, n, size, row, petals, pale=False):
            a0 = n.orthogonal().normalized()
            b0 = n.cross(a0)
            turn = rnd.uniform(0, 6.28)
            for ring, (some, rise, scale) in enumerate(((petals, .38, 1.0), (3, 1.0, .6))):
                for k in range(some):
                    a = turn + ring * .6 + 2 * math.pi * k / some + rnd.uniform(-.16, .16)
                    d = a0 * math.cos(a) + b0 * math.sin(a)
                    side = d.cross(n)
                    ll = size * scale * rnd.uniform(.80, 1.12)
                    r = rise + rnd.uniform(-.14, .14)
                    vs, fs, us = [], [], []
                    for i, w in enumerate(SHAPE):
                        f = i / (len(SHAPE) - 1)
                        p = c + (d * math.cos(r) + n * math.sin(r)) * ll * f - n * .40 * ll * f * f
                        w *= ll * .29
                        for q in (p + side * w + n * .24 * w, p, p - side * w + n * .24 * w):   # as abas sobem da nervura
                            vs.append(V((q.x, q.y, max(q.z, .03 + .02 * f))))   # nenhuma folha entra no chao
                    m = (6 if ring == 0 and k == 0 else 1) if pale else row if ring == 0 else 1
                    lo = .62 if pale else .0   # roseta clara: so o fim do degrade, com uma folha amarela
                    tv = lambda f: 1 - (m + .06 + .88 * f) / 8
                    for i in range(len(SHAPE) - 1):
                        u0, u1 = lo + (1 - lo) * i / (len(SHAPE) - 1), lo + (1 - lo) * (i + 1) / (len(SHAPE) - 1)
                        for q in (0, 1):
                            fs.append((i * 3 + q, i * 3 + 3 + q, i * 3 + 4 + q, i * 3 + 1 + q))
                            us.append(((u0, tv(q / 2)), (u1, tv(q / 2)), (u1, tv(q / 2 + .5)), (u0, tv(q / 2 + .5))))
                    g.solid(vs, fs, us)

        for mid, rad, count in cores:
            mid, rad = V(mid), V(rad)
            sides, rings = 8, 4   # miolo escuro, que tapa os vaos
            vs = [mid + V((math.cos(6.2832 * s / sides) * math.cos(e) * rad.x, math.sin(6.2832 * s / sides) * math.cos(e) * rad.y, math.sin(e) * rad.z)) * .85
                  for e in [-.9 + 2.3 * r / (rings - 1) for r in range(rings)] for s in range(sides)]
            fs = [(r * sides + s, r * sides + (s + 1) % sides, (r + 1) * sides + (s + 1) % sides, (r + 1) * sides + s) for r in range(rings - 1) for s in range(sides)]
            fs.append(tuple((rings - 1) * sides + s for s in range(sides)))
            g.solid(vs, fs, [[(.05, 1 - .5 / 8)] * len(f) for f in fs])
            for k in range(count):
                z = 1 - 1.15 * (k + .5) / count
                a = 2.39996 * k + rnd.uniform(-.3, .3)
                h = math.sqrt(max(0, 1 - z * z))
                n = V((math.cos(a) * h, math.sin(a) * h, z))
                p = mid + V((n.x * rad.x, n.y * rad.y, n.z * rad.z)) * rnd.uniform(.8, 1.1)
                rosette(V((p.x, p.y, max(p.z, .05))), (n + up * .25).normalized(), rnd.uniform(.17, .23), 0, 5)
        for of, az, el, reach, size, pale in arms:
            base = V(cores[of][0]) if of >= 0 else V((0, 0, .02))
            az, el = math.radians(az + rnd.uniform(-6, 6)), math.radians(el)
            d = V((math.cos(az) * math.cos(el), math.sin(az) * math.cos(el), math.sin(el)))
            tip = base + d * reach
            if of >= 0: tip.z = max(tip.z, size * .6)
            if of >= 0:
                g.tube([base, base + d * reach * .5 + up * .02, tip], [.016, .013, .009], 0, n=4)
                if reach > .4:   # uma roseta menor no meio do braco, virada para o lado
                    rosette(base + d * reach * .62, (d + up * .5 + V((-d.y, d.x, 0)) * rnd.choice((-.6, .6))).normalized(), size * .72, 0, 5)
            rosette(tip, (d + up * .55).normalized(), size, 1 if tip.z > .3 or of < 0 and rnd.random() < .5 else 0, 6, pale)
        ob = B.finish(g, name)
        sway(ob, lambda co: .55 * max(0, min(1, co.z / .6 + V((co.x, co.y)).length * .45 - .1)))
        me = ob.data   # a luz corre pela planta inteira, com um tanto da virada de cada folha
        mids = [V(m) for m, _, _ in cores] or [V((0, 0, -.15))]
        normals = []
        for l in me.loops:
            co = me.vertices[l.vertex_index].co
            mid = min(mids, key=lambda m: (co - m).length)
            normals.append((((co - mid).normalized() + up * .35).normalized() * .55 + V(l.normal) * .45).normalized())
        me.normals_split_custom_set(normals)


def meadow():
    """Gramado: moitas e plantinhas de folha larga e lisa (textura foliage) e lajes para a beira do caminho.
    Poucas pecas e grandes, no mesmo tamanho de pixel do resto (nada de miudeza)."""
    rnd = random.Random(41)
    random.seed(41)
    up = V((0, 0, 1))

    def leaf(g, base, a, rise, long, wide, row, shape, fold=.35, droop=.35, teeth=0, twist=0.0):
        """Folha larga e lisa (referencia de vegetacao): plano dobrado na nervura, em arco, da cor da fileira com o
        degrade da base (u = 0) para a ponta (u = 1). shape = largura relativa ao longo da folha; teeth alterna a borda."""
        d = V((math.cos(a), math.sin(a), 0))
        dirv = d * math.cos(rise) + up * math.sin(rise)
        n = len(shape)
        pts = [base + dirv * long * (k / (n - 1)) - up * droop * long * (k / (n - 1)) ** 2 for k in range(n)]
        side = d.cross(up).normalized()
        side = side * math.cos(twist) + up * math.sin(twist)
        vs, fs, us = [], [], []
        tv = lambda f: 1 - (row + .06 + .88 * f) / 8
        for k, p in enumerate(pts):
            t = (pts[min(k + 1, n - 1)] - pts[max(k - 1, 0)]).normalized()
            nrm = side.cross(t).normalized()
            if nrm.z < 0: nrm = -nrm
            w = wide * shape[k] * (1 - teeth * (k % 2))
            vs += [p + side * w - nrm * fold * w, p + nrm * .004, p - side * w - nrm * fold * w]
        for k in range(n - 1):
            u0, u1 = k / (n - 1), (k + 1) / (n - 1)
            for c in (0, 1):
                fs.append((k * 3 + c, k * 3 + c + 1, k * 3 + c + 4, k * 3 + c + 3))
                us.append(((u0, tv(c / 2)), (u0, tv(c / 2 + .5)), (u1, tv(c / 2 + .5)), (u1, tv(c / 2))))
        g.solid(vs, fs, us)

    OVAL = [.08, .55, .88, 1.0, .92, .7, .38, 0]
    LANCE = [.1, .45, .75, .95, 1.0, .9, .7, .45, .2, 0]
    SPIKE = [1.0, .92, .78, .62, .45, .28, .12, 0]
    HEART = [.3, .9, 1.0, .95, .78, .52, .25, 0]
    bushes()
    # folhagem dos vasos das casas: leque de folhas compridas
    plans = [("folhagem", [(8, 0, .95, .7, .11, LANCE, .3, 0), (6, .5, .6, .78, .12, LANCE, .55, 2)], .6)]
    for name, layers, tall in plans:
        g = Mesh()
        for count, turn, rise, long, wide, shape, droop, row in layers:
            for k in range(count):
                a = 2 * math.pi * (k + turn) / count + rnd.uniform(-.15, .15)
                rr = rise + rnd.uniform(-.12, .12)
                leaf(g, V((0, 0, .02)) + V((math.cos(a), math.sin(a), 0)) * .03, a, rr, long * rnd.uniform(.88, 1.08), wide, row, shape, .3, droop)
        sway(B.finish(g, name), lambda co, t=tall: .55 * max(0, min(1, (V((co.x, co.y)).length / .5) ** 1.2 + co.z / t * .3)))

    # flores: folhas verdes na base, hastes de pe e a flor bem definida no alto (poucas e graudas)
    # a flor e feita de petalas planas e separadas (nada de petala dobrada nem miolo em volume). Cada petala sao pontos
    # (fracao do angulo da petala, raio), da base para a ponta e de volta
    FIVE = [(-.07, .14), (-.43, .74), (-.24, 1.0), (0, .86), (.24, 1.0), (.43, .74), (.07, .14)]  # leque com talho
    STAR = [(-.06, .12), (-.34, .46), (0, 1.0), (.34, .46), (.06, .12)]                           # bico

    def flat(g, c, size, row, petal, petals, tilt, turn, lift=.0):
        n = (up + V((math.cos(tilt), math.sin(tilt), 0)) * .28).normalized()
        a = n.orthogonal().normalized()
        b = n.cross(a)
        for k in range(petals):
            pts = []
            for da, rr in petal:
                t = turn + 2 * math.pi * (k + da) / petals
                pts.append(c + (a * math.cos(t) + b * math.sin(t)) * size * rr + n * (lift + size * .22 * rr * rr))
            # cor viva e quase lisa: so o fim do degrade, um pouco mais escuro junto do miolo
            uvs = [(.62 + .38 * rr, 1 - (row + .5) / 8) for _, rr in petal]
            g.solid(pts, [tuple(range(len(pts)))], [uvs])

    def bloom(g, c, size, row, petal, petals, heart=None, turn=0.0):
        flat(g, c, size, row, petal, petals, turn * 2.3, turn)
        if heart is not None:
            flat(g, c, size * .26, heart, STAR, petals, turn * 2.3, turn + math.pi / petals, .006)

    def stem(g, a, lean, tall, arch=0.0):
        d = V((math.cos(a), math.sin(a), 0))
        path = [d * (.02 + lean * f) + up * tall * (f - arch * f ** 3) for f in (0, .25, .5, .75, 1)]
        g.tube(path, [.014, .013, .012, .011, .01], 0, n=5)
        return path

    def tuft(g, n, long, wide, row, rise, droop, shape):
        for k in range(n):
            a = 2 * math.pi * k / n + rnd.uniform(-.2, .2)
            leaf(g, V((0, 0, .01)), a, rise + rnd.uniform(-.15, .15), long * rnd.uniform(.85, 1.15), wide, row, shape, .3, droop)

    def done(g, name):
        sway(B.finish(g, name), lambda co: .6 * max(0, min(1, co.z * 1.6 + V((co.x, co.y)).length * .8)))

    g = Mesh()  # rosa: folhas largas e pontudas e quatro hastes com uma flor de cinco petalas cada
    tuft(g, 4, .34, .13, 0, .4, .3, HEART)
    for k in range(4):
        t = stem(g, 1.57 * k + .3, .14, .32 + .06 * k)[-1]
        bloom(g, t, .11, 7, FIVE, 5, 6, k * .7)
    done(g, "flores_0")

    g = Mesh()  # sininho azul: hastes em arco com os sinos pendurados
    tuft(g, 8, .4, .035, 1, 1.0, .35, LANCE)
    for k in range(3):
        path = stem(g, 2.1 * k, .24, .55 + .05 * k, .28)
        c = path[-1] - up * .012
        for m in range(3):   # o sino sao tres planos cruzados em volta da haste
            leaf(g, c, 2 * math.pi * m / 3, -1.25, .12, .055, 5, [.3, .7, .85, 1.0], 0.0, -.1)
    done(g, "flores_1")

    g = Mesh()  # estrela lilas: capim alto e duas estrelas de seis bicos com o miolo claro
    tuft(g, 10, .46, .028, 1, 1.15, .3, LANCE)
    for k in range(2):
        t = stem(g, 3.0 * k + 1.0, .1, .52 - .14 * k)[-1]
        bloom(g, t, .15, 5, STAR, 6, 6, k * .5)
    done(g, "flores_2")

    g = Mesh()  # cacho roxo: um amontoado de flores planas de cinco petalas no alto de hastes curtas
    tuft(g, 6, .36, .035, 0, .9, .4, LANCE)
    for k in range(6):
        a = 2 * math.pi * k / 5
        lean, tall = (0.0, .46) if k == 5 else (.14, .38 + .025 * (k % 2))
        t = stem(g, a, lean, tall)[-1]
        bloom(g, t, .09, 3, FIVE, 5, 6, k * .9)
    done(g, "flores_3")

    g = Mesh()  # estrela vermelha: folhas compridas e duas flores grandes de bico
    tuft(g, 8, .34, .06, 1, .65, .4, LANCE)
    for k in range(2):
        t = stem(g, 3.0 * k + .5, .13, .32 + .14 * k)[-1]
        bloom(g, t, .165, 4, STAR, 6, 6, k * .6)
    done(g, "flores_4")

    for v in range(3):  # lajes chatas
        g = Mesh()
        w = (.2, .26, .16)[v]
        g.tube([up * -.05, up * .02, up * .05], [w, w * .94, w * .66], v, n=7)
        sq = rnd.uniform(.6, .8)
        for vert in g.bm.verts:
            vert.co.y *= sq
            vert.co.z += .012 * math.sin(vert.co.x * 20 + v)
        sway(B.finish(g, "laje_%d" % v), lambda co: 0)


def add_raw(g, src):
    """Copia uma malha para dentro de outra, com os UVs."""
    vs = {v: g.bm.verts.new(v.co) for v in src.bm.verts}
    for f in src.bm.faces:
        n = g.bm.faces.new([vs[v] for v in f.verts])
        for a, b in zip(f.loops, n.loops): b[g.uv].uv = a[src.uv].uv


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("shore")
    for i, (name, (blocks, groups)) in enumerate(ROCKS.items()):
        rock(name, blocks, groups, 40 + i)
    lantern(pier())
    print("POLEIRO", tuple(round(c, 3) for c in ruin()))
    gull()
    for i, (tall, lean) in enumerate(((3.9, 1.0), (4.7, 1.7), (3.2, .45))):
        palm("palmeira_%d" % i, 60 + i, tall, lean)
    underwater()
    litter()
    meadow()
    crab()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(B.ROOT, "shore.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "shore.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK praia")
