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

OUT = os.path.join(ROOT, "..", "game", "assets")
bpy.ops.wm.read_factory_settings(use_empty=True)
rig = make_armature()
CATALOG = []
PI = math.pi
LEGS = {1: leg_pt(1), -1: leg_pt(-1)}
ARMS = {1: arm_pt(1), -1: arm_pt(-1)}

# regioes do corpo que uma roupa pode esconder (bit = indice)
REGIONS = ["nunca", "quadril", "tronco", "braco_alto", "braco_baixo", "antebraco", "mao", "coxa", "canela", "pe", "orelha", "cano", "barra", "peito", "ombro", "coxa_alta", "tornozelo", "sola"]


def body_region(p, tag):
    if tag in ("arm", "ombro"):
        q = V((abs(p.x), p.y, p.z)) - SHOULDER
        t = q.dot(ARM_DIR)
        return 3 if t < .115 else 4 if t < .17 else 5 if t < .30 else 0
    if tag == "hand.*": return 6
    if tag == "foot": return 17 if p.z < .004 else 9  # a sola some com qualquer sapato: era o z-fighting
    if tag == "orelha": return 10
    if tag == "torso" and p.z > .80 and abs(p.x) > .146: return 3  # axila: acompanha o braco
    if tag == "torso" and p.z >= .865:  # so o pescoco nunca some
        return 0 if p.z > 1 and math.hypot(p.x, p.y) < .060 else 13 if p.z < .945 else 14
    if p.z < .865 and tag in ("leg", "torso"):
        return 2 if p.z > .64 else 1 if p.z > .43 else 15 if p.z > .395 else 7 if p.z > .28 else 8 if p.z > .20 else 16 if p.z > .12 else 9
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


def build_body():
    """Corpo de referencia (Base_body.obj), com a panturrilha reta, encaixado no esqueleto."""
    g = Geo()
    parts = ref.load("Base_body")
    lo = lambda q, k: min(p[k] for p in q[0])
    right = [q for q in parts if lo(q, 0) > 0 and len(q[1]) in (16, 60, 134, 168)]  # o esquerdo e espelhado; sem a pulseira
    arm, leg, foot, hnd = (next(q for q in right if len(q[1]) == n) for n in (168, 134, 60, 16))
    turn = lambda c, s=1: lambda p: math.atan2((p.x - c) * s, -p.y) / (2 * PI)
    Z = V((0, 0, 1))
    px = lambda x, y: (x / 128, 1 - y / 96)  # telas pintadas: ver Paint em make_textures.py
    clamp = lambda a: min(.999, max(.001, a))  # nao invade o desenho vizinho na tela
    def add(verts, faces, planes, place, s, tag, mat, group, ang, height, uv):
        verts, faces = ref.cut([place(p) for p in verts], faces, planes)
        if tag == "arm":
            verts, faces = ref.cut(verts, faces, [(SHOULDER + ARM_DIR * (ELBOW_T + d), ARM_DIR) for d in (-.03, 0, .03)], tri=True)
        if tag == "leg":  # tres aneis no joelho, cortados na proporcao final para nao mudar a silhueta
            knee = [(V((0, 0, warp(V((LEG_X, 0, KNEE_Z + d)), "leg").z)), Z) for d in (.035, 0, -.035)]
            verts, faces = ref.cut([warp(p, "leg") for p in verts], faces, knee, tri=True)
            verts = [ref.unwarp(p, "leg") for p in verts]
        uvs = ref.wrap_uv(verts, faces, ang, height, uv)
        g.add([mirror(p, s) for p in verts], faces, uvs, mat, tag, group)
    for q, zs in ((max((q for q in parts if abs(lo(q, 0)) < .2 and len(q[1]) == 120), key=lambda q: lo(q, 2)), (.585, .64, .805, .865, .91, .945)),
                  (next(q for q in ref.load("Head_Male_001") if len(q[1]) == 64), (1.03,))):  # tronco e pescoco
        add(*q, [(V((0, 0, z)), Z) for z in zs], tuck_armpit, 1, "torso", "skin.p_pele", "corpo",
            lambda p: turn(0)(p) + .5, lambda p: p.z, lambda a, z: px(72 * clamp(a), (1.10 - z) * 80))
    u = V((-ARM_DIR.z, 0, ARM_DIR.x))
    along = lambda p: (p - SHOULDER).dot(ARM_DIR)
    round_arm = lambda p: math.atan2((p - SHOULDER).dot(u), -(p.y - SHOULDER.y)) / (2 * PI)
    for s in (1, -1):
        add(*arm, [(SHOULDER + ARM_DIR * t, ARM_DIR) for t in (.115, .30)], ref.place_limb("arm"), s, "arm", "skin.p_pele", "corpo",
            lambda p: round_arm(p) + .5, along, lambda a, t: px(80 + 32 * clamp(a), min(40, max(0, t) * 80)))
        add(*leg, [(V((0, 0, z)), Z) for z in (.43, .395, .20)], ref.place_leg, s, "leg", "skin.p_pele", "corpo",
            lambda p: turn(LEG_X)(p) + .125, lambda p: p.z, lambda a, z: px(40 * clamp(a), 48 + (.50 - z) * 96))
        add(*foot, [], ref.place_foot, s, "foot", "skin", "corpo", turn(LEG_X), lambda p: p.z, lambda a, z: (a, z / TILE))
        vs, fs = [ref.place_limb("hand")(p) for p in hnd[0]], hnd[1]
        g.add([mirror(p, s) for p in vs], fs, ref.hand_uv(vs, fs), "skin.p_mao", "hand.*")
    finish(g, "base__corpo", rig, region_fn=body_region, sharp=80)


def build_head(src, name):
    """Cabeca de referencia. Os olhos em relevo saem: o rosto e pintado pelo shader."""
    g = Geo()
    parts = ref.load(src)
    skull = next(q for q in parts if len(q[1]) == 188)
    verts = [ref.place_head(p) for p in skull[0]]
    g.add(verts, skull[1], [tuple((verts[i].x / TILE, verts[i].z / TILE) for i in f) for f in skull[1]], "skin", "head")
    for q in (q for q in parts if len(q[1]) == 2):  # a orelha e um plano: ganha espessura
        vs = [ref.place_head(p) for p in q[0]]
        a, b = q[1]
        ring = [next(i for i in a if i not in b)]
        rest = [i for i in a if i in b]
        ring = [ring[0], rest[0], next(i for i in b if i not in a), rest[1]]
        back = [V((p.x * .99, p.y + .016, p.z)) for p in vs]
        fs = [tuple(ring), tuple(i + 4 for i in reversed(ring))] + [(ring[k], ring[(k + 1) % 4], ring[(k + 1) % 4] + 4, ring[k] + 4) for k in range(4)]
        allv = vs + back
        g.add(allv, fs, [tuple((allv[i].x / TILE, allv[i].z / TILE) for i in f) for f in fs], "skin", "orelha", flat=True)
    ob = finish(g, name, rig, shapes=(), sharp=80, region_fn=body_region)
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
    """Achata o cabelo contra a cabeca acima da linha do chapeu."""
    if tag == "head.coque": return p.lerp(V((0, .10, 1.32)), .8)  # o coque some dentro do chapeu
    k = smooth(1.29, 1.345, p.z)
    if k <= 0: return p
    z = min(p.z, 1.472)
    rx, ry, cy = lerp_profile(HEAD, z)
    c = V((0, cy, z))
    d = V((p.x, p.y - cy, 0))
    r = math.sqrt((d.x / (rx + .010)) ** 2 + (d.y / (ry + .010)) ** 2)
    q = c + (d / r if r > 1 else d)
    q.z = min(p.z, 1.486)
    return p.lerp(q, k)


NO_FLATTEN = ("laco",)


def item(slot, id_, label, geo, colors=(), hides=(), shapes=SHAPES, bvh=None, **kw):
    """colors: cores padrao de t0, t1, t2."""
    finish(geo, f"{slot}__{id_}", rig, extra_bvh=bvh, shapes=shapes, **kw)
    entry = dict(slot=slot, id=id_, label=label, colors=list(colors), hide=sum(1 << REGIONS.index(h) for h in hides))
    if slot == "chapeu" and id_ not in NO_FLATTEN: entry["flattens_hair"] = True
    CATALOG.append(entry)


# ================================================================ cabelos
def cap(g, bottom, off=.016, mat="hair.hair", tag="head", n=20, levels=6, top_off=None, jag=0):
    """Touca de cabelo: bottom(theta) = altura da borda."""
    top_off = off if top_off is None else top_off
    cols = []
    for i in range(n):
        th = 2 * PI * i / n - PI
        zb = bottom(th) + (jag if i % 2 else 0)
        col = [head_pt(th, zb + .006, -.012)]
        for j in range(levels):
            t = (j / (levels - 1)) ** .85
            z = zb + (1.462 - zb) * t
            o = off * (.55 if j == 0 else 1) * (1 - t) + top_off * t
            col.append(head_pt(th, z, o) + V((0, 0, o * t)))
        cols.append(col)
    g.rings([[c[j] for c in cols] for j in range(levels + 1)], mat, tag, cap=(0, -(.012 + top_off * .4)))


def lock(g, pts, w, mat="hair.hair", tag="head", th=.5, n=6, up=None):
    """Mecha: larguras w ao longo de pts, achatada, voltada para fora da cabeca."""
    pts = [V(p) for p in pts]
    ups = [V((p.x, p.y, (p.z - 1.25) * .6)).normalized() for p in pts] if up is None else up
    g.tube(pts, [(x, x * th) for x in w], mat, tag, n=n, up=ups)


def H(th_deg, z, off): return head_pt(math.radians(th_deg), z, off)


def hairline(front, side, back, w=.62):
    """Altura da borda do cabelo em funcao do angulo."""
    def f(th):
        a = abs(th) / PI
        if a < .30: return front + (side - front) * smooth(.16, .30, a)
        return side + (back - side) * smooth(.36, w, a)
    return f


def hair(id_, label, g, hat_fn=under_hat, **kw): item("cabelo", id_, label, g, shapes=(), hat_fn=hat_fn, bvh=SKULL, sharp=50, grad=lambda p: .80 + .20 * smooth(1.00, 1.36, p.z), **kw)  # pontas mais escuras


def strand_pt(th, z, off):
    """Superficie do cabelo: segue a cabeca e, abaixo dela, cai reta."""
    p = head_pt(th, max(z, 1.235), off)
    if z < 1.235:
        k = min(1, (1.235 - z) / .40)
        p.x *= 1 - .16 * k * k
        p.y += .010 * k
        p.z = z
    return p


def mop(g, cols, top=.030, thick=.020, crown=(0, 0)):
    """Cabelo em um volume unico e facetado.
    cols: (angulo, altura da ponta, volume na ponta, volume no meio); crown desloca o redemoinho."""
    cols = sorted(cols)
    inner, rows = [[], []], [[] for _ in range(6)]
    for a, z, o0, o1 in cols:
        th = math.radians(a)
        inner[0].append(strand_pt(th, max(z + .02, 1.215), -.034))
        inner[1].append(strand_pt(th, z + .012, o0 - thick))
        for j, t in enumerate((0, .22, .48, .74, .92, 1)):
            h = z + (1.458 - z) * t
            o = o0 + (o1 - o0) * min(1, t / .48) if t < .48 else o1 + (top - o1) * (t - .48) / .52
            p = strand_pt(th, h, o) + V((0, 0, top * t * t))
            rows[j].append(p + V((crown[0], crown[1], 0)) * t ** 3)
    mid = sum(rows[-1], V()) / len(cols)
    for k, up in ((.66, .016), (.30, .026)):  # cupula
        rows.append([V((mid.x + (p.x - mid.x) * k, mid.y + (p.y - mid.y) * k, p.z + up)) for p in rows[5]])
    tag = ["hair" if abs(c[0]) > 100 else "head" for c in cols] * 10 + ["head", "head"]
    g.rings(inner + rows, "hair.hair", tag, cap=(0, .003))


def back(zs, o0=.016, o1=.034, start=118):
    """Colunas da nuca, espelhadas. zs: alturas da ponta, da lateral para o centro."""
    out = []
    for i, z in enumerate(zs):
        a = start + (180 - start) * i / (len(zs) - 1)
        out += [(a, z, o0, o1)] + ([(-a, z, o0, o1)] if a < 179 else [])
    return out


def both(*cols): return [(s * a, z, o0, o1) for a, z, o0, o1 in cols for s in (1, -1)]


def clump(g, pts, w, th=.42, n=5):
    """Mecha grande e facetada colada na cabeca. pts: (angulo, altura, distancia); w: larguras, a ultima fecha a ponta."""
    P = [strand_pt(math.radians(a), z, o) for a, z, o in pts]
    ups = [V((p.x, p.y, max(0, p.z - 1.36) * 2.2)).normalized() for p in P]
    g.tube(P, [(x, x * th) for x in w], "hair.hair", "hair" if abs(pts[-1][0]) > 100 else "head", n=n, up=ups)


def bangs(g, locks, part, z0=1.448, o=.030):
    """Franja: cada mecha sai do repartido (angulo part) e cai ate (angulo, altura, largura)."""
    o0 = o
    for a, z, w in locks:
        o = o0 * (1 - .55 * min(1, abs(a) / 56) ** 2)  # assenta nas temporas
        m = part + (a - part) * .62
        clump(g, [(part + (a - part) * .25, z0, o - .006), (m, 1.405, o + .012), (a, z + (1.405 - z) * .45, o + .014), (a + (a - part) * .06, z, o - .004)],
              [w * .70, w, w * .86, .003])


def shag(g, angs, z0, z1, w, o=.036, flick=.012, step=.012):
    """Fileira de mechas que desce pela cabeca, com as pontas em alturas alternadas."""
    for i, a in enumerate(angs):
        z = z1 + step * (i % 2)
        clump(g, [(a, z0, o - .016), (a, z0 + (z - z0) * .45, o), (a, z + (z0 - z) * .18, o), (a, z, o + flick)], [w * .75, w, w * .80, .003])


EAR = both((68, 1.240, .014, .030), (75, 1.178, .010, .030), (83, 1.186, .010, .031), (90, 1.256, .014, .032), (101, 1.264, .014, .034), (112, 1.258, .014, .034))  # costeleta e contorno da orelha


def build_hair():
    sides = lambda *a: [x * k for x in a for k in (1, -1)]
    g = Geo()  # curto e cheio, franja jogada para o lado
    mop(g, [(-60, 1.300, .016, .028), (-46, 1.352, .020, .032), (-30, 1.392, .020, .032), (-16, 1.392, .026, .036), (2, 1.372, .030, .038),
            (20, 1.352, .030, .038), (38, 1.322, .028, .036), (56, 1.272, .022, .032)] + EAR + back([1.175, 1.150, 1.135, 1.128], .010, .032), top=.032, crown=(-.010, 0))
    bangs(g, [(-52, 1.300, .034), (-38, 1.335, .040), (-6, 1.338, .046), (14, 1.318, .050), (34, 1.296, .050), (54, 1.250, .042)], -24)
    shag(g, [122, 141, 160, 179, -160, -141, -122], 1.36, 1.190, .052)
    shag(g, [126, 148, 170, -170, -148, -126], 1.25, 1.112, .046, .022, .016)
    for x, y, a in ((-.030, .010, -.030), (.028, .020, .034), (0, .050, 0)):  # topo baguncado, deitado para tras
        g.tube([(x, y - .070, 1.478), (x + a * .6, y, 1.508), (x + a, y + .070, 1.482)], [(.030, .012), (.038, .016), (.003, .002)], "hair.hair", "head", n=5)
    hair("curto", "Curto penteado", g)

    g = Geo()  # rabo de cavalo alto com elastico
    mop(g, [(-56, 1.300, .014, .022), (-40, 1.352, .018, .026), (-24, 1.395, .020, .028), (-8, 1.415, .020, .028), (8, 1.402, .022, .028),
            (26, 1.372, .022, .028), (44, 1.322, .020, .026), (58, 1.275, .016, .024)] + EAR + back([1.185, 1.165, 1.155, 1.150], .008, .022), top=.026, crown=(0, .030))
    bangs(g, [(-50, 1.268, .036), (-30, 1.330, .040), (12, 1.325, .046), (32, 1.300, .046), (52, 1.256, .038)], -12, o=.022)
    for s in (1, -1): clump(g, [(62 * s, 1.31, .022), (66 * s, 1.24, .026), (64 * s, 1.16, .020), (60 * s, 1.095, .012)], [.022, .028, .022, .003])
    g.tube([(0, .150, 1.420), (0, .190, 1.450), (0, .218, 1.466)], [.046, .038, .040], "hair.hair", "tail", n=8)
    g.tube([(0, .192, 1.450), (0, .222, 1.468)], [.050, .050], "t0.plain", "tail", n=8)
    for x, w, zt in ((0, 1.0, 1.030), (.034, .66, 1.105), (-.034, .66, 1.085)):
        g.tube([(x * .3, .212, 1.466), (x * .8, .278, 1.486), (x * 1.1, .332, 1.420), (x * 1.3, .345, 1.310), (x * 1.3, .322, 1.190), (x, .285, zt)],
               [(.034 * w, .034 * w), (.066 * w, .054 * w), (.084 * w, .062 * w), (.080 * w, .056 * w), (.056 * w, .040 * w), (.003, .003)], "hair.hair", "tail", n=6, up=V((1, 0, 0)))
    hair("rabo_de_cavalo", "Rabo de cavalo", g, colors=["#3f7fc4"],
         hat_fn=lambda p, tag: V((p.x, p.y - .012, 1.285 + (p.z - 1.46) * .74)) if tag == "tail" else under_hat(p, tag))  # com chapeu o rabo desce para baixo da aba

    g = Geo()  # longo em camadas, mechas na frente das orelhas
    ends = [.985, .965, .955, .950]
    mop(g, [(-58, 1.297, .018, .030), (-44, 1.364, .022, .032), (-30, 1.375, .024, .032), (-15, 1.385, .026, .034), (0, 1.385, .026, .034),
            (15, 1.385, .026, .034), (30, 1.375, .024, .032), (44, 1.362, .022, .032), (58, 1.297, .018, .030)] + EAR + back(ends, .014, .034), top=.030)
    bangs(g, [(-50, 1.275, .040), (-32, 1.318, .042), (-15, 1.335, .040), (2, 1.320, .040), (18, 1.336, .040), (34, 1.316, .042), (51, 1.275, .040)], 0)
    for s in (1, -1): clump(g, [(64 * s, 1.34, .022), (68 * s, 1.24, .030), (66 * s, 1.12, .026), (60 * s, 1.00, .014)], [.028, .036, .030, .003])
    shag(g, [120, 139, 159, -179, -159, -139, -120], 1.20, .900, .058, .026, .010, .026)
    shag(g, [124, 147, 169, -169, -147, -124], 1.36, 1.040, .052, .038, .010, .030)
    hair("longo", "Longo", g)

    g = Geo()  # franja para o lado e rabo baixo
    mop(g, [(-60, 1.265, .018, .030), (-44, 1.320, .026, .034), (-28, 1.345, .030, .036), (-10, 1.372, .030, .036), (8, 1.395, .026, .034),
            (22, 1.402, .020, .032), (38, 1.360, .020, .032), (56, 1.280, .016, .028)] + EAR + back([1.165, 1.140, 1.125, 1.120], .010, .030), top=.030, crown=(.010, .010))
    bangs(g, [(54, 1.268, .036), (40, 1.318, .040), (4, 1.330, .046), (-16, 1.312, .050), (-36, 1.290, .050), (-55, 1.244, .042)], 24)
    shag(g, [122, 141, 161, -161, -141, -122], 1.34, 1.165, .052, .032, .004)
    g.tube([(0, .170, 1.196), (0, .222, 1.178)], [.052, .038], "hair.hair", "tail", n=8, up=V((1, 0, 0)))
    g.tube([(0, .214, 1.182), (0, .242, 1.170)], [.046, .046], "t0.plain", "tail", n=8, up=V((1, 0, 0)))
    for x, w, zt in ((0, 1.0, .945), (.026, .68, 1.005), (-.026, .68, .990)):
        g.tube([(x * .3, .234, 1.172), (x, .288, 1.135), (x * 1.3, .302, 1.060), (x, .276, zt)], [(.032 * w, .032 * w), (.058 * w, .062 * w), (.050 * w, .058 * w), (.003, .004)], "hair.hair", "tail", n=6, up=V((1, 0, 0)))
    hair("rabo_baixo", "Rabo baixo", g, colors=["#2f8a68"])

    g = Geo()  # chanel: franja reta e pontas viradas para dentro
    mop(g, [(a, 1.345, .026, .034) for a in range(-42, 43, 14)]
        + both((55, 1.200, .026, .040), (68, 1.100, .020, .050), (84, 1.085, .020, .054), (100, 1.085, .020, .054)) + back([1.085, 1.085, 1.085, 1.085], .010, .048, 118), top=.032, thick=.026)
    bangs(g, [(-46, 1.292, .038), (-30, 1.300, .040), (-15, 1.304, .040), (0, 1.300, .040), (15, 1.304, .040), (30, 1.300, .040), (46, 1.292, .038)], 0)
    for a in (62, 82, 104, 128, 153, 178, -153, -128, -104, -82, -62):
        clump(g, [(a, 1.35, .030), (a, 1.22, .058), (a, 1.115, .054), (a * .99, 1.062, .020)], [.044, .060, .054, .032])
    hair("chanel", "Chanel", g, hides=("orelha",))

    g = Geo()  # cachos presos em coque
    line = hairline(1.385, 1.235, 1.135)
    cap(g, lambda th: 1.264 if 83 < abs(math.degrees(th)) < 114 else line(th), .020)  # deixa a orelha livre
    for a, z, r in ((-64, 1.305, .044), (-50, 1.365, .052), (-28, 1.405, .058), (-2, 1.418, .060), (24, 1.405, .058), (48, 1.362, .052), (64, 1.305, .044),
                    (14, 1.470, .058), (-16, 1.470, .058), (84, 1.375, .056), (-84, 1.375, .056), (110, 1.40, .058), (-110, 1.40, .058)):
        g.ball(H(a, z, .020), r, "hair.hair", "head", n=6, m=4)
    for a in (72, -72): g.ball(H(a, 1.235, .012), .028, "hair.hair", "head", n=6, m=4)
    c = V((0, .225, 1.330))
    g.tube([(0, .150, 1.330), (0, .210, 1.330)], [.062, .062], "t0.plain", "head.coque", n=8, up=V((1, 0, 0)))
    g.ball(c + V((0, .030, 0)), .064, "hair.hair", "head.coque", n=6, m=4)
    for k in range(6):
        r = 2 * PI * k / 6
        g.ball(c + V((.060 * math.sin(r), .018, .060 * math.cos(r))), .046, "hair.hair", "head.coque", n=6, m=4)
    hair("cachos", "Cachos presos", g, colors=["#d97a94"])

    g = Geo()  # calvo: faixa que contorna a orelha e some no alto da cabeca
    side = [(63, 1.268), (69, 1.205), (77, 1.182), (83, 1.196), (87, 1.264), (100, 1.268), (112, 1.262), (118, 1.165), (132, 1.140), (148, 1.150), (164, 1.128)]
    rs = []
    for a, z in side + [(180, 1.140)] + [(360 - a, z) for a, z in reversed(side)]:
        th, top = math.radians(a), 1.330 - .012 * math.cos(math.radians(a) * 6)
        rs.append([head_pt(th, z, -.012), head_pt(th, z, .010), head_pt(th, z + (top - z) * .45, .022), head_pt(th, top - .012, .014), head_pt(th, top, -.004)])
    g.rings(rs, "hair.hair", "head")
    shag(g, [126, 146, 167, -167, -146, -126], 1.300, 1.112, .044, .016, .006, .014)
    hair("calvo", "Calvo com laterais", g)

    g = Geo()  # trancas
    mop(g, both((10, 1.400, .022, .028), (26, 1.362, .026, .030), (42, 1.322, .024, .030), (58, 1.275, .016, .026)) + [(0, 1.425, .010, .022)]
        + EAR + back([1.175, 1.150, 1.140, 1.135], .010, .026), top=.026)
    for s in (1, -1):
        for a, z, w in ((18, 1.345, .040), (36, 1.305, .046), (54, 1.255, .040)):
            clump(g, [(3 * s, 1.448, .022), (a * .6 * s, 1.408, .034), (a * s, 1.375 + (z - 1.345) * .5, .036), ((a + 4) * s, z, .022)], [w * .7, w, w * .86, .003])
        # sai de tras da orelha, passa por baixo dela e cai pela frente do ombro
        pts = [V((s * x, y, z)) for x, y, z in ((.150, .098, 1.128), (.170, .030, 1.074), (.176, -.060, 1.056), (.168, -.140, 1.012), (.158, -.192, .940), (.150, -.208, .860))]
        pts = [V(p) for p in spline([tuple(p) for p in pts], 12)]
        walk, keep = 0, [pts[0]]
        for p, q in zip(pts, pts[1:]):  # gomos a cada 3 cm, bem encaixados
            walk += (q - p).length
            if walk > .031: walk, keep = 0, keep + [q]
        pts = keep
        g.tube([(s * .135, .110, 1.215), (s * .150, .112, 1.165), pts[0]], [.030, .034, .036], "hair.hair", "head", n=6, up=V((0, 1, 0)))
        for i, p in enumerate(pts): g.ball(p, .044 - .0012 * i, "hair.hair", "head", n=6, m=4, squash=(1.10 if i % 2 else .92, .92 if i % 2 else 1.10, .80))
        e = pts[-1]
        g.tube([e + V((0, 0, -.022)), e + V((0, 0, -.044))], [.026, .026], "t0.plain", "head", n=6, up=V((0, 1, 0)))
        g.tube([e + V((0, 0, -.040)), e + V((0, 0, -.070)), e + V((0, 0, -.110))], [.018, .034, .004], "hair.hair", "head", n=6, up=V((0, 1, 0)))
    hair("trancas", "Tranças", g, colors=["#c8473f"])


def build_beards():
    b = lambda id_, label, g: item("barba", id_, label, g, shapes=(), bvh=SKULL, sharp=62)
    H_ = lambda a, z, o: head_pt(math.radians(a), z, o)
    def stache(g, w=1.0):  # deitado sobre o labio, cai pelos cantos da boca
        for s in (1, -1):
            g.tube([H_(s * 1, 1.170, .006), H_(s * 11, 1.170, .009), H_(s * 23, 1.158, .008), H_(s * 32, 1.134, .005), H_(s * 35, 1.108, .001)],
                   [(.011 * w, .010), (.016 * w, .013), (.015 * w, .012), (.011 * w, .010), (.004, .004)], "hair.hair", "head", n=6, up=[H_(s * a, 1.16, .1) - H_(s * a, 1.16, 0) for a in (1, 11, 23, 32, 35)])
    def beard(g, drop, full):
        """Barba cheia: nasce na costeleta, desce na frente da orelha, contorna a boca e fecha no queixo."""
        edge = [(0, 1.112), (14, 1.112), (25, 1.128), (36, 1.160), (48, 1.172), (60, 1.192), (70, 1.236), (77, 1.262), (82, 1.262)]
        jaw = [(0, 1.066), (25, 1.066), (48, 1.070), (60, 1.082), (70, 1.104), (77, 1.128), (82, 1.150)]
        at = lambda t, a: next(p + (q - p) * (a - x) / (y - x) for (x, p), (y, q) in zip(t, t[1:]) if x <= a <= y)
        rs = []
        for i, a in enumerate((82, 77, 70, 62, 54, 45, 36, 27, 18, 9, 0, -9, -18, -27, -36, -45, -54, -62, -70, -77, -82)):
            t, j, c = at(edge, abs(a)), at(jaw, abs(a)), math.cos(math.radians(a))
            thin = 1 - .75 * smooth(62, 82, abs(a))  # na costeleta quase encosta na pele
            tip = H_(a, j, .010 * thin) + V((0, -.012 * c * full, -(drop * c ** 3 + .010 * thin) * (1 if i % 2 else .72)))
            rs.append([H_(a, t, -.010), H_(a, t, .003), H_(a, t - (t - j) * .28, .003 + .013 * thin), H_(a, t - (t - j) * .70, .003 + .017 * thin), H_(a, j, .003 + .013 * thin) + V((0, -.006 * c * full, 0)),
                       tip, H_(a, max(j, 1.066), -.014)])
        g.rings(rs, "hair.hair", "head")
    g = Geo(); stache(g, 1.25); b("bigode", "Bigode", g)
    g = Geo(); beard(g, .022, .4); stache(g, .85); b("barba_curta", "Barba curta", g)
    g = Geo(); beard(g, .125, 1.0); stache(g, 1.1); b("barba_longa", "Barba longa", g)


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


def top(id_, label, g, colors, hides, **kw): item("cima", id_, label, g, colors, hides, bvh=BODY, **kw, region_fn=lambda p, tag: 12 if tag == "torso" and p.z < .69 else 0)


def build_tops():
    T = ("tronco", "peito")
    base = lambda o, z0=.56: [(z0, o - .002), (.64, o - .003), (.69, o - .003), (.72, o), (.78, o), (.825, o), *((z, o) for z in HOLE), (1.01, o)]
    loose = lambda p, t: swell(p, (38, .78, 26, .03, .005), (-32, .80, 22, .035, .004), (150, .78, 30, .03, .005), (-155, .81, 24, .035, .004)) if t == "torso" else (0, 0, 0)
    front = lambda g, a, z0, z1, mat, o=.0065: panel(g, torso_pt, ((-a, z0), (a, z0 - .003), (a + .02, z1), (-a, z1)), .013 + o, mat, "torso", n=2)
    def cuffs(g, t, o, mat, wide=.018):  # barra da manga virada, com espessura
        sleeves(g, [(t - .004, o - .005), (t, o + .0035), (t + wide, o + .0045), (t + wide + .003, o - .005)], mat, None, cap=(0, .025))
    def rib(g, mat, o=.012):  # gola careca
        g.surf(torso_pt, [(1.008, o - .002), (1.020, o + .005), (1.034, o + .006), (1.041, o - .002)], mat, "torso", n=16)
    def pocket(g, c, z0, z1, w, o, mat, flap=None, dz=.003):
        panel(g, torso_pt, ((c - w, z0 + dz), (c + w * .9, z0 - dz), (c + w, z1), (c - w * 1.05, z1 + dz)), o, mat, "torso", n=2)
        if flap: panel(g, torso_pt, ((c - w * 1.15, z1 - .018), (c + w * 1.12, z1 - .021), (c + w * 1.12, z1 + .005), (c - w * 1.15, z1 + .008)), o + .004, flap, "torso", thick=.012, n=2)

    g = Geo()  # camiseta: gola careca e manga aberta com barra
    g.trunk(base(.013) + [(1.030, .010)], "t0.p_camiseta2", sleeve=[(ARM_T0, .018), (.112, .023), (.142, .028)])
    shape(g, loose)
    cuffs(g, .134, .026, "t1.cloth", .012)
    rib(g, "t1.cloth")
    top("camiseta", "Camiseta", g, ["#f4efe4", "#e3dccb"], T + ("braco_alto", "ombro"))

    g = Geo()  # camisa de explorador: dois bolsos com aba, ombreiras e manga dobrada
    g.trunk(base(.015) + [(1.030, .011)], "t0.p_explorador", sleeve=[(ARM_T0, .020), (.112, .025), (.146, .030)])
    shape(g, loose)
    cuffs(g, .134, .029, "t1.cloth", .022)
    front(g, .11, .70, 1.004, "t0.cloth", .008)
    for z in (.735, .795, .855, .915): button(g, torso_pt(.01, z, .021), "t2.wood")
    for s in (1, -1):
        pocket(g, s * .44, .835 + .002 * s, .915, .18, .0215, "t0.cloth", "t0.cloth")
        button(g, torso_pt(s * .44, .905, .0265), "t2.wood", .007, d=V((s * .4, -.9, 0)))
    collar(g, "t0.cloth")
    top("explorador", "Camisa de explorador", g, ["#c98a4b", "#f0e2c0", "#6b4128"], T + ("braco_alto", "ombro"))

    g = Geo()  # blusa: manga bufante franzida no punho e gola redonda
    g.trunk(base(.013) + [(1.030, .010)], "t0.p_blusa", cap=.01, sleeve=[(ARM_T0, .026), (.100, .037), (.118, .040), (.136, .028), (.146, .016)])
    shape(g, lambda p, t: loose(p, t) if t == "torso" else V((0, .0035 * math.sin(p.y * 160 + p.z * 60), .0035 * math.sin(p.y * 210))) if t == "arm" else (0, 0, 0))
    cuffs(g, .144, .018, "t1.cloth", .012)
    front(g, .07, .70, 1.004, "t0.cloth", .005)
    for z in (.72, .775, .83, .885, .94): button(g, torso_pt(0, z, .0175), "t1.wood", .007)
    collar(g, "t1.cloth", 7, back=.040, round_=True)
    top("blusa", "Blusa bufante", g, ["#fbf6ec", "#f6ead4"], T + ("braco_alto", "ombro"))

    g = Geo()  # nasce da propria pele: tecido fino, sem volume sobrando
    g.surf(skin_pt, [(.765, .002), (.772, .007), (.805, .007), (.835, .007), (.850, .008), (.865, .008), (.880, .008), (.895, .007), (.925, .007), (.932, .002)], "t0.knit", "cling", n=24)
    g.surf(skin_pt, [(.758, .002), (.764, .010), (.784, .010), (.790, .002)], "t1.cloth", "cling", n=24)
    g.surf(skin_pt, [(.912, .002), (.916, .010), (.934, .010), (.938, .002)], "t1.cloth", "cling", n=24)
    top("faixa", "Top faixa", g, ["#b9707c", "#a35c6b"], ())

    g = Geo()  # sueter de tranca: largo, com punho, barra e gola em canelado
    g.trunk([(.555, .024), (.575, .034), (.64, .033), (.68, .025), (.72, .026), (.78, .022), (.825, .020), *((z, .018) for z in HOLE), (1.01, .016), (1.03, .012)], "t0.p_sueter",
            sleeve=[(ARM_T0, .022), (.12, .026), (.155, .025), (.18, .028), (.21, .025), (.25, .030), (.285, .034), (.312, .028)])
    shape(g, lambda p, t: swell(p, (40, .61, 26, .03, .006), (-35, .77, 24, .04, .005), (155, .61, 30, .03, .006)) if t == "torso" else (0, 0, 0))
    torso_shell(g, [(.532, .020), (.536, .029), (.568, .034), (.578, .028)], "t1.canelado", cap=(.03, 0), n=16)
    sleeves(g, [(.296, .026), (.300, .036), (.332, .037), (.337, .024)], "t1.canelado", None, cap=(0, .01), n=10)
    g.surf(torso_pt, [(1.004, .014), (1.016, .023), (1.040, .024), (1.054, .020), (1.058, .010)], "t1.canelado", "torso", n=16)
    top("sueter", "Suéter", g, ["#4f8a8b", "#f0dfbf"], T + ("quadril", "ombro", "braco_alto", "braco_baixo", "antebraco"))

    def scoop(p, t):  # a borda desce no meio e embaixo do braco; as alcas nascem dos quatro pontos altos
        if p.z < .93: return loose(p, t)
        a = abs(math.degrees(math.atan2(p.x, -p.y)))
        near = min(abs(a - 41), abs(a - 139))
        return (0, 0, -.018 if a < 20 else -.006 if a > 160 else -.012 if near > 30 else 0)
    # alca que nasce larga da frente, afina no ombro e alarga de novo nas costas: decote e cava saem em curva
    arch = [(.070, -.125, .922, .032), (.076, -.112, .945, .027), (.081, -.070, .990, .019), (.083, -.010, 1.02, .017), (.081, .050, .985, .019), (.074, .085, .945, .027), (.068, .092, .922, .032)]
    g = Geo()
    lev = base(.013)[:-2] + [(.946, .012), (.954, .009)]
    g.trunk(lev, "t0.p_marinheira", cap=.03)
    shape(g, scoop)
    ribbon(g, arch, "t0.plain", tree_of(), .0060)
    top("regata", "Regata marinheira", g, ["#f3e9d6"], T)

    g = Geo()  # polo usada para fora da calca: larga na barra, mangas abertas
    g.trunk([(.592, .034), (.602, .039), (.632, .039), (.655, .0385), (.680, .037), (.705, .034), (.735, .027), (.78, .018), (.825, .016), *((z, .014) for z in HOLE), (1.01, .012), (1.030, .008)],
            "t0.p_polo", cap=.05, sleeve=[(ARM_T0, .019), (.112, .025), (.146, .032)])
    shape(g, lambda p, t: swell(p, (38, .66, 26, .05, .006), (-30, .70, 22, .05, .005), (150, .66, 30, .06, .007), (-160, .72, 24, .05, .005))
          + V((0, 0, (.007 * math.sin(3 * math.atan2(p.x, -p.y) + .6) - .006 * smooth(0, .1, p.y)) * smooth(.64, .60, p.z))) if t == "torso" else (0, 0, 0))
    cuffs(g, .140, .031, "t1.cloth")
    front(g, .13, .867, 1.004, "t0.cloth")
    for z in (.942, .910, .880): button(g, torso_pt(.02, z, .0195), "t2.plain")
    pocket(g, .43, .836, .918, .18, .0225, "t0.cloth")
    panel(g, torso_pt, ((.23, .906), (.63, .900), (.63, .921), (.23, .928)), .0255, "t0.cloth", "torso", thick=.012, n=2)
    collar(g, "t1.cloth")
    top("gola_botao", "Camisa polo", g, ["#93a24e", "#e9dfbf", "#f4ead0"], T + ("braco_alto", "ombro"),
        extra={"com_cinto": lambda p, t: V((p.x, p.y, 0)).normalized() * -.017 * math.exp(-((p.z - .679) / .035) ** 2) if t == "torso" else (0, 0, 0)})

    g = Geo()
    g.trunk(lev, "t0.p_regata2", cap=.03)
    shape(g, scoop)
    ribbon(g, arch, "t0.plain", tree_of(), .0060)
    for z in (.905, .875): button(g, torso_pt(0, z, .014), "t0.wood", .006)
    top("regata_lisa", "Regata lisa", g, ["#efe6cf"], T)


# ================================================================ roupas de baixo
def legs_shell(g, levels, mat, group="roupa", n=8, **kw):
    for s in (1, -1): g.surf(LEGS[s], levels, mat, "leg", n=n, group=group, **kw)


def waist(g, mat, o=.018, z0=.655, z1=.700):
    torso_shell(g, [(z0, o - .006), (z0 + .004, o + .004), (z1 - .004, o + .004), (z1, -.003)], mat)


def bottom(id_, label, g, colors, hides, **kw): item("baixo", id_, label, g, colors, hides, bvh=BODY, **kw)


def hip_sq(z):
    """Perto do cos a saia e quase quadrada como o tronco; na barra arredonda."""
    return 2.1 + 1.0 * smooth(.66, .50, z)


def skirt_pt(a, z, rx, ry):
    """Ate o cos a saia e o proprio tronco um pouco folgado; para baixo abre ate (rx, ry)."""
    s, c = sup(a, hip_sq(z))
    flare = V((rx * s, -.008 - ry * c, z))
    return torso_pt(a, z, .016).lerp(flare, smooth(.69, .53, z))


def drape(a, z):
    """Ondas do pano que cresce para a barra, de larguras diferentes."""
    return .011 * smooth(.62, .30, z) * (math.sin(7 * a + .6) + .6 * math.sin(11 * a + 2.1) + .4 * math.sin(4 * a))


def skirt(g, levels, mat, n=16, tag="skirt", waves=0, **kw):
    ang = [2 * PI * (i + .5) / n for i in range(n)]
    g.rings([[skirt_pt(a, z, rx + waves * drape(a, z), ry + waves * drape(a, z)) for a in ang] for z, rx, ry in levels], mat, tag, **kw)


def waistband(g, mat, n=36, z0=.668, z1=.712):
    """Cos das saias: mesmos angulos da saia, para as facetas coincidirem."""
    torso_shell(g, [(z0, .014), (z0 + .004, .027), (z1 - .004, .027), (z1, .004)], mat, n=n, phase=.5)


def build_bottoms():
    hip = lambda o: [(SPLIT_Z, o + .003), (.56, o + .004), (.64, o + .004), (.68, o)]
    def loops(g, mat, angs=(28, 95, 152)):  # passantes do cos
        for d in (*angs, *(-a for a in angs)):
            a = math.radians(d)
            n = (torso_pt(a, .68, .1) - torso_pt(a, .68, 0)).normalized()
            g.tube([torso_pt(a, z, o) for z, o in ((.653, .019), (.661, .0235), (.688, .0235), (.697, .012))], [(.008, .003)] * 4, mat, "torso", n=4, up=[n] * 4)
    def back_pockets(g, mat, flap, o=.0255):
        for s, dz in ((1, 0), (-1, .004)):
            c = PI - s * .50
            panel(g, torso_pt, ((c - .25, .560 + dz), (c + .25, .564 - dz), (c + .29, .632), (c - .29, .635)), o, mat, "torso", n=2)
            panel(g, torso_pt, ((c - .30, .620), (c + .30, .617), (c + .30, .634), (c - .30, .637)), o + .003, flap, "torso", thick=.012, n=2)
    def roll(g, z0, z1, o, mat, tag="leg", sway=.004):  # barra virada, um pouco torta
        for s in (1, -1):
            g.surf(lambda th, z, q, s=s: LEGS[s](th, z + sway * math.sin(th + s), q), [(z1 + .003, o - .008), (z1, o), (z0, o + .003), (z0 - .004, o - .008)], mat, tag, n=10, cap=(0, .02))
    knees = lambda p, t: V((0, -.006 * math.exp(-((p.z - .30) / .035) ** 2) * (p.y < -.04), .004 * math.sin(9 * p.y / .09 + (2 if p.x > 0 else 0)) * smooth(.27, .20, p.z))) if t == "leg" else (0, 0, 0)

    g = Geo()  # calca de explorador: bolso com aba na coxa e pano sobrando sobre a bota
    g.trunk(hip(.018), "t0.p_calca", legs=[(.41, .021), (.35, .020), (.30, .024), (.262, .020), (.215, .027), (.175, .024), (.135, .031), (.105, .026)])
    shape(g, knees)
    waist(g, "t0.cloth", .018, .655, .702)
    loops(g, "t0.cloth")
    for s in (1, -1):
        c, d = s * 1.25, .003 * s
        panel(g, LEGS[s], ((c - .42, .335 + d), (c + .42, .333 - d), (c + .44, .412), (c - .44, .415)), .034, "t0.cloth", "leg", thick=.016, n=2)
        panel(g, LEGS[s], ((c - .48, .394), (c + .48, .391), (c + .48, .420), (c - .48, .424)), .039, "t0.cloth", "leg", thick=.016, n=2)
    back_pockets(g, "t0.cloth", "t0.cloth", .027)
    bottom("calca", "Calça", g, ["#8a5a3a"], ("quadril", "coxa_alta", "coxa", "canela", "tornozelo", "cano"))

    g = Geo()
    g.trunk(hip(.018), "t0.p_short2", cap=.03, legs=[(.41, .023), (.378, .030), (.350, .035)])
    roll(g, .338, .372, .043, "t1.cloth", "thigh.*")
    waist(g, "t1.cloth")
    loops(g, "t0.cloth")
    back_pockets(g, "t0.cloth", "t1.cloth", .027)
    bottom("bermuda", "Bermuda", g, ["#a9804f", "#8f6a3f"], ("quadril", "coxa_alta"))

    g = Geo()  # jeans: joelho marcado, pano sobrando na canela e barra virada duas vezes
    g.trunk(hip(.016), "t0.p_jeans2", cap=.03, legs=[(.41, .019), (.35, .017), (.30, .022), (.262, .017), (.225, .025), (.200, .019), (.172, .027), (.160, .022)])
    shape(g, lambda p, t: V((0, -.007 * math.exp(-((p.z - .30) / .035) ** 2) * (p.y < -.04), .004 * math.sin(9 * p.y / .09 + (2 if p.x > 0 else 0)) * smooth(.27, .20, p.z))) if t == "leg" else (0, 0, 0))
    for s_ in (1, -1):
        tilt = lambda th, z, o, s_=s_: LEGS[s_](th, z + .005 * math.sin(th + s_), o)
        g.surf(tilt, [(.182, .022), (.179, .032), (.142, .034), (.137, .027)], "t1.denim", "leg", n=10, cap=(0, .02))
        g.surf(tilt, [(.150, .030), (.146, .038), (.112, .034), (.108, .020)], "t1.denim", "leg", n=10, cap=(0, .02))
    waist(g, "t0.denim", .018, .655, .702)
    loops(g, "t0.denim")
    button(g, torso_pt(0, .679, .021), "t2.plain", .010)
    back_pockets(g, "t0.denim", "t1.denim")
    panel(g, LEGS[1], ((-.42, .268), (.36, .274), (.40, .345), (-.36, .338)), .0335, "t1.denim", "leg", thick=.016, n=4)  # um remendo so
    bottom("jeans", "Jeans com barra", g, ["#4a5578", "#8d9bb8", "#d9a441"], ("quadril", "coxa_alta", "coxa", "canela", "tornozelo", "cano"))

    g = Geo()
    g.trunk(hip(.016), "t0.p_short2", cap=.03, legs=[(.43, .020), (.405, .024), (.385, .026)])
    roll(g, .372, .404, .033, "t0.cloth", "thigh.*")
    waist(g, "t0.cloth", .018)
    loops(g, "t0.cloth")
    button(g, torso_pt(0, .679, .021), "t0.wood", .010)
    back_pockets(g, "t0.cloth", "t0.cloth")
    bottom("short", "Short", g, ["#a07c56"], ("quadril", "coxa_alta"))

    g = Geo()  # macacao: peitilho com bolso, alcas inteiras que se juntam nas costas
    g.trunk([(SPLIT_Z, .025), (.56, .027), (.64, .031), (.70, .034), (.728, .028)], "t0.p_macacao2", cap=.03,
            legs=[(.40, .027), (.35, .028), (.30, .032), (.262, .028), (.225, .035), (.195, .030), (.165, .034)])
    shape(g, knees)
    roll(g, .128, .182, .044, "t1.denim")
    under = tree_of(SHIRT)
    panel(g, torso_pt, ((-.74, .70), (.74, .70), (.60, .902), (-.60, .905)), .028, "t0.denim", "torso", .016, 4)
    panel(g, torso_pt, ((-.63, .886), (.63, .883), (.61, .910), (-.61, .913)), .032, "t1.denim", "torso", .018, 4)
    panel(g, torso_pt, ((-.32, .752), (.33, .749), (.36, .842), (-.35, .845)), .035, "t1.denim", "torso", .014, 2)
    panel(g, torso_pt, ((PI - .62, .70), (PI + .62, .70), (PI + .36, .812), (PI - .36, .812)), .031, "t0.denim", "torso", .018, 4)
    ribbon(g, [(.070, -.130, .885, .015), (.076, -.118, .935, .014), (.080, -.065, .995, .014), (.080, .000, 1.02, .014), (.073, .060, .985, .014), (.056, .090, .915, .014), (.036, .095, .845, .014), (.024, .095, .795, .014)], "t0.denim", under, .011, .013, tag="roupa")
    for s in (1, -1):
        button(g, torso_pt(s * .52, .897, .034), "t2.plain", .013, d=V((s * .25, -.97, 0)))
        panel(g, torso_pt, ((s * 1.10 - .30, .535), (s * 1.10 + .30, .532), (s * 1.10 + .30, .612), (s * 1.10 - .30, .618)), .040, "t1.denim", "torso", .016, 2)
    panel(g, LEGS[1], ((-.40, .262), (.36, .268), (.38, .342), (-.38, .336)), .043, "t1.denim", "leg", .018, 4)
    panel(g, LEGS[-1], ((-.42, .270), (.40, .262), (.38, .330), (-.40, .340)), .043, "t1.denim", "leg", .018, 4)
    bottom("macacao", "Macacão jeans", g, ["#5b8fcf", "#7fb0e2", "#e8c35a"], ("quadril", "coxa_alta", "coxa", "canela", "tornozelo", "cano", "barra"), extra={"sobre_pele": lambda p, t: V(bare(p, t)) * .5})

    g = Geo()  # saia longa franzida com avental
    L = [(.705, .160, .120), (.66, .170, .130), (.62, .180, .144), (.58, .188, .156), (.46, .204, .182), (.32, .222, .204), (.185, .236, .220)]
    N_ = 36
    skirt(g, L, "t0.cloth", N_, cap=(0, .08), waves=1)
    skirt(g, [(.232, .237, .221), (.228, .240, .224), (.186, .245, .229), (.181, .239, .223)], "t2.cloth", N_, cap=(0, .02), waves=1)
    prof = sorted(L)
    def sk(th, z, o):
        rx, ry = lerp_profile(prof, z)
        w = drape(th, z)
        p = skirt_pt(th, z, rx + w, ry + w)
        return p + V((p.x, p.y + .008, 0)).normalized() * o
    g.patch(sk, -.92, .92, .315, .700, .022, "t1.cloth", "skirt", nu=12, nv=6, thick=.016, taper=.1)
    g.patch(sk, -.95, .95, .296, .326, .027, "t2.cloth", "skirt", nu=12, nv=1, thick=.018)
    panel(g, sk, ((.18, .47), (.52, .465), (.54, .565), (.17, .572)), .028, "t1.cloth", "skirt", .014, 3)  # um bolso so
    panel(g, sk, ((.16, .556), (.55, .550), (.55, .570), (.16, .578)), .031, "t2.cloth", "skirt", .014, 3)
    waistband(g, "t1.cloth")
    for s in (1, -1):
        g.tube([sk(PI - s * .04, .695, .016), sk(PI - s * .18, .715, .018), sk(PI - s * .32, .702, .014)], [(.010, .010), (.030, .012), (.020, .010)], "t1.cloth", "pelvis", n=6, up=V((0, 1, 0)))
        g.tube([sk(PI - s * a, z - .02 * (s > 0) * (z < .6), o + .004) for a, z, o in ((.05, .690, .014), (.08, .660, .009), (.11, .630, .007), (.15, .570, .006), (.20, .500, .006))], [(.012, .007), (.015, .007), (.018, .007), (.022, .006), (.026, .006)], "t1.cloth", "skirt", n=6, up=V((0, 1, 0)))
    bottom("saia_avental", "Saia com avental", g, ["#6b5a52", "#d8c6a4", "#b8423f"], ("barra", "quadril", "coxa_alta", "coxa"))

    g = Geo()  # saia floral de amarrar: barra em ondas e no do lado
    F = [(.700, .158, .118), (.655, .166, .128), (.62, .176, .140), (.58, .188, .150), (.48, .200, .168), (.392, .214, .186), (.384, .213, .185)]
    skirt(g, F, "t0.floral", 32, cap=(0, .06), tile=.55, waves=.8)
    waistband(g, "t1.cloth")
    k = skirt_pt(.95, .688, .16, .12) + V((.018, -.016, 0))
    g.ball(k, .015, "t1.cloth", "pelvis", n=8, m=5, squash=(1, 1, .8))
    for dx, dz, w in ((.020, -.075, .013), (-.006, -.098, .015)):
        g.tube([k, k + V((dx * .7 + .010, -.010, dz * .5)), k + V((dx + .014, -.012, dz))], [(.007, .005), (w * .8, .004), (w, .003)], "t1.cloth", "pelvis", n=6, up=V((.6, -.8, 0)))
    bottom("saia_floral", "Saia floral", g, ["#ffffff", "#2f5a4a"], ("barra", "quadril", "coxa_alta"))

    g = Geo()  # pregas deitadas: cada uma tem face larga, vinco e volta por baixo
    pleats, rs = 16, []
    for z, r, pl in ((.700, .157, .000), (.655, .167, .004), (.61, .179, .009), (.55, .192, .014), (.45, .212, .020), (.350, .231, .024), (.343, .230, .021)):
        ring = []
        for k in range(pleats):
            for u, o in ((0, 1.0), (.72, .15), (.90, -1.0)):
                a = 2 * PI * (k + u) / pleats
                low = .006 * math.sin(2 * a + 1) * smooth(.45, .34, z)
                ring.append(skirt_pt(a, z + low, r + o * pl, r * .86 + o * pl))
        rs.append(ring)
    g.rings(rs, "t0.tartan", "skirt", cap=(0, .06), tile=.33)
    waistband(g, "t1.cloth")
    for z in (.679, .697): button(g, skirt_pt(.95, z, .16, .12) + V((.012, -.012, 0)), "t2.plain", .007, "torso", V((.7, -.7, 0)))
    bottom("saia_pregas", "Saia de pregas", g, ["#a8424a", "#5a2730", "#e2b64c"], ("barra", "quadril", "coxa_alta"))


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
        g.surf(LEGS[s], [(.05, .012), (.10, .015), (.17, .014), (.228, .015)], "t0.leather", "leg", n=8, group="bota%d" % s, cap=(0, .02))
        g.surf(LEGS[s], [(.205, .014), (.210, .021), (.240, .021), (.245, .014)], "t2.cloth", "leg", n=8, cap=(0, .02))
        sole(g, s, .020, .022, "t1.leather")
        g.rings(foot_rings(s, .0165, .012)[4:], "t0.leather", "foot", cap=(-.004, 0))  # biqueira
        g.rings([[on_foot(s, x, y, z) for x, z in ((-.056 - o, 0), (.056 + o, 0), (.056 + o, .034), (-.056 - o, .034))] for y, o in ((.128, -.006), (.110, .004), (.045, .012))], "t1.leather", "foot")  # salto
        laces(g, s, "t2.plain", .012)
    sh("botas", "Botas", g, ["#8a5230", "#4a2f22", "#dfe6ea"], ("pe", "tornozelo"), region_fn=lambda p, tag: 11 if p.z > .18 else 0)

    g = Geo()
    for s in (1, -1):
        g.rings(foot_rings(s, .012, .014)[2:], "t0.leather", "foot")
        sole(g, s, .018, .026, "t1.wood")
        g.tube([on_foot(s, -.082, -.080, .112), on_foot(s, -.048, -.080, .140), on_foot(s, .048, -.080, .140), on_foot(s, .082, -.080, .112)], [(.012, .005)] * 4, "t1.wood", "foot", n=4)
    sh("tamancos", "Tamancos", g, ["#d9b24c", "#8a6230"], ())

    g = Geo()  # tiras moldadas no pe
    for s in (1, -1): sole(g, s, .012, .018, "t0.leather")
    def foot_band(s, y0, y1, mat, h=.009):  # tira que abraca o pe: segue as mesmas secoes do sapato
        rs = []
        for y, o in ((y0, -.004), (y0, h - .002), ((y0 + y1) / 2, h), (y1, h - .002), (y1, -.004)):
            k = next(i for i in range(len(FOOT) - 1) if FOOT[i + 1][0] <= y <= FOOT[i][0])
            t = (FOOT[k][0] - y) / (FOOT[k][0] - FOOT[k + 1][0])
            w, top = (FOOT[k][n] * (1 - t) + FOOT[k + 1][n] * t + o for n in (1, 2))
            rs.append([on_foot(s, x, y, z) for x, z in ((-w * .94, .006), (-w, top * .5), (-w * .60, top * .96), (0, top + .004), (w * .60, top * .96), (w, top * .5), (w * .94, .006))])
        g.rings(rs, mat, "foot")
    for s in (1, -1):
        foot_band(s, -.118, -.158, "t1.leather")
        foot_band(s, -.050, -.082, "t1.leather")
    for s in (1, -1):  # tornozeleira
        g.surf(LEGS[s], [(.126, .004), (.129, .018), (.147, .018), (.150, .004)], "t1.leather", "foot", n=8)
        button(g, LEGS[s](1.2 * s, .138, .019), "t0.plain", .007, "foot", V((s, 0, 0)))
    sh("sandalias", "Sandálias", g, ["#4a3630", "#5c443c"], ())

    g = Geo()  # tenis de lona: biqueira e sola de borracha, lingueta, cadarco cruzado
    for s in (1, -1):
        g.rings(foot_rings(s, .009, .010), "t0.cloth", "foot", group="t%d" % s)
        g.surf(LEGS[s], [(.043, .0085), (.088, .0155), (.134, .0155)], "t0.cloth", "foot", n=10, group="t%d" % s, cap=(0, .015))
        sole(g, s, .014, .026, "t1.plain")
        g.rings(foot_rings(s, .0165, top=.044)[4:], "t1.plain", "foot")
        laces(g, s, "t1.plain", .009)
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

    ct = lambda id_, label, g, colors: item("cintura", id_, label, g, colors, bvh=BODY)
    def belt(g):
        torso_shell(g, [(.655, .024), (.659, .031), (.697, .031), (.701, .000)], "t0.leather")
        q = [torso_pt(a, z, .0345) for a, z in ((-.17, .656), (.17, .656), (.17, .701), (-.17, .701))]  # fivela de arame com o pino
        g.tube([q[0].lerp(q[1], .5), q[1], q[2], q[3], q[0], q[0].lerp(q[1], .5)], .0036, "t1.plain", "torso", n=6, up=V((0, -1, 0)))
        g.tube([torso_pt(-.17, .679, .035), torso_pt(.13, .679, .036)], .0028, "t1.plain", "torso", n=5)
        panel(g, torso_pt, ((.18, .661), (.52, .657), (.55, .690), (.18, .695)), .0345, "t0.leather", "torso", .010, 3)  # ponta que sobra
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
               (.152, -.060, .768, .011), (.160, .000, .745, .011), (.135, .070, .735, .011), (.100, .130, .725, .011)], "t1.leather", tree_of(SHIRT), .018, .020, tag="roupa")
    item("costas", "mochila", "Mochila", g, ["#7d8a4e", "#8a5a3a", "#c8573f"], bvh=BODY, extra={"sobre_pele": bare})


def bare(p, tag):
    """Sem manga por baixo a alca desce ate a pele do ombro."""
    if tag != "roupa": return (0, 0, 0)
    return -MOLD["tree"].find_nearest(p)[1] * .012 * smooth(.93, .97, p.z)


SHIRT = Geo()  # molde de camisa: alcas de macacao e mochila se apoiam nele e servem por cima de qualquer peca
SHIRT.trunk([(.56, .016), (.69, .016), (.78, .017), (.825, .017), *((z, .017) for z in HOLE), (1.01, .015), (1.03, .012)], "x", sleeve=[(ARM_T0, .021), (.13, .026)])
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
