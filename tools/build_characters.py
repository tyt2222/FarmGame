"""Gera game/assets/character_library.glb e catalog.json.
Uso: blender -b --factory-startup -P tools/build_characters.py

Cada peca vira uma mesh "slot__id". Materiais: t0/t1/t2.<textura> = cor trocavel 0/1/2,
skin, face, hair.<textura> = cor da pele/cabelo.
"""
import json, math, os, sys
import bpy
from mathutils import Vector
ROOT = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ROOT)
from rig import *
import anims
import reference as ref
import new_body as nb
import raised
import hair_styles as hs
from mathutils.kdtree import KDTree

OUT = os.path.join(ROOT, "..", "game", "assets")
bpy.ops.wm.read_factory_settings(use_empty=True)
rig = make_armature()
CATALOG = []
PI = math.pi
LEGS = {1: leg_pt(1), -1: leg_pt(-1)}
ARMS = {1: arm_pt(1), -1: arm_pt(-1)}

# regioes do corpo que uma roupa pode esconder (bit = indice)
REGIONS = ["nunca", "quadril", "tronco", "braco_alto", "braco_baixo", "antebraco", "mao", "coxa", "canela", "pe", "orelha", "cano", "barra", "peito", "ombro", "coxa_alta", "tornozelo", "sola", "cos", "cinto", "sob_top"]


def body_region(p, tag):
    if tag in ("arm", "ombro"):
        q = V((abs(p.x), p.y, p.z)) - SHOULDER
        t = q.dot(ARM_DIR)
        return 3 if t < .115 else 4 if t < .17 else 5 if t < .30 else 0
    if tag == "hand.*": return 6
    if tag == "foot": return 17 if p.z < .004 else 9  # a sola some com qualquer sapato: era o z-fighting
    if tag == "orelha": return 10
    if tag == "torso" and .775 < p.z < .895:  # o que ate o top curto cobre: some com qualquer blusa
        if not (p.z > .80 and abs(p.x) > .146 or p.z > .82 and abs(p.x) > .088): return 20
    if tag == "torso" and (p.z > .80 and abs(p.x) > .146 or .82 < p.z < .95 and abs(p.x) > .088): return 3  # axila: acompanha o braco
    if tag == "torso" and p.z >= .865:  # so o pescoco nunca some
        return 0 if p.z > 1.03 or p.z > 1 and math.hypot(p.x, p.y) < .066 else 13 if p.z < .945 else 14
    if p.z < .865 and tag in ("leg", "torso"):
        return 2 if p.z > .64 else 1 if p.z > .43 else 15 if p.z > .395 else 7 if p.z > .28 else 8 if p.z > .20 else 16 if p.z > .15 else 9
    return 0


# ================================================================ corpo
def mirror(p, s): return V((p[0] * s, p[1], p[2]))


# pe de referencia na proporcao final: (y, meia largura, altura), do calcanhar para a ponta
FOOT = [(.105, .042, .062), (.053, .084, .168), (-.035, .087, .160), (-.093, .090, .120), (-.175, .094, .100), (-.231, .040, .056)]


def on_foot(s, dx, y, z):
    """Ponto medido em volta do pe final (dx a partir do centro dele), levado ao espaco base das pecas."""
    return mirror(ref.unwarp(V((LEG_X + SPLAY + dx, y, z)), "foot"), s)


def foot_rings(s, off=.012, z0=0.0, top=None):
    """Secoes do sapato em volta do pe: 'off' e a folga; 'top' corta a altura (sola)."""
    out = []
    for i, (y, w, h) in enumerate(FOOT):
        y += off if i == 0 else -off if i == len(FOOT) - 1 else 0
        w, h = w + off, h + off
        if top is None:
            pts = [(-w * .94, z0), (w * .94, z0), (w, h * .5), (w * .60, h * .96), (0, h + .004), (-w * .60, h * .96), (-w, h * .5)]
        else:
            pts = [(-w, z0), (w, z0), (w, top), (-w, top)]
        out.append([on_foot(s, x, y, z) for x, z in pts])
    return out


def tuck_armpit(p):
    """O toco de ombro do tronco fica dentro do braco: erguendo o braco ele sobraria para fora, sobre a roupa."""
    q = ref.place_torso(p)
    over = abs(q.x) - .128
    if over > 0 and .78 < q.z < .945:
        q.x = math.copysign(.128 + over * .25, q.x)
    return q


def raised_shells(trunk, arm):
    """As cascas inteiras do tronco e do braco, na proporcao final, para as formas do braco erguido."""
    raised.setup(([warp(p, "torso") for p in trunk[0]], trunk[1]), ([warp(p, t) for p, t in zip(arm[0], arm[2])], arm[1]), BONES["upperarm.L"][0], ARM_DIR)


def build_body():
    """Corpo de new_body.py; o tronco usa a malha de referencia (Base_body.obj) como molde."""
    parts = ref.load("Base_body")
    g, skin = Geo(), "skin.p_pele"
    g.weld = .0015
    lo = lambda q: min(p.z for p in q[0])
    old = max((q for q in parts if abs(min(p.x for p in q[0])) < .2 and len(q[1]) == 120), key=lo)
    neck = next(q for q in ref.load("Head_Male_001") if len(q[1]) == 64)
    px = lambda x, y: (x / 128, 1 - y / 96)
    clamp = lambda a: min(.999, max(.001, a))
    turn = lambda c: lambda p: math.atan2(p.x - c, -p.y) / (2 * PI)
    u = V((-ARM_DIR.z, 0, ARM_DIR.x))
    vs, fs = nb.trunk(*(([tuck_armpit(p) for p in q[0]], q[1]) for q in (old, neck)))
    g.add(vs, fs, ref.wrap_uv(vs, fs, lambda p: turn(0)(p) + .5, lambda p: p.z, lambda a, z: px(72 * clamp(a), (1.10 - z) * 80)), skin, "torso", "corpo")
    raised_shells((vs, fs), nb.arm())
    for s in (1, -1):
        vs, fs, tags, mats, uvs = nb.arm()
        g.add([mirror(p, s) for p in vs], fs, uvs, mats, tags, "corpo")
        for vs, fs, uvs in nb.thumb():
            g.add([mirror(p, s) for p in vs], fs, uvs, "skin.p_mao", "hand.*", "corpo")
        vs, fs = nb.leg()
        g.add([mirror(p, s) for p in vs], fs, ref.wrap_uv(vs, fs, lambda p: turn(LEG_X)(p) + .125, lambda p: p.z, lambda a, z: px(40 * clamp(a), 48 + (.50 - z) * 96)), skin, "leg", "corpo")
        vs, fs, uvs = nb.foot()
        g.add([mirror(p, s) for p in vs], fs, uvs, "skin.p_pe", "foot", "corpo")
    g.melts = [("leg", "foot", .035, 8), ("torso", "arm", .06, 0)]   # partes, alcance, passadas (0: so tira a quina)
    finish(g, "base__corpo", rig, region_fn=body_region, sharp=42, extra={"punho_" + k: fn for k, fn in nb.closing(mirror).items()})


def build_head(src, name):
    """Cabeca de referencia. Os olhos em relevo saem: o rosto e pintado pelo shader."""
    g = Geo()
    parts = ref.load(src)
    skull = next(q for q in parts if len(q[1]) == 188)
    verts = [ref.place_head(p) for p in skull[0]]
    verts, skull = (lambda q: (q[0], q))(nb.head((verts, skull[1]), "Female" in src))
    g.add(verts, skull[1], [tuple((verts[i].x / TILE, verts[i].z / TILE) for i in f) for f in skull[1]], "skin", "head")
    for q in (q for q in parts if len(q[1]) == 2):  # a orelha e um plano: ganha espessura
        vs = [ref.place_head(p) for p in q[0]]
        a, b = q[1]
        ring = [next(i for i in a if i not in b)]
        rest = [i for i in a if i in b]
        ring = [ring[0], rest[0], next(i for i in b if i not in a), rest[1]]
        allv, fs = nb.ear([vs[i] for i in ring], 1)
        g.add(allv, fs, [tuple((allv[i].x / TILE, allv[i].z / TILE) for i in f) for f in fs], "skin", "orelha")
    ob = finish(g, name, rig, shapes=(), sharp=36, region_fn=body_region)
    # frente da cabeca usa o material "face": UV planar 0.42 x 0.42 m
    me = ob.data
    me.materials.append(material("face"))
    fi = len(me.materials) - 1
    uv = me.uv_layers["UVMap"]
    for p in me.polygons:
        if p.normal.y < -.12 and abs(p.center.x) < .172 * HEAD_SX:
            p.material_index = fi
            for l in p.loop_indices:
                c = me.vertices[me.loops[l].vertex_index].co
                uv.data[l].uv = (c.x / (.42 * HEAD_SX) + .5, ((c.z - HEAD_Z0) / HEAD_SZ + HEAD_Z0 - 1.045) / .42)


build_body()
build_head("Head_Male_001", "base__cabeca")
build_head("Head_Female_001", "base__cabeca_f")
BODY, SKULL = PRE["base__corpo"], PRE["base__cabeca"]


# ================================================================ registro
def under_hat(p, tag):
    """Encosta o cabelo na cabeca acima da linha do chapeu e na nuca, onde fica o laco do lenco."""
    if tag == "head.coque": return p.lerp(V((0, .10, 1.32)), .8)  # o coque some dentro do chapeu
    z = min(p.z, 1.472)
    rx, ry, cy = lerp_profile(HEAD, z)
    def near(o):
        r = (abs(p.x / (rx + o)) ** 2.5 + abs((p.y - cy) / (ry + o)) ** 2.5) ** .4
        return V((p.x / max(r, 1), cy + (p.y - cy) / max(r, 1), min(p.z, 1.486)))
    q = p.lerp(near(.020), nb.bump(p.z, 1.255, .095) * smooth(.05, .13, p.y))
    low = 1.28 - .045 * smooth(-.02, -.10, p.y) if p.y < -.02 else 1.28  # na testa a franja passa por baixo da aba
    return q.lerp(near(.010), smooth(low, low + .055, p.z))


NO_FLATTEN = ("laco",)


def item(slot, id_, label, geo, colors=(), hides=(), shapes=SHAPES, bvh=None, **kw):
    """colors: cores padrao de t0, t1, t2."""
    finish(geo, f"{slot}__{id_}", rig, extra_bvh=bvh, shapes=shapes, **kw)
    if "tronco" in hides: hides = (*hides, "sob_top")
    entry = dict(slot=slot, id=id_, label=label, colors=list(colors), hide=sum(1 << REGIONS.index(h) for h in hides))
    if slot == "chapeu" and id_ not in NO_FLATTEN: entry["flattens_hair"] = True
    CATALOG.append(entry)


# ================================================================ cabelos
def hair(id_, label, g, hat_fn=under_hat, **kw):
    dark = getattr(g, "shade", [])   # camada de baixo na sombra
    near = KDTree(len(dark))
    for i, (p, _) in enumerate(dark): near.insert(p, i)
    near.balance()
    def tone(p):   # pontas mais escuras
        _, i, d = near.find(p) if dark else (0, 0, 1)
        return (.96 if getattr(g, "even", False) else nb.hair_tone(p)) * (dark[i][1] if d < 1e-4 else 1)
    item("cabelo", id_, label, g, shapes=(), hat_fn=hat_fn, bvh=SKULL, sharp=50, grad=tone, **kw)


def build_hair():
    def add(id_, label, fn, *a, **kw):
        g = Geo()
        fn(g, *a)
        hair(id_, label, g, **kw)
    add("curto", "Curto com pontinha", hs.short)
    add("liso", "Curto de lado", hs.combed)
    add("jogado", "Topete", hs.quiff)
    add("para_tras", "Penteado para trás", hs.slick)
    add("raspado", "Rente com entradas", hs.receding)
    add("calvo", "Calvo com laterais", hs.bald)
    add("repartido", "Tigela repartida", hs.bowl)
    add("repicado", "Repicado", hs.ragged, hides=("orelha",))
    add("ondulado", "Médio para trás", hs.swept_back, hides=("orelha",))
    add("camadas", "Médio em camadas", hs.layered, hides=("orelha",))
    add("chanel", "Chanel reto", hs.bob, hides=("orelha",))
    add("volumoso", "Chanel ondulado", hs.wavy_bob, hides=("orelha",))
    add("longo", "Longo liso", hs.long_)
    add("ondas", "Longo solto", hs.loose, hides=("orelha",))
    add("rabo_baixo", "Rabo baixo", hs.low_tail, colors=["#2f8a68"])
    add("rabo_de_cavalo", "Rabo de cavalo", hs.ponytail, colors=["#3f7fc4"],
        hat_fn=lambda p, tag: V((p.x, p.y - .012, 1.285 + (p.z - 1.46) * .74)) if tag == "tail" else under_hat(p, tag))  # com chapeu o rabo desce para baixo da aba
    add("coque", "Coque com mechas", hs.bun, colors=["#d97a94"])
    add("tranca", "Trança", hs.braid, colors=["#c8473f"])


def build_beards():
    b = lambda id_, label, g: item("barba", id_, label, g, shapes=(), bvh=SKULL, sharp=62, grad=nb.hair_tone)
    g = Geo(); hs.mustache(g, SKULL, 1.35, .020); b("bigode", "Bigode", g)
    g = Geo(); hs.beard(g, SKULL); b("barba_curta", "Barba curta", g)
    g = Geo(); hs.beard(g, SKULL, full=.034, long=.105, stache=1.15); b("barba_longa", "Barba longa", g)


# ================================================================ chapeus
def dome(g, levels, mat, n=16, cy=.004, tilt=0, **kw):
    """levels: (raio x, raio y, z)."""
    ang = [2 * PI * (i + .5) / n for i in range(n)]
    g.rings([[V((rx * math.sin(a), cy - ry * math.cos(a), z - tilt * math.cos(a))) for a in ang] for rx, ry, z in levels], mat, "head", **kw)


def build_hats():
    h = lambda id_, label, g, colors: item("chapeu", id_, label, g, colors, shapes=(), bvh=SKULL, sharp=40)
    Y = V((0, 1, 0))
    g = Geo()  # capacete de safari
    dome(g, [(.215, .222, 1.352), (.292, .318, 1.318), (.298, .324, 1.326), (.222, .230, 1.372)], "t0.cloth", cap=(.03, 0))
    dome(g, [(.214, .222, 1.350), (.212, .220, 1.42), (.188, .196, 1.50), (.130, .138, 1.558), (.060, .064, 1.582)], "t0.cloth", cap=(.03, -.004))
    dome(g, [(.221, .229, 1.366), (.220, .228, 1.402)], "t1.leather")
    g.ball((0, .004, 1.588), .020, "t0.cloth", "head", n=6, m=4)
    h("safari", "Capacete safari", g, ["#e6d3a3", "#a9804f"])

    g = Geo()  # chapeu de palha
    dome(g, [(.214, .222, 1.350), (.345, .360, 1.338), (.350, .365, 1.346), (.220, .228, 1.368)], "t0.straw", n=18, cap=(.03, 0), tilt=.010)
    dome(g, [(.212, .220, 1.348), (.206, .214, 1.45), (.180, .188, 1.505), (.110, .116, 1.522)], "t0.straw", n=18, cap=(.03, -.002))
    dome(g, [(.219, .227, 1.362), (.215, .223, 1.408)], "t1.cloth", n=18)
    for s in (1, -1):
        g.tube([(s * .010, .236, 1.385), (s * .050, .250, 1.400), (s * .078, .246, 1.385)], [(.010, .008), (.030, .012), (.022, .010)], "t1.cloth", "head", n=6, up=Y)
        g.tube([(s * .008, .238, 1.380), (s * .030, .262, 1.300), (s * .048, .262, 1.215)], [(.012, .006), (.022, .007), (.030, .006)], "t1.cloth", "head", n=6, up=Y)
    h("palha", "Chapéu de palha", g, ["#e0b872", "#4f9fb5"])

    g = Geo()  # lenco na cabeca
    cols = []
    for i in range(18):
        th = 2 * PI * (i + .5) / 18 - PI
        a = abs(th) / PI
        zb = 1.385 - .12 * smooth(.35, .8, a) - .02 * smooth(.2, .4, a)
        cols.append([head_pt(th, zb, -.004), head_pt(th, zb, .032)] +
                    [head_pt(th, zb + (1.462 - zb) * t, .034 - .004 * t) + V((0, .010 * t, .026 * t)) for t in (.25, .5, .75, 1)])
    g.rings([[c[j] for c in cols] for j in range(6)], "t0.cloth", "head", cap=(.02, -.016))
    g.ball((0, .232, 1.250), .026, "t0.cloth", "head", n=6, m=4)
    for s in (1, -1):
        g.tube([(s * .010, .236, 1.252), (s * .056, .256, 1.246), (s * .100, .240, 1.205)], [(.014, .010), (.034, .012), (.010, .006)], "t0.cloth", "head", n=6, up=Y)
    h("lenco", "Lenço", g, ["#e0647a"])

    g = Geo()  # bone
    dome(g, [(.206, .214, 1.352), (.208, .216, 1.40), (.184, .192, 1.475), (.120, .126, 1.522), (.04, .042, 1.536)], "t0.cloth", cap=(.03, -.004))
    n = 8
    up_ = []
    for r, dz in ((0, 0), (.5, -.006), (1, -.026)):
        up_.append([V((.196 * math.sin(a) * (1 + .03 * r), -.196 * math.cos(a) - r * .135 * math.cos(a) ** .8, 1.372 + dz - .022 * math.sin(a) ** 2))
                    for a in [math.radians(-72 + 144 * i / n) for i in range(n + 1)]])
    lo_ = [[p - V((0, 0, .013)) for p in r] for r in up_]
    g.rings([[r[i] for r in up_] + [r[i] for r in reversed(lo_)] for i in range(n + 1)], "t1.cloth", "head")
    g.ball((0, .004, 1.540), .015, "t1.cloth", "head", n=6, m=4)
    h("bone", "Boné", g, ["#c94f43", "#f0e6d2"])

    g = Geo()  # gorro de la
    dome(g, [(.212, .220, 1.330), (.220, .228, 1.342), (.220, .228, 1.392), (.210, .218, 1.402)], "t1.knit", cap=(.04, 0))
    dome(g, [(.208, .216, 1.385), (.200, .208, 1.45), (.158, .164, 1.525), (.080, .084, 1.568)], "t0.knit", cap=(.03, -.004))
    g.ball((0, .004, 1.598), .046, "t1.knit", "head", n=8, m=5)
    h("gorro", "Gorro de lã", g, ["#4d7f78", "#f2e4c8"])

    g = Geo()  # laco
    c = V((.105, -.02, 1.485))
    for s in (1, -1):
        g.tube([c, c + V((s * .045, 0, .030 - s * .016)), c + V((s * .088, 0, .030 - s * .034))], [(.012, .014), (.034, .022), (.042, .016)], "t0.cloth", "head", n=6, up=Y)
    g.ball(c + V((0, 0, .004)), .020, "t0.cloth", "head", n=6, m=4)
    h("laco", "Laço", g, ["#d8404f"])


# ================================================================ alcas e pontas soltas
def on_body(p, off):
    """Ponto da pele mais proximo de p, afastado 'off' para fora: nada fica voando."""
    loc, nor = BODY.find_nearest(V(p))[:2]
    return loc + nor * off


def strap(g, pts, radii, mat, off, tag="cling", cuts=3):
    """Fita deitada sobre o corpo; pts so precisa indicar o caminho. radii: (largura, espessura) ou um por ponto."""
    radii = radii if isinstance(radii, list) else [radii] * len(pts)
    path, rs = [V(pts[0])], [radii[0]]
    for (a, ra), (b, rb) in zip(zip(pts, radii), zip(pts[1:], radii[1:])):
        for k in range(1, cuts + 1):
            path.append(V(a).lerp(V(b), k / cuts))
            rs.append(tuple(x + (y - x) * k / cuts for x, y in zip(ra, rb)))
    path = [on_body(p, off) for p in path]
    g.tube(path, rs, mat, tag, n=6, up=[BODY.find_nearest(p)[1] for p in path])


def tree_of(*geos):
    """Superficie onde alcas e golas se apoiam: a pele e as pecas ja feitas."""
    vs, fs = list(SKIN["v"]), list(SKIN["f"])
    for g in geos:
        for q in g.solids:
            n = len(vs)
            vs += q["v"]
            fs += [tuple(i + n for i in f) for f in q["f"]]
    return BVHTree.FromPolygons(vs, fs)


def spline(pts, cuts):
    """Curva lisa que passa por todos os pontos (tuplas de qualquer tamanho)."""
    q = [tuple(2 * a - b for a, b in zip(pts[0], pts[1])), *pts, tuple(2 * a - b for a, b in zip(pts[-1], pts[-2]))]
    out = []
    for a, b, c, d in zip(q, q[1:], q[2:], q[3:]):
        for k in range(cuts):
            t = k / cuts
            out.append(tuple(.5 * (2 * y + (z - x) * t + (2 * x - 5 * y + 4 * z - w) * t * t + (3 * y - x - 3 * z + w) * t ** 3) for x, y, z, w in zip(a, b, c, d)))
    return out + [tuple(pts[-1])]


def ribbon(g, pts, mat, tree, off=.004, thick=.006, tag="cling", cuts=5, sides=(1, -1)):
    """Fita de pano moldada na superficie: pts sao (x, y, z, meia largura) do caminho. A borda encosta no tecido de baixo."""
    path = spline(pts, cuts)
    P, N = [], []
    for q in path:
        loc, nor = tree.find_nearest(V(q[:3]))[:2]
        P.append(loc + nor * off)
        N.append(nor)
    for _ in range(3):
        N = [N[0]] + [(a + b * 2 + c).normalized() for a, b, c in zip(N, N[1:], N[2:])] + [N[-1]]
        M = [P[0]] + [(a + b * 2 + c) / 4 for a, b, c in zip(P, P[1:], P[2:])] + [P[-1]]
        for i, m in enumerate(M):  # alisa, mas nunca afunda
            loc, nor = tree.find_nearest(m)[:2]
            low = off * .8 - (m - loc).dot(nor)
            P[i] = m + nor * low if low > 0 else m
    rs = []
    for i, (p, n) in enumerate(zip(P, N)):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        side = t.cross(n).normalized()
        n = side.cross(t).normalized()
        up = []
        for u in (-1, -.55, .55, 1):
            q = p + side * path[i][3] * u
            loc, nor = tree.find_nearest(q)[:2]
            h = max(-.012, min(.012, (loc - q).dot(n) + off))
            up.append(q + n * (h if h > 0 else h * .8) - n * (.0025 if abs(u) == 1 else 0))
        rs.append(up + [q - n * thick for q in reversed(up)])
    for s in sides: g.rings([[mirror(q, s) for q in r] for r in rs], mat, tag)


def skin_pt(th, z, off):
    """Como torso_pt, mas medido na pele de verdade (sem passar do tronco, para nao pegar o braco)."""
    c, p = V((0, -.008, z)), torso_pt(th, z, 0)
    d = (p - c).normalized()
    hit = BODY.ray_cast(c, d, (p - c).length + (.02 if abs(d.y) > 1.6 * abs(d.x) else 0))[0]  # de lado o braco esta perto
    return (p if hit is None else hit) + d * off


# ================================================================ roupas de cima
def torso_shell(g, levels, mat, group=None, n=12, **kw): g.surf(torso_pt, levels, mat, "torso", n=n, group=group, **kw)


def sleeves(g, levels, mat, group="roupa", n=8, **kw):
    for s in (1, -1): g.surf(ARMS[s], levels, mat, "arm", n=n, group=group, **kw)


def buttons(g, zs, off, mat, th=0):
    for z in zs:
        p = torso_pt(th, z, off)
        g.tube([p + V((0, .004, 0)), p + V((0, -.007, 0))], .0095, mat, "torso", n=6)


def shape(g, fn):
    """Amassa a ultima peca a mao: fn(ponto, regra) devolve o deslocamento."""
    q = g.solids[-1]
    q["v"] = [p + V(fn(p, t)) for p, t in zip(q["v"], q["tags"])]


def swell(p, *spots):
    """Volumes soltos do pano: (angulo em graus, z, largura em graus, altura, quanto sai)."""
    a = math.degrees(math.atan2(p.x, -p.y))
    o = sum(k * math.exp(-((((a - c + 180) % 360) - 180) / w) ** 2 - ((p.z - z) / h) ** 2) for c, z, w, h, k in spots)
    return V((p.x, p.y, 0)).normalized() * o


def collar(g, mat, open_=9, tip=.046, back=.034, spread=13, round_=False):
    """Gola virada: sobe rente ao pescoco, dobra e deita sobre a propria camisa. tip/back = comprimento da aba na frente e atras."""
    tree, rs, n = tree_of(g), [], 33
    for i in range(n):
        d = open_ + (360 - 2 * open_) * i / (n - 1)
        near, sg = min(d, 360 - d), 1 if d < 180 else -1
        front = 1 - smooth(open_, 85, near)
        out = lambda deg, r, z: V((math.sin(math.radians(deg)) * r, .004 - math.cos(math.radians(deg)) * r, z))
        z = 1.045 - .030 * front ** 1.5
        front = 1 - smooth(open_ + 14, 95, near)
        ln = back + (tip - back) * front ** 2
        if round_: ln = back + .012 * front - .030 * max(0, 1 - (near - open_) / 14) ** 2
        e = d + sg * spread * max(0, 1 - (near - open_) / 26) * (0 if round_ else 1)
        fold = out(d, .072 + .014 * front, z + .001)
        rs.append([out(d, .056, z - .030), out(d, .064 + .012 * front, z), fold, out(e, .070 + ln, z - .022 - ln * .95 * front)])
    def clear(q, o):  # quanto falta para o ponto ficar a 'o' do tecido
        loc, nor = tree.find_nearest(q)[:2]
        return loc + nor * o - q
    far = [r[3] for r in rs]
    for _ in range(4):  # encosta na camisa e alisa o contorno, sem mexer nas duas pontas
        far = [q + clear(q, .012) for q in far]
        far = [far[0]] + [(a + b * 2 + c) / 4 for a, b, c in zip(far, far[1:], far[2:])] + [far[-1]]
    for r, q in zip(rs, far):
        mids = [r[2].lerp(q, t) for t in (.35, .7)]
        lift = [c if c.length > 0 and (tree.find_nearest(m)[0] + tree.find_nearest(m)[1] * .013 - m).dot(tree.find_nearest(m)[1]) > 0 else V() for m in mids for c in [clear(m, .013)]]
        r[3:] = [mids[0] + lift[0], mids[1] + lift[1], q, q + clear(q, .001)]
    g.rings(rs, mat, "roupa")


def panel(g, fn, corners, off, mat, tag, thick=.010, n=3):
    """Pano costurado por cima, com quatro cantos livres (a, z): nada fica em esquadro perfeito."""
    p00, p10, p11, p01 = corners
    mix = lambda u, v: tuple((a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + e * u) * v for a, b, e, d in zip(p00, p10, p11, p01))
    def at(u, v, o):
        a, z = mix(u, v)
        return fn(a, z, o)
    g.patch(at, 0, 1, 0, 1, off, mat, tag, nu=n, nv=n, thick=thick)


def button(g, p, mat, r=.0085, tag="torso", d=V((0, -1, 0))):
    g.tube([p - d * .003, p + d * .004, p + d * .0055], [r, r, r * .7], mat, tag, n=8, up=V((0, 0, 1)))


def top(id_, label, g, colors, hides, tuck=.004, extra=(), **kw):  # tuck: quanto a blusa encolhe para caber dentro de saia e macacao
    inside = lambda p, t: V((p.x, p.y + .010, 0)).normalized() * -tuck * smooth(.98, .93, p.z) if t == "torso" else (0, 0, 0)
    item("cima", id_, label, g, colors, hides, bvh=BODY, extra={**dict(extra), "por_dentro": inside}, **kw, region_fn=lambda p, tag: 12 if tag == "torso" and p.z < .69 else 0)


def build_tops():
    T = ("tronco", "peito")
    base = lambda o, z0=.56: [(z0, o - .002), (.64, o - .003), (.69, o - .003), (.72, o), (.78, o), (.825, o), *((z, o) for z in HOLE), (1.01, o)]
    loose = lambda p, t: swell(p, (38, .78, 26, .03, .005), (-32, .80, 22, .035, .004), (150, .78, 30, .03, .005), (-155, .81, 24, .035, .004), (122, .82, 24, .06, .011), (-122, .82, 24, .06, .011)) if t == "torso" else (0, 0, 0)
    front = lambda g, a, z0, z1, mat, o=.0065: panel(g, torso_pt, ((-a, z0), (a, z0 - .003), (a + .02, z1), (-a, z1)), .013 + o, mat, "torso", n=2)
    def cuffs(g, t, o, mat, wide=.018):  # barra da manga virada, com espessura
        sleeves(g, [(t - .004, o - .005), (t, o + .0035), (t + wide, o + .0045), (t + wide + .003, o - .005)], mat, None, cap=(0, .025))
    def rib(g, mat, o=.012):  # gola careca
        g.surf(torso_pt, [(1.008, o - .004), (1.012, o + .006), (1.034, o + .009), (1.042, o - .002)], mat, "torso", n=12)  # mesmos angulos da camisa: borda sem serrilha
    def pocket(g, c, z0, z1, w, o, mat, flap=None, dz=.003):
        panel(g, torso_pt, ((c - w, z0 + dz), (c + w * .9, z0 - dz), (c + w, z1), (c - w * 1.05, z1 + dz)), o, mat, "torso", n=2)
        if flap: panel(g, torso_pt, ((c - w * 1.15, z1 - .018), (c + w * 1.12, z1 - .021), (c + w * 1.12, z1 + .005), (c - w * 1.15, z1 + .008)), o + .004, flap, "torso", thick=.012, n=2)

    g = Geo()  # camiseta: gola careca e manga aberta com barra
    g.trunk(base(.013) + [(1.030, .010), (1.020, -.016)], "t0.p_camiseta2", sleeve=[(ARM_T0, .016), (.112, .017), (.142, .019)])
    shape(g, loose)
    cuffs(g, .134, .018, "t1.cloth", .012)
    rib(g, "t1.cloth")
    top("camiseta", "Camiseta", g, ["#f4efe4", "#e3dccb"], T + ("braco_alto", "ombro"))

    g = Geo()  # camisa de explorador: dois bolsos com aba, ombreiras e manga dobrada
    g.trunk(base(.015) + [(1.030, .011), (1.020, -.016)], "t0.p_explorador", sleeve=[(ARM_T0, .017), (.112, .019), (.146, .021)])
    shape(g, loose)
    cuffs(g, .134, .020, "t1.cloth", .022)
    front(g, .11, .70, 1.004, "t0.cloth", .008)
    for z in (.735, .795, .855, .915): button(g, torso_pt(.01, z, .021), "t2.wood")
    for s in (1, -1):
        pocket(g, s * .44, .835 + .002 * s, .915, .18, .0215, "t0.cloth", "t0.cloth")
        button(g, torso_pt(s * .44, .905, .0265), "t2.wood", .007, d=V((s * .4, -.9, 0)))
    collar(g, "t0.cloth")
    top("explorador", "Camisa de explorador", g, ["#c98a4b", "#f0e2c0", "#6b4128"], T + ("braco_alto", "ombro"), tuck=.009)

    g = Geo()  # blusa: manga bufante franzida no punho e gola redonda
    g.trunk(base(.013) + [(1.030, .010), (1.020, -.016)], "t0.p_blusa", cap=.01, sleeve=[(ARM_T0, .020), (.100, .028), (.118, .030), (.136, .022), (.146, .013)])
    shape(g, lambda p, t: loose(p, t) if t == "torso" else V((0, .0035 * math.sin(p.y * 160 + p.z * 60), .0035 * math.sin(p.y * 210))) if t == "arm" else (0, 0, 0))
    cuffs(g, .144, .014, "t1.cloth", .012)
    front(g, .07, .70, 1.004, "t0.cloth", .005)
    for z in (.72, .775, .83, .885, .94): button(g, torso_pt(0, z, .0175), "t1.wood", .007)
    collar(g, "t1.cloth", 7, back=.040, round_=True)
    top("blusa", "Blusa bufante", g, ["#fbf6ec", "#f6ead4"], T + ("braco_alto", "ombro"))

    g = Geo()  # nasce da propria pele: tecido fino, sem volume sobrando
    g.surf(skin_pt, [(.765, .002), (.772, .007), (.805, .007), (.835, .007), (.850, .008), (.865, .008), (.880, .008), (.895, .007), (.925, .007), (.932, .002)], "t0.knit", "cling", n=40)
    g.surf(skin_pt, [(.758, .002), (.764, .010), (.784, .010), (.790, .002)], "t1.cloth", "cling", n=24)
    g.surf(skin_pt, [(.912, .002), (.916, .010), (.934, .010), (.938, .002)], "t1.cloth", "cling", n=24)
    top("faixa", "Top faixa", g, ["#b9707c", "#a35c6b"], ("sob_top",))

    g = Geo()  # sueter de tranca: largo, com punho, barra e gola em canelado
    g.trunk([(.555, .021), (.575, .028), (.64, .028), (.68, .025), (.72, .021), (.78, .018), (.825, .017), *((z, .016) for z in HOLE), (1.01, .015), (1.03, .012)], "t0.p_sueter",
            sleeve=[(ARM_T0, .019), (.12, .020), (.155, .020), (.18, .021), (.21, .019), (.25, .021), (.285, .023), (.312, .019)])
    shape(g, lambda p, t: swell(p, (40, .61, 26, .03, .006), (-35, .77, 24, .04, .005), (155, .61, 30, .03, .006)) if t == "torso" else (0, 0, 0))
    torso_shell(g, [(.532, .018), (.536, .025), (.568, .029), (.578, .023)], "t1.canelado", cap=(.03, 0), n=16)
    sleeves(g, [(.296, .018), (.300, .025), (.332, .026), (.337, .017)], "t1.canelado", None, cap=(0, .01), n=10)
    g.surf(torso_pt, [(1.004, .014), (1.016, .023), (1.040, .024), (1.054, .020), (1.058, .010)], "t1.canelado", "torso", n=16)
    top("sueter", "Suéter", g, ["#4f8a8b", "#f0dfbf"], T + ("quadril", "ombro", "braco_alto", "braco_baixo", "antebraco", "cos", "cinto"), tuck=.013)

    def scoop(p, t):  # a borda desce no meio e embaixo do braco; as alcas nascem dos quatro pontos altos
        c = V((0, -.008, p.z))
        hit = BODY.ray_cast(c, (p - c).normalized(), (p - c).length)[0]  # do peito para cima encosta na pele, sem borda solta
        rest = (hit + (p - c).normalized() * (.014 if p.z < .95 else .002) - p) * smooth(.83, .92, p.z) if hit else V()
        if p.z < .93: return V(loose(p, t)) + rest
        a = abs(math.degrees(math.atan2(p.x, -p.y)))
        near = min(abs(a - 41), abs(a - 139))
        return rest + V((0, 0, -.005 if a < 20 else -.004 if a > 160 else -.012 if near > 30 else 0))
    # alca que nasce larga da frente, afina no ombro e alarga de novo nas costas: decote e cava saem em curva
    arch = [(.073, -.125, .928, .023), (.076, -.112, .945, .023), (.081, -.070, .990, .019), (.083, -.010, 1.02, .017), (.081, .050, .985, .019), (.075, .085, .945, .023), (.073, .092, .928, .023)]
    g = Geo()
    lev = base(.013)[:-2] + [(.946, .012), (.954, .009)]
    g.trunk(lev, "t0.p_marinheira", cap=.03)
    shape(g, scoop)
    ribbon(g, arch, "t0.plain", tree_of(), .0060)
    top("regata", "Regata marinheira", g, ["#f3e9d6"], T[:1])

    g = Geo()  # polo usada para fora da calca: larga na barra, mangas abertas
    g.trunk([(.592, .022), (.602, .026), (.632, .026), (.655, .0255), (.680, .0245), (.705, .0225), (.735, .019), (.78, .015), (.825, .014), *((z, .014) for z in HOLE), (1.01, .012), (1.030, .008), (1.020, -.016)],
            "t0.p_polo", cap=.05, sleeve=[(ARM_T0, .016), (.112, .018), (.146, .021)])
    shape(g, lambda p, t: swell(p, (38, .66, 26, .05, .006), (-30, .70, 22, .05, .005), (150, .66, 30, .06, .007), (-160, .72, 24, .05, .005))
          + V((0, 0, (.007 * math.sin(3 * math.atan2(p.x, -p.y) + .6) - .006 * smooth(0, .1, p.y)) * smooth(.64, .60, p.z))) if t == "torso" else (0, 0, 0))
    cuffs(g, .140, .020, "t1.cloth")
    front(g, .06, .867, .985, "t0.cloth")
    for z in (.942, .910, .880): button(g, torso_pt(.02, z, .0195), "t2.plain")
    pocket(g, .43, .836, .918, .18, .0225, "t0.cloth")
    panel(g, torso_pt, ((.23, .906), (.63, .900), (.63, .921), (.23, .928)), .0255, "t0.cloth", "torso", thick=.012, n=2)
    collar(g, "t1.cloth")
    top("gola_botao", "Camisa polo", g, ["#93a24e", "#e9dfbf", "#f4ead0"], T + ("braco_alto", "ombro", "cos"), tuck=.012,
        extra={"com_cinto": lambda p, t: V((p.x, p.y, 0)).normalized() * -.017 * math.exp(-((p.z - .679) / .035) ** 2) if t == "torso" else (0, 0, 0)})

    g = Geo()
    g.trunk(lev, "t0.p_regata2", cap=.03)
    shape(g, scoop)
    ribbon(g, arch, "t0.plain", tree_of(), .0060)
    for z in (.905, .875): button(g, torso_pt(0, z, .014), "t0.wood", .006)
    top("regata_lisa", "Regata lisa", g, ["#efe6cf"], T[:1])


# ================================================================ roupas de baixo
def legs_shell(g, levels, mat, group="roupa", n=8, **kw):
    for s in (1, -1): g.surf(LEGS[s], levels, mat, "leg", n=n, group=group, **kw)


def waist(g, mat, o=.012, z0=.655, z1=.700):
    torso_shell(g, [(z0, o - .006), (z0 + .004, o + .004), (z1 - .004, o + .004), (z1, -.003)], mat)


def bottom(id_, label, g, colors, hides, **kw): item("baixo", id_, label, g, colors, hides, bvh=BODY, **kw)


TROUSERS = lambda p, tag: 18 if p.z > .615 else 0  # o cos some embaixo de blusa usada para fora


def hip_sq(z):
    """Perto do cos a saia e quase quadrada como o tronco; na barra arredonda."""
    return 2.1 + 1.0 * smooth(.66, .50, z)


def skirt_pt(a, z, rx, ry):
    """Ate o cos a saia e o proprio tronco um pouco folgado; para baixo abre ate (rx, ry)."""
    s, c = sup(a, hip_sq(z))
    flare = V((rx * s, -.008 - ry * c, z))
    return torso_pt(a, z, .012).lerp(flare, smooth(.69, .53, z))


def drape(a, z):
    """Ondas do pano que cresce para a barra, de larguras diferentes."""
    return .011 * smooth(.62, .30, z) * (math.sin(7 * a + .6) + .6 * math.sin(11 * a + 2.1) + .4 * math.sin(4 * a))


def skirt(g, levels, mat, n=16, tag="skirt", waves=0, **kw):
    ang = [2 * PI * (i + .5) / n for i in range(n)]
    g.rings([[skirt_pt(a, z, rx + waves * drape(a, z), ry + waves * drape(a, z)) for a in ang] for z, rx, ry in levels], mat, tag, **kw)


def waistband(g, mat, n=36, z0=.668, z1=.712):
    """Cos das saias: mesmos angulos da saia, para as facetas coincidirem."""
    torso_shell(g, [(z0, .010), (z0 + .004, .019), (z1 - .004, .019), (z1, .004)], mat, n=n, phase=.5)


def build_bottoms():
    hip = lambda o: [(SPLIT_Z, o + .001), (.56, o + .002), (.64, o + .001), (.68, o)]
    def loops(g, mat, angs=(28, 95, 152)):  # passantes do cos
        for d in (*angs, *(-a for a in angs)):
            a = math.radians(d)
            n = (torso_pt(a, .68, .1) - torso_pt(a, .68, 0)).normalized()
            g.tube([torso_pt(a, z, o) for z, o in ((.653, .013), (.661, .0175), (.688, .0175), (.697, .008))], [(.008, .003)] * 4, mat, "torso", n=4, up=[n] * 4)
    def back_pockets(g, mat, flap, o=.0185):
        for s, dz in ((1, 0), (-1, .004)):
            c = PI - s * .50
            panel(g, torso_pt, ((c - .25, .560 + dz), (c + .25, .564 - dz), (c + .29, .632), (c - .29, .635)), o, mat, "torso", n=2)
            panel(g, torso_pt, ((c - .30, .620), (c + .30, .617), (c + .30, .634), (c - .30, .637)), o + .003, flap, "torso", thick=.012, n=2)
    def roll(g, z0, z1, o, mat, tag="leg", sway=.004):  # barra virada, um pouco torta
        for s in (1, -1):
            g.surf(lambda th, z, q, s=s: LEGS[s](th, z + sway * math.sin(th + s), q), [(z1 + .003, o - .008), (z1, o), (z0, o + .003), (z0 - .004, o - .008)], mat, tag, n=10, cap=(0, .02))
    knees = lambda p, t: V((0, -.003 * math.exp(-((p.z - .30) / .035) ** 2) * (p.y < -.04), .004 * math.sin(9 * p.y / .09 + (2 if p.x > 0 else 0)) * smooth(.27, .20, p.z))) if t == "leg" else (0, 0, 0)

    g = Geo()  # calca de explorador: bolso com aba na coxa e pano sobrando sobre a bota
    g.trunk(hip(.012), "t0.p_calca", legs=[(.41, .013), (.35, .014), (.30, .014), (.262, .012), (.215, .014), (.175, .015), (.140, .022), (.118, .024)])
    shape(g, knees)
    waist(g, "t0.cloth", .012, .655, .702)
    loops(g, "t0.cloth")
    for s in (1, -1):
        c, d = s * 1.25, .003 * s
        panel(g, LEGS[s], ((c - .42, .335 + d), (c + .42, .333 - d), (c + .44, .412), (c - .44, .415)), .021, "t0.cloth", "leg", thick=.016, n=2)
        panel(g, LEGS[s], ((c - .48, .394), (c + .48, .391), (c + .48, .420), (c - .48, .424)), .025, "t0.cloth", "leg", thick=.016, n=2)
    back_pockets(g, "t0.cloth", "t0.cloth")
    bottom("calca", "Calça", g, ["#8a5a3a"], ("quadril", "coxa_alta", "coxa", "canela", "tornozelo", "cano"), region_fn=TROUSERS)

    g = Geo()
    g.trunk(hip(.012), "t0.p_short2", cap=.03, legs=[(.41, .014), (.378, .018), (.350, .022)])
    roll(g, .338, .372, .027, "t1.cloth", "thigh.*")
    waist(g, "t1.cloth")
    loops(g, "t0.cloth")
    back_pockets(g, "t0.cloth", "t1.cloth")
    bottom("bermuda", "Bermuda", g, ["#a9804f", "#8f6a3f"], ("quadril", "coxa_alta"), region_fn=TROUSERS)

    g = Geo()  # jeans: joelho marcado, pano sobrando na canela e barra virada duas vezes
    g.trunk(hip(.012), "t0.p_jeans2", cap=.03, legs=[(.41, .012), (.35, .012), (.30, .013), (.262, .011), (.225, .012), (.200, .011), (.172, .015), (.158, .018)])
    shape(g, knees)
    for s_ in (1, -1):
        tilt = lambda th, z, o, s_=s_: LEGS[s_](th, z + .005 * math.sin(th + s_), o)
        g.surf(tilt, [(.180, .015), (.177, .022), (.154, .028), (.124, .030), (.120, .020)], "t1.denim", "leg", n=10, cap=(0, .02))
    waist(g, "t0.denim", .012, .655, .702)
    loops(g, "t0.denim")
    button(g, torso_pt(0, .679, .016), "t2.plain", .010)
    back_pockets(g, "t0.denim", "t1.denim")
    panel(g, LEGS[1], ((-.42, .268), (.36, .274), (.40, .345), (-.36, .338)), .0185, "t1.denim", "leg", thick=.016, n=4)  # um remendo so
    bottom("jeans", "Jeans com barra", g, ["#4a5578", "#8d9bb8", "#d9a441"], ("quadril", "coxa_alta", "coxa", "canela", "tornozelo", "cano"), region_fn=TROUSERS)

    g = Geo()
    g.trunk(hip(.012), "t0.p_short2", cap=.03, legs=[(.43, .013), (.405, .016), (.385, .018)])
    roll(g, .372, .404, .023, "t0.cloth", "thigh.*")
    waist(g, "t0.cloth")
    loops(g, "t0.cloth")
    button(g, torso_pt(0, .679, .016), "t0.wood", .010)
    back_pockets(g, "t0.cloth", "t0.cloth")
    bottom("short", "Short", g, ["#a07c56"], ("quadril", "coxa_alta"), region_fn=TROUSERS)

    g = Geo()  # macacao: peitilho com bolso, alcas inteiras que se juntam nas costas
    g.trunk([(SPLIT_Z, .015), (.56, .017), (.64, .020), (.70, .025), (.728, .023)], "t0.p_macacao2", cap=.03,
            legs=[(.40, .016), (.35, .016), (.30, .016), (.262, .014), (.225, .015), (.195, .014), (.155, .018)])
    shape(g, knees)
    roll(g, .124, .166, .026, "t1.denim")
    under = tree_of(SHIRT)
    panel(g, torso_pt, ((-.74, .70), (.74, .70), (.60, .902), (-.60, .905)), .025, "t0.denim", "torso", .016, 4)
    panel(g, torso_pt, ((-.63, .886), (.63, .883), (.61, .910), (-.61, .913)), .029, "t1.denim", "torso", .018, 4)
    panel(g, torso_pt, ((-.32, .752), (.33, .749), (.36, .842), (-.35, .845)), .031, "t1.denim", "torso", .014, 2)
    panel(g, torso_pt, ((PI - .62, .70), (PI + .62, .70), (PI + .36, .812), (PI - .36, .812)), .027, "t0.denim", "torso", .018, 4)
    ribbon(g, [(.070, -.130, .885, .015), (.076, -.118, .935, .014), (.080, -.065, .995, .014), (.080, .000, 1.02, .014), (.073, .060, .985, .014), (.056, .090, .915, .014), (.036, .095, .845, .014), (.024, .095, .795, .014)], "t0.denim", under, .011, .013, tag="roupa")
    for s in (1, -1):
        button(g, torso_pt(s * .52, .897, .031), "t2.plain", .013, d=V((s * .25, -.97, 0)))
        panel(g, torso_pt, ((s * 1.10 - .30, .535), (s * 1.10 + .30, .532), (s * 1.10 + .30, .612), (s * 1.10 - .30, .618)), .026, "t1.denim", "torso", .016, 2)
    panel(g, LEGS[1], ((-.40, .262), (.36, .268), (.38, .342), (-.38, .336)), .0215, "t1.denim", "leg", .018, 4)
    panel(g, LEGS[-1], ((-.42, .270), (.40, .262), (.38, .330), (-.40, .340)), .0215, "t1.denim", "leg", .018, 4)
    bottom("macacao", "Macacão jeans", g, ["#5b8fcf", "#7fb0e2", "#e8c35a"], ("quadril", "coxa_alta", "coxa", "canela", "tornozelo", "cano", "barra"), extra={"sobre_pele": lambda p, t: V(bare(p, t)) * .5})

    g = Geo()  # saia longa franzida com avental
    L = [(.705, .160, .118), (.66, .166, .120), (.62, .173, .122), (.58, .180, .125), (.46, .196, .146), (.32, .208, .172), (.185, .217, .184)]
    N_ = 36
    skirt(g, L, "t0.cloth", N_, cap=(0, .08), waves=1)
    skirt(g, [(.232, .216, .180), (.228, .219, .183), (.186, .222, .189), (.181, .217, .184)], "t2.cloth", N_, cap=(0, .02), waves=1)
    prof = sorted(L)
    def sk(th, z, o):
        rx, ry = lerp_profile(prof, z)
        w = drape(th, z)
        p = skirt_pt(th, z, rx + w, ry + w)
        return p + V((p.x, p.y + .008, 0)).normalized() * o
    g.patch(sk, -.92, .92, .315, .700, .018, "t1.cloth", "skirt", nu=12, nv=6, thick=.016, taper=.1)
    g.patch(sk, -.95, .95, .296, .326, .022, "t2.cloth", "skirt", nu=12, nv=1, thick=.018)
    panel(g, sk, ((.18, .47), (.52, .465), (.54, .565), (.17, .572)), .023, "t1.cloth", "skirt", .014, 3)  # um bolso so
    panel(g, sk, ((.16, .556), (.55, .550), (.55, .570), (.16, .578)), .026, "t2.cloth", "skirt", .014, 3)
    waistband(g, "t1.cloth")
    for s in (1, -1):
        g.tube([sk(PI - s * .04, .695, .016), sk(PI - s * .18, .715, .018), sk(PI - s * .32, .702, .014)], [(.010, .010), (.030, .012), (.020, .010)], "t1.cloth", "pelvis", n=6, up=V((0, 1, 0)))
        g.tube([sk(PI - s * a, z - .02 * (s > 0) * (z < .6), o + .004) for a, z, o in ((.05, .690, .014), (.08, .660, .009), (.11, .630, .007), (.15, .570, .006), (.20, .500, .006))], [(.012, .007), (.015, .007), (.018, .007), (.022, .006), (.026, .006)], "t1.cloth", "skirt", n=6, up=V((0, 1, 0)))
    bottom("saia_avental", "Saia com avental", g, ["#6b5a52", "#d8c6a4", "#b8423f"], ("barra", "quadril", "coxa_alta", "coxa"))

    g = Geo()  # saia floral de amarrar: barra em ondas e no do lado
    F = [(.700, .158, .117), (.655, .164, .119), (.62, .171, .121), (.58, .179, .124), (.48, .193, .130), (.392, .201, .137), (.384, .200, .136)]
    skirt(g, F, "t0.floral", 32, cap=(0, .06), tile=.55, waves=.8)
    waistband(g, "t1.cloth")
    k = skirt_pt(.95, .688, .16, .12) + V((.012, -.011, 0))
    g.ball(k, .015, "t1.cloth", "pelvis", n=8, m=5, squash=(1, 1, .8))
    for dx, dz, w in ((.020, -.075, .013), (-.006, -.098, .015)):
        g.tube([k, k + V((dx * .7 + .010, -.010, dz * .5)), k + V((dx + .014, -.012, dz))], [(.007, .005), (w * .8, .004), (w, .003)], "t1.cloth", "pelvis", n=6, up=V((.6, -.8, 0)))
    bottom("saia_floral", "Saia floral", g, ["#ffffff", "#2f5a4a"], ("barra", "quadril", "coxa_alta"))

    g = Geo()  # pregas deitadas: cada uma tem face larga, vinco e volta por baixo
    pleats, rs = 16, []
    for z, r, ry, pl in ((.700, .157, .117, .000), (.655, .164, .120, .003), (.61, .173, .123, .006), (.55, .183, .127, .009), (.45, .198, .134, .013), (.350, .210, .143, .016), (.343, .209, .142, .014)):
        ring = []
        for k in range(pleats):
            for u, o in ((0, 1.0), (.72, .15), (.90, -1.0)):
                a = 2 * PI * (k + u) / pleats
                low = .006 * math.sin(2 * a + 1) * smooth(.45, .34, z)
                ring.append(skirt_pt(a, z + low, r + o * pl, ry + o * pl))
        rs.append(ring)
    g.rings(rs, "t0.tartan", "skirt", cap=(0, .06), tile=.33)
    waistband(g, "t1.cloth")
    bottom("saia_pregas", "Saia de pregas", g, ["#a8424a", "#5a2730"], ("barra", "quadril", "coxa_alta"))


# ================================================================ sapatos
def build_shoes():
    sh = lambda id_, label, g, colors, hides=("pe",), **kw: item("pes", id_, label, g, colors, (*hides, "sola"), bvh=BODY, **kw)
    def sole(g, s, off, h, mat): g.rings(foot_rings(s, off, top=h), mat, "foot")
    def laces(g, s, mat, off):  # cadarco cruzado que deita no peito do pe, com laco
        def on(x, y, o=.003):
            k = next(i for i in range(len(FOOT) - 1) if FOOT[i + 1][0] <= y <= FOOT[i][0])
            t = (FOOT[k][0] - y) / (FOOT[k][0] - FOOT[k + 1][0])
            w, h = (FOOT[k][n] * (1 - t) + FOOT[k + 1][n] * t + off for n in (1, 2))
            return on_foot(s, x, y, h + .004 - (.04 * h + .004) * min(1, abs(x) / (w * .6)) + o)
        for y, t in ((-.158, .004), (-.134, -.004)): g.tube([on(-.034, y + t), on(0, y, .004), on(.034, y - t)], .0052, mat, "foot", n=5)
        for q in (1, -1): g.tube([on(0, -.108, .008), on(.022 * q, -.100, .010), on(.044 * q, -.106, .007), on(.026 * q, -.120, .008), on(0, -.110, .008)], [.0045, .006, .006, .0055, .0045], mat, "foot", n=5)
    def lace(g, s, y, z, mat): g.tube([on_foot(s, -.030, y, z), on_foot(s, 0, y - .004, z + .008), on_foot(s, .030, y, z)], .0048, mat, "foot", n=5)
    g = Geo()
    for s in (1, -1):
        g.rings(foot_rings(s, .012, .012), "t0.leather", "foot", group="bota%d" % s)
        g.surf(LEGS[s], [(.05, .012), (.10, .010), (.146, .009), (.195, .009), (.228, .015)], "t0.leather", "leg", n=8, group="bota%d" % s, cap=(0, .02))
        g.surf(LEGS[s], [(.205, .012), (.210, .018), (.240, .018), (.245, .012)], "t2.cloth", "leg", n=8, cap=(0, .02))
        sole(g, s, .020, .022, "t1.leather")
        g.rings(foot_rings(s, .0165, .012)[4:], "t0.leather", "foot", cap=(-.004, 0))  # biqueira
        g.rings([[on_foot(s, x, y, z) for x, z in ((-.056 - o, 0), (.056 + o, 0), (.056 + o, .034), (-.056 - o, .034))] for y, o in ((.128, -.006), (.110, .004), (.045, .012))], "t1.leather", "foot")  # salto
        laces(g, s, "t2.plain", .012)
    sh("botas", "Botas", g, ["#8a5230", "#4a2f22", "#dfe6ea"], ("pe", "tornozelo"), region_fn=lambda p, tag: 11 if p.z > .19 else 0)

    g = Geo()
    for s in (1, -1):
        g.rings(foot_rings(s, .012, .014)[2:], "t0.leather", "foot")
        sole(g, s, .018, .026, "t1.wood")
        g.tube([on_foot(s, -.082, -.080, .112), on_foot(s, -.048, -.080, .140), on_foot(s, .048, -.080, .140), on_foot(s, .082, -.080, .112)], [(.012, .005)] * 4, "t1.wood", "foot", n=4)
    sh("tamancos", "Tamancos", g, ["#d9b24c", "#8a6230"], ())

    g = Geo()  # tiras moldadas no pe
    for s in (1, -1): sole(g, s, .012, .018, "t0.leather")
    def foot_band(s, y0, y1, mat, h=.009):  # tira que abraca o pe: segue as mesmas secoes do sapato
        rs, FOOT = [], nb.BAND
        for y, o in ((y0, -.004), (y0, h - .002), ((y0 + y1) / 2, h), (y1, h - .002), (y1, -.004)):
            k = next(i for i in range(len(FOOT) - 1) if FOOT[i + 1][0] <= y <= FOOT[i][0])
            t = (FOOT[k][0] - y) / (FOOT[k][0] - FOOT[k + 1][0])
            w, top = (FOOT[k][n] * (1 - t) + FOOT[k + 1][n] * t + o for n in (1, 2))
            rs.append([on_foot(s, x, y, z) for x, z in ((-w * .94, .006), (-w, top * .5), (-w * .60, top * .96), (0, top + .004), (w * .60, top * .96), (w, top * .5), (w * .94, .006))])
        g.rings(rs, mat, "foot")
    for s in (1, -1):
        foot_band(s, -.104, -.138, "t1.leather")
        foot_band(s, -.050, -.082, "t1.leather")
    for s in (1, -1):  # tornozeleira
        g.surf(LEGS[s], [(.126, .003), (.129, .012), (.147, .010), (.150, .001)], "t1.leather", "foot", n=8)
        button(g, LEGS[s](1.2 * s, .138, .012), "t0.plain", .007, "foot", V((s, 0, 0)))
    sh("sandalias", "Sandálias", g, ["#4a3630", "#5c443c"], ())

    g = Geo()  # tenis de lona: biqueira e sola de borracha, lingueta, cadarco cruzado
    for s in (1, -1):
        g.rings(foot_rings(s, .009, .010), "t0.cloth", "foot", group="t%d" % s)
        g.surf(LEGS[s], [(.043, .0085), (.088, .011), (.134, .010)], "t0.cloth", "foot", n=10, group="t%d" % s, cap=(0, .015))
        sole(g, s, .014, .026, "t1.plain")
        g.rings(foot_rings(s, .0165, top=.044)[4:], "t1.plain", "foot")
        laces(g, s, "t1.plain", .009)
        g.surf(LEGS[s], [(.110, .002), (.150, .003), (.174, .002)], "t1.canelado", "shin.*", n=10)  # cano da meia: nunca deixa buraco dentro da calca
        g.surf(LEGS[s], [(.126, .008), (.130, .015), (.152, .0125), (.156, .019), (.174, .019), (.178, .004)], "t1.canelado", "leg", n=12)  # meia dobrada
    sh("tenis", "Tênis", g, ["#c94f43", "#f4efe4"], region_fn=lambda p, tag: 11 if tag == "leg" else 0)  # a meia some sob calca comprida


# ================================================================ acessorios
def build_extras():
    Y = V((0, 1, 0))
    nk = lambda id_, label, g, colors: item("pescoco", id_, label, g, colors, bvh=BODY)
    def scarf_ring(g, mat): g.surf(torso_pt, [(1.000, .030), (1.014, .046), (1.044, .046), (1.062, .026)], mat, "torso", n=12)
    g = Geo()
    scarf_ring(g, "t0.cloth")
    shape(g, lambda p, t: (0, 0, .006 * math.sin(3 * math.atan2(p.x, -p.y))))
    for s in (1, -1):
        strap(g, [(s * .004, -.12, 1.000), (s * .026, -.14, .970), (s * .040, -.15, .918)], [(.016, .010), (.030, .010), (.008, .006)], "t0.cloth", .024)
    g.ball(on_body((0, -.12, 1.006), .034), .021, "t0.cloth", "chest", n=6, m=4)
    nk("bandana", "Lenço no pescoço", g, ["#4e8a52"])
    g = Geo()
    c = on_body((0, -.13, .985), .026)
    for s in (1, -1):
        g.tube([c, c + V((s * .032, -.004, .010)), c + V((s * .062, 0, .006))], [(.010, .010), (.024, .014), (.030, .010)], "t0.cloth", "chest", n=6, up=Y)
        g.tube([c, c + V((s * .016, -.006, -.040)), c + V((s * .026, -.008, -.075))], [(.010, .007), (.015, .007), (.018, .005)], "t0.cloth", "chest", n=6, up=Y)
    g.ball(c + V((0, -.006, 0)), .016, "t0.cloth", "chest", n=6, m=4)
    nk("laco", "Laço", g, ["#c8383f"])
    g = Geo()
    scarf_ring(g, "t0.knit")
    strap(g, [(.050, -.11, 1.015), (.062, -.14, .960), (.064, -.15, .860), (.062, -.15, .780)], [(.026, .012), (.034, .012), (.036, .011), (.037, .010)], "t0.knit", .030)
    strap(g, [(.062, -.15, .800), (.061, -.15, .765)], [(.040, .014), (.041, .013)], "t1.knit", .031, cuts=1)
    for k in range(4):  # franja
        x = .040 + .014 * k
        strap(g, [(x, -.15, .768), (x + .003 * (k - 1), -.15, .738 - .005 * (k % 2))], (.0055, .005), "t1.cloth", .031, cuts=1)
    nk("cachecol", "Cachecol", g, ["#c8573f", "#f0dfbf"])

    ct = lambda id_, label, g, colors: item("cintura", id_, label, g, colors, bvh=BODY, region_fn=lambda p, tag: 19,  # some embaixo do sueter
        extra={"sobre_saia": lambda p, t: V((p.x, p.y + .010, 0)).normalized() * .014 + V((0, 0, .012))})  # cobre o cos da saia e do macacao
    def belt(g):
        torso_shell(g, [(.655, .018), (.659, .0245), (.697, .0245), (.701, .000)], "t0.leather")
        c = torso_pt(0, .678, .0245)  # fivela macica de cantos cortados, com o couro no meio
        def plate(w, h, y0, y1, mat, k=.006):
            rim = lambda w, h, y: [c + V((x, y, z)) for x, z in ((-w + k, -h), (w - k, -h), (w, -h + k), (w, h - k), (w - k, h), (-w + k, h), (-w, h - k), (-w, -h + k))]
            g.rings([rim(w, h, y0), rim(w, h, y1 + .002), rim(w - .002, h - .002, y1)], mat, "fivela")
        plate(.034, .027, .012, -.008, "t1.plain")
        plate(.021, .015, .004, -.0105, "t0.leather", .003)
        plate(.0045, .017, .004, -.0135, "t1.plain", .001)
    g = Geo(); belt(g); ct("cinto", "Cinto", g, ["#5a3826", "#e2b64c"])
    g = Geo(); belt(g)
    for k in range(3):  # corda enrolada
        r = .062 - .006 * k
        c = V((.188 + .012 * k, -.060, .600 - .006 * k))
        pts = [c + V((.10 * r * math.sin(a), r * math.sin(a), r * 1.25 * math.cos(a))) for a in [2 * PI * i / 10 for i in range(11)]]
        g.tube(pts, .011, "t2.rope", "pelvis", n=5, up=V((1, 0, 0)), tile=.06)
    g.patch(torso_pt, -1.45, -.85, .575, .668, .052, "t0.leather", "torso", nu=2, nv=2, thick=.040)
    g.patch(torso_pt, -1.48, -.82, .638, .675, .057, "t0.leather", "torso", nu=2, nv=1, thick=.040)
    ct("cinto_corda", "Cinto com corda", g, ["#5a3826", "#e2b64c", "#e0c48c"])

    g = Geo()  # oculos
    for s in (1, -1):
        c = V((s * .072, -.205, 1.228))
        pts = []
        for i in range(11):
            a = 2 * PI * i / 10
            pts.append(c + V((.046 * math.cos(a), .020 * max(0, math.cos(a) * s), .042 * math.sin(a))))
        g.tube(pts, .0065, "t0.plain", "head", n=5, up=Y)
        g.tube([(s * .116, -.186, 1.232), (s * .186, -.110, 1.232), (s * .204, .020, 1.228)], .006, "t0.plain", "head", n=5)
    g.tube([(-.028, -.206, 1.232), (0, -.214, 1.238), (.028, -.206, 1.232)], .006, "t0.plain", "head", n=5)
    item("rosto", "oculos", "Óculos redondos", g, ["#5a3826"], shapes=(), bvh=SKULL)

    g = Geo()  # mochila
    def bx(w, y0, y1, z0, z1, k=.8):
        oct_ = ((-k, 0), (k, 0), (1, .15), (1, .85), (k, 1), (-k, 1), (-1, .85), (-1, .15))
        return [[V((w * a, y - .028, z0 + (z1 - z0) * b)) for a, b in oct_] for y in (y0, y1)]
    r0, r1 = bx(.130, .118, .215, .66, .985)
    r2 = [p.lerp(V((0, .212, .82)), .12) + V((0, .018, 0)) for p in r1]
    g.rings([r0, r1, r2], "t0.cloth", "chest")
    g.rings(bx(.088, .20, .268, .68, .815), "t1.leather", "chest")
    g.rings(bx(.134, .16, .246, .885, .995), "t1.leather", "chest")
    g.tube([(-.155, .137, 1.022), (.155, .137, 1.022)], .042, "t2.stripes", "chest", n=8, up=Y, tile=.12)
    # alcas inteiras: saem de cima da mochila, passam pelo ombro, descem no peito e voltam por baixo do braco
    ribbon(g, [(.072, .125, .955, .017), (.082, .075, 1.00, .019), (.088, .005, 1.03, .020), (.092, -.070, 1.00, .020), (.104, -.115, .930, .019), (.114, -.115, .865, .018), (.130, -.100, .805, .014),
               (.152, -.060, .768, .011), (.160, .000, .745, .011), (.135, .070, .735, .011), (.100, .130, .725, .011)], "t1.leather", tree_of(SHIRT), .013, .015, tag="roupa")
    item("costas", "mochila", "Mochila", g, ["#7d8a4e", "#8a5a3a", "#c8573f"], bvh=BODY, extra={"sobre_pele": bare})


def bare(p, tag):
    """Sem manga por baixo a alca desce ate a pele do ombro."""
    if tag != "roupa": return (0, 0, 0)
    return -MOLD["tree"].find_nearest(p)[1] * .012 * smooth(.93, .97, p.z)


SHIRT = Geo()  # molde de camisa: alcas de macacao e mochila se apoiam nele e servem por cima de qualquer peca
SHIRT.trunk([(.56, .014), (.69, .014), (.78, .015), (.825, .015), *((z, .015) for z in HOLE), (1.01, .014), (1.03, .011)], "x", sleeve=[(ARM_T0, .017), (.13, .019)])
set_mold(SHIRT.solids[0])
build_hair(); build_beards(); build_hats(); build_tops(); build_bottoms(); build_shoes(); build_extras()
anims.build(rig)

tris = {ob.name: len(ob.data.polygons) for ob in bpy.data.objects if ob.type == "MESH"}
for c in CATALOG: c["tris"] = tris[f'{c["slot"]}__{c["id"]}']
with open(os.path.join(OUT, "catalog.json"), "w", encoding="utf-8") as fh:
    json.dump({"regions": REGIONS, "items": CATALOG}, fh, ensure_ascii=False, indent=1)
print("TRIS", tris)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "characters.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "character_library.glb"), export_format="GLB", export_yup=True,
                          export_animations=True, export_animation_mode="ACTIONS", export_morph=True, export_morph_normal=True,
                          export_skins=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_apply=False,
                          export_optimize_animation_size=False, export_morph_animation=False)
print("EXPORT_OK", len(CATALOG))
