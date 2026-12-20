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

OUT = os.path.join(ROOT, "..", "game", "assets")
bpy.ops.wm.read_factory_settings(use_empty=True)
rig = make_armature()
CATALOG = []
PI = math.pi
LEGS = {1: leg_pt(1), -1: leg_pt(-1)}
ARMS = {1: arm_pt(1), -1: arm_pt(-1)}

# regioes do corpo que uma roupa pode esconder (bit = indice)
REGIONS = ["nunca", "quadril", "tronco", "braco_alto", "braco_baixo", "antebraco", "mao", "coxa", "canela", "pe", "orelha", "cano", "barra"]


def body_region(p, tag):
    if tag in ("arm", "ombro"):
        q = V((abs(p.x), p.y, p.z)) - SHOULDER
        t = q.dot(ARM_DIR)
        return 0 if t < ARM_T0 else 3 if t < .12 else 4 if t < .17 else 5 if t < .32 else 6
    if tag == "hand.*": return 6
    if tag == "foot": return 9
    if tag == "orelha": return 10
    if p.z < .865 and tag in ("leg", "torso"):
        return 2 if p.z > .64 else 1 if p.z > .43 else 7 if p.z > .28 else 8 if p.z > .12 else 9
    return 0


# ================================================================ corpo
def mirror(p, s): return V((p[0] * s, p[1], p[2]))


def hand(g, s):
    """Punho em bloco facetado, solido separado do braco para marcar o degrau do pulso."""
    o, a, u, f = SHOULDER, ARM_DIR, V((-ARM_DIR.z, 0, ARM_DIR.x)), V((0, -1, 0))
    # t apos o pulso: (lado do corpo, lado de fora, costas, frente, inclinacao). De lado e bem mais larga que de frente
    # a primeira secao e mais larga que o braco: a tampa vira o degrau do pulso
    secs = [(-.014, -.054, .055, .056, .056, 0), (.084, -.067, .088, .102, .078, 0), (.140, -.064, .062, .070, .090, .006), (.176, -.028, .046, .044, .036, .006)]
    X = [0, 8, 12, 20, 24, 32, 36, 44, 48]  # colunas na tela 48x16: frente, quina, fora, quina, costas, quina, dentro, quina
    rings = []
    for t, u0, u1, bk, fr, tilt in secs:
        c, h = (u0 + u1) / 2, (u1 - u0) / 2
        pts = [(fr, c - h * .5), (fr, c + h * .5), (fr * .5, u1), (-bk * .5, u1), (-bk, c + h * .5), (-bk, c - h * .5), (-bk * .5, u0), (fr * .5, u0)]
        rings.append([mirror(o + a * (WRIST_T + t + tilt * (z - c) / h) + f * y + u * z, s) for y, z in pts])
    verts, faces, uvs = [p for r in rings for p in r], [], []
    vv = [1 - (t - secs[0][0]) / .190 for t, *_ in secs]
    for j in range(len(rings) - 1):
        for i in range(8):
            k = (i + 1) % 8
            faces.append((j * 8 + i, j * 8 + k, j * 8 + 8 + k, j * 8 + 8 + i))
            uvs.append(((X[i] / 48, vv[j]), (X[i + 1] / 48, vv[j]), (X[i + 1] / 48, vv[j + 1]), (X[i] / 48, vv[j + 1])))
    for j, v in ((0, .97), (len(rings) - 1, .03)):
        faces.append(tuple(j * 8 + i for i in range(8)))
        uvs.append(tuple((x / 48, v) for x in X[:8]))
    g.add(verts, faces, uvs, "skin.p_mao", "hand.*")


def foot_rings(s, off=0.0, sole=0.0, y0=.070, y1=-.150):
    """Secoes do pe ao longo de Y; 'off' engrossa para virar sapato."""
    prof = [(0, .030, .050), (.12, .044, .078), (.35, .048, .092), (.58, .055, .074), (.80, .056, .054), (.94, .044, .042), (1, .026, .030)]
    out = []
    ya, yb = y0 + off, y1 - off
    for t, w, h in prof:
        y = ya + (yb - ya) * t
        w, h, x = w + off, h + off, LEG_X + .006 * t
        pts = [(-w * .92, 0), (w * .92, 0), (w, h * .45), (w * .66, h * .92), (0, h), (-w * .66, h * .92), (-w, h * .45)]
        out.append([V((s * (x + px), y, pz + sole)) for px, pz in pts])
    return out


def build_body():
    g = Geo()
    g.trunk([(z, 0) for z in (.50, .56, .64, .72, .79, *HOLE, 1.01, 1.035, 1.10)], "skin.p_pele", group="corpo", cap=.004,
            sleeve=[(t, 0) for t in (ARM_T0, .12, .17, .215, .27, .32, .345)], legs=[(z, 0) for z in (.43, .36, .32, .28, .20, .12, .06)])
    for s in (1, -1):
        hand(g, s)
        g.rings(foot_rings(s), "skin", "foot", group="corpo")
    finish(g, "base__corpo", rig, region_fn=body_region, sharp=80)


def build_head():
    g = Geo()
    zs = [1.046, 1.068, 1.105, 1.16, 1.21, 1.27, 1.33, 1.40, 1.45, 1.478]
    g.surf(head_pt, [(z, 0) for z in zs], "skin", "head", n=12, phase=.5, group="cab", cap=(0, -.006))
    # nariz e orelhas
    g.rings([[V((x, y, 1.212)) for x, y in ((-.008, -.160), (.008, -.160), (.004, -.181), (-.004, -.181))],
             [V((x, y, 1.168)) for x, y in ((-.019, -.155), (.019, -.155), (.009, -.203), (-.009, -.203))],
             [V((x, y, 1.152)) for x, y in ((-.014, -.150), (.014, -.150), (.006, -.184), (-.006, -.184))]], "skin", "head", group="cab")
    for s in (1, -1):
        rs = []
        for x, r in ((.160, .024), (.186, .032), (.204, .036), (.206, .022)):
            rs.append([V((s * x, .022 + r * .72 * math.cos(a) + (x - .16) * .4, 1.205 + r * math.sin(a) * 1.15)) for a in [2 * PI * i / 7 for i in range(7)]])
        g.rings(rs, "skin", "orelha", group="cab", cap=(0, .010))
    ob = finish(g, "base__cabeca", rig, shapes=(), sharp=80, region_fn=body_region)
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
build_head()
BODY, SKULL = PRE["base__corpo"], PRE["base__cabeca"]


# ================================================================ registro
def under_hat(p):
    """Achata o cabelo contra a cabeca acima da linha do chapeu."""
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


def hair(id_, label, g, **kw): item("cabelo", id_, label, g, shapes=(), hat_fn=under_hat, bvh=SKULL, sharp=62, **kw)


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


def back(zs, o0=.016, o1=.034, start=112):
    """Colunas da nuca, espelhadas. zs: alturas da ponta, da lateral para o centro."""
    out = []
    for i, z in enumerate(zs):
        a = start + (180 - start) * i / (len(zs) - 1)
        out += [(a, z, o0, o1)] + ([(-a, z, o0, o1)] if a < 179 else [])
    return out


def both(*cols): return [(s * a, z, o0, o1) for a, z, o0, o1 in cols for s in (1, -1)]


def tuft(g, pts, w, th=.45):
    """Ponta solta: lamina curva de 4 lados."""
    g.tube(pts, [(x, x * th) for x in w], "hair.hair", "head", n=4, flat=True)


def cowlick(g, s=1):
    tuft(g, [(.020 * s, -.060, 1.470), (.012 * s, -.085, 1.520), (-.018 * s, -.105, 1.560), (-.052 * s, -.112, 1.572)], [.040, .036, .022, .002])


EAR = both((68, 1.240, .014, .030), (75, 1.178, .010, .030), (83, 1.186, .010, .031), (90, 1.256, .014, .032), (102, 1.258, .014, .034))  # costeleta e contorno da orelha


def build_hair():
    g = Geo()  # curto, penteado para o lado
    mop(g, [(-60, 1.300, .016, .030), (-46, 1.352, .022, .036), (-30, 1.405, .020, .036), (-16, 1.392, .034, .046), (2, 1.352, .046, .054),
            (20, 1.322, .050, .056), (38, 1.300, .044, .050), (56, 1.262, .028, .040)] + EAR + back([1.165, 1.130, 1.105, 1.092], .014, .044), top=.040, crown=(-.012, 0))
    tuft(g, [(-.030, -.085, 1.450), (-.052, -.130, 1.500), (-.044, -.158, 1.545), (-.016, -.168, 1.575)], [.044, .044, .028, .002])
    tuft(g, [(-.010, .060, 1.480), (-.016, .105, 1.510), (-.010, .150, 1.512)], [.036, .030, .002])
    hair("curto", "Curto penteado", g)

    g = Geo()  # rabo de cavalo com elastico
    mop(g, [(-56, 1.300, .014, .022), (-40, 1.352, .018, .026), (-24, 1.395, .020, .028), (-8, 1.415, .020, .028), (8, 1.392, .028, .032),
            (26, 1.362, .032, .034), (44, 1.322, .028, .030), (58, 1.275, .018, .024)] + EAR + back([1.185, 1.160, 1.145, 1.140], .010, .020), top=.024, crown=(0, .030))
    g.tube([(0, .135, 1.425), (0, .175, 1.452), (0, .205, 1.470)], [.044, .036, .040], "hair.hair", "tail", n=8)
    g.tube([(0, .178, 1.452), (0, .208, 1.470)], [.047, .047], "t0.plain", "tail", n=8)
    g.tube([(0, .200, 1.468), (0, .262, 1.486), (0, .318, 1.420), (0, .330, 1.310), (0, .308, 1.190), (0, .262, 1.080)],
           [(.036, .036), (.070, .058), (.088, .066), (.082, .058), (.058, .042), (.004, .004)], "hair.hair", "tail", n=7, up=V((1, 0, 0)))
    hair("rabo_de_cavalo", "Rabo de cavalo", g, colors=["#3f7fc4"])

    g = Geo()  # longo e liso, atras das orelhas
    ends = [.955, .920, .935, .905, .925, .900]
    mop(g, [(-58, 1.297, .018, .030), (-44, 1.364, .026, .036), (-30, 1.350, .030, .038), (-15, 1.368, .032, .040), (0, 1.354, .032, .040),
            (15, 1.372, .032, .040), (30, 1.350, .030, .038), (44, 1.362, .026, .036), (58, 1.297, .018, .030)] + EAR + back(ends, .018, .034, 110), top=.030)
    hair("longo", "Longo", g)

    g = Geo()  # franja para o lado e rabo baixo
    mop(g, [(-60, 1.255, .020, .032), (-44, 1.300, .034, .042), (-28, 1.318, .044, .050), (-10, 1.345, .044, .050), (8, 1.385, .032, .044),
            (22, 1.402, .020, .036), (38, 1.350, .022, .036), (56, 1.270, .018, .030)] + EAR + back([1.160, 1.130, 1.115, 1.110], .012, .030), top=.034, crown=(.010, .010))
    g.tube([(0, .150, 1.190), (0, .205, 1.172)], [.050, .038], "hair.hair", "tail", n=8, up=V((1, 0, 0)))
    g.tube([(0, .198, 1.176), (0, .226, 1.164)], [.044, .044], "t0.plain", "tail", n=8, up=V((1, 0, 0)))
    g.tube([(0, .218, 1.168), (0, .268, 1.130), (0, .280, 1.060), (0, .256, .965)], [(.034, .034), (.054, .062), (.046, .056), (.003, .004)], "hair.hair", "tail", n=7, up=V((1, 0, 0)))
    cowlick(g)
    hair("rabo_baixo", "Rabo baixo", g, colors=["#2f8a68"])

    g = Geo()  # chanel com franja reta
    mop(g, [(a, 1.322 + (.010 if i % 2 else 0), .034, .042) for i, a in enumerate(range(-42, 43, 14))]
        + both((55, 1.200, .032, .046), (68, 1.085, .030, .054), (84, 1.070, .034, .058), (100, 1.075, .034, .058)) + back([1.070, 1.080, 1.070, 1.080], .022, .052, 118), top=.032, thick=.030)
    hair("chanel", "Chanel", g, hides=("orelha",))

    g = Geo()  # cachos presos
    cap(g, hairline(1.390, 1.235, 1.13), .018)
    for a, z, r in ((-62, 1.32, .046), (-44, 1.385, .056), (-22, 1.425, .060), (4, 1.435, .062), (28, 1.415, .060), (48, 1.365, .054), (66, 1.30, .044),
                    (12, 1.475, .058), (-16, 1.478, .054)):
        g.ball(H(a, z, .024), r, "hair.hair", "head", n=7, m=5)
    for a in (0, 72, 144, 216, 288):
        r = math.radians(a)
        g.ball((.046 * math.sin(r), .205 + .020 * abs(math.cos(r)), 1.30 + .046 * math.cos(r)), .054, "hair.hair", "head", n=7, m=5)
    hair("cachos", "Cachos presos", g)

    g = Geo()  # calvo com laterais
    for s in (1, -1):
        g.patch(head_pt, s * PI * .40, s * PI * 1.002, 1.135, 1.325, .010, "hair.hair", "head", nu=6, nv=3, thick=.026)
        lock(g, [H(70 * s, 1.30, .006), H(70 * s, 1.23, .012), H(66 * s, 1.15, .010)], [.018, .022, .006])
        for a in (100, 125, 150, 172):
            lock(g, [H(a * s, 1.315, .000), H(a * s, 1.24, .016), H((a + 4) * s, 1.14, .012)], [.026, .038, .010])
    hair("calvo", "Calvo com laterais", g)

    g = Geo()  # tranças
    mop(g, both((10, 1.392, .024, .030), (26, 1.352, .030, .034), (42, 1.318, .028, .034), (58, 1.275, .018, .028)) + [(0, 1.425, .010, .020)]
        + EAR + back([1.170, 1.140, 1.125, 1.120], .010, .026), top=.026)
    for s in (1, -1):
        pts = [V((s * (.196 + .012 * math.sin(i)), .030 - .012 * i, 1.165 - .052 * i)) for i in range(4)]
        for i, p in enumerate(pts): g.ball(p, .040 - .0025 * i, "hair.hair", "head", n=6, m=4, squash=(1, 1, .95))
        e = pts[-1]
        g.tube([e + V((0, 0, -.026)), e + V((0, 0, -.044))], [.023, .023], "t0.plain", "head", n=6, up=V((0, 1, 0)))
        g.tube([e + V((0, 0, -.040)), e + V((0, 0, -.066)), e + V((0, 0, -.100))], [.018, .029, .004], "hair.hair", "head", n=6, up=V((0, 1, 0)))
    hair("trancas", "Tranças", g, colors=["#c8473f"])


def build_beards():
    b = lambda id_, label, g: item("barba", id_, label, g, shapes=(), bvh=SKULL, sharp=62)
    def stache(g):
        for s in (1, -1):
            g.tube([(s * .002, -.190, 1.158), (s * .034, -.192, 1.152), (s * .066, -.176, 1.134), (s * .088, -.158, 1.112)],
                   [(.017, .019), (.018, .021), (.014, .016), (.004, .004)], "hair.hair", "head", n=6)
    def beard(g, drop):
        def f(th, v, o):
            if v > 0: return head_pt(th, 1.135 - .085 * math.cos(th) ** 2 * (1 - v) + .085 * v * abs(math.sin(th)) ** 2, o)
            return head_pt(th, 1.075, o + .004) + V((0, -.010 * math.cos(th), v * drop * math.cos(th) ** 2))
        n, rows = 12, [.45, 0, -.5, -1]
        ang = [math.radians(-82 + 164 * i / n) for i in range(n + 1)]
        outer = [[f(a, v, {.45: .003, 0: .014, -.5: .014}.get(v, -.010)) for a in ang] for v in rows]
        inner = [[f(a, v, -.016 if v > -1 else -.030) for a in ang] for v in rows]
        g.rings([[r[i] for r in outer] + [r[i] for r in reversed(inner)] for i in range(n + 1)], "hair.hair", "head")
    g = Geo(); stache(g); b("bigode", "Bigode", g)
    g = Geo(); beard(g, .035); b("barba_curta", "Barba curta", g)
    g = Geo(); beard(g, .13); stache(g); b("barba_longa", "Barba longa", g)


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
        g.tube([(s * .010, .236, 1.250), (s * .045, .262, 1.215), (s * .070, .268, 1.150)], [(.014, .010), (.034, .012), (.010, .006)], "t0.cloth", "head", n=6, up=Y)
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


# ================================================================ roupas de cima
def torso_shell(g, levels, mat, group=None, n=12, **kw): g.surf(torso_pt, levels, mat, "torso", n=n, group=group, **kw)


def sleeves(g, levels, mat, group="roupa", n=8, **kw):
    for s in (1, -1): g.surf(ARMS[s], levels, mat, "arm", n=n, group=group, **kw)


def buttons(g, zs, off, mat, th=0):
    for z in zs:
        p = torso_pt(th, z, off)
        g.tube([p + V((0, .004, 0)), p + V((0, -.007, 0))], .0095, mat, "torso", n=6)


def collar(g, mat, off=.016, drop=.05):
    """Gola em duas abas."""
    g.surf(torso_pt, [(1.005, off + .004), (1.045, off + .010), (1.052, off - .004)], mat, "torso", n=12)
    for s in (1, -1):
        a, b, c = V((s * .010, -.100, 1.010)), V((s * .082, -.074, 1.030)), V((s * .060, -.128, 1.010 - drop))
        d = V((0, -.011, .004))
        vs = [a, b, c, a + d, b + d, c + d]
        fs = [(0, 1, 2), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)]
        g.add(vs, fs, [tuple((vs[i].x / TILE, vs[i].z / TILE) for i in f) for f in fs], mat, "torso", flat=True)


def top(id_, label, g, colors, hides): item("cima", id_, label, g, colors, hides, bvh=BODY, region_fn=lambda p, tag: 12 if tag == "torso" and p.z < .69 else 0)


def build_tops():
    T = ("tronco",)
    base = lambda o, z0=.56: [(z0, o), (.64, o), (.69, o), (.72, o), (.79, o), *((z, o) for z in HOLE), (1.01, o)]
    g = Geo()
    g.trunk(base(.013) + [(1.030, .010)], "t0.p_camiseta", sleeve=[(ARM_T0, .018), (.125, .024)])
    sleeves(g, [(.108, .0285), (.130, .0295)], "t1.cloth", None, cap=(0, .02))
    g.surf(torso_pt, [(1.012, .012), (1.034, .016), (1.040, .004)], "t1.cloth", "torso")
    top("camiseta", "Camiseta", g, ["#f4efe4", "#e3dccb"], T + ("braco_alto",))

    g = Geo()
    g.trunk(base(.015) + [(1.030, .012)], "t0.cloth", sleeve=[(ARM_T0, .020), (.130, .025)])
    sleeves(g, [(.110, .026), (.114, .033), (.146, .034), (.150, .026)], "t1.cloth", None, cap=(0, .02))
    collar(g, "t0.cloth", .018)
    g.patch(torso_pt, -.07, .07, .70, 1.0, .021, "t0.cloth", "torso", nu=1, nv=5, thick=.014)
    buttons(g, (.75, .84, .93), .021, "t2.wood")
    for s in (1, -1):
        g.patch(torso_pt, s * .52 - .26, s * .52 + .26, .825, .900, .023, "t0.cloth", "torso", thick=.014)
        g.patch(torso_pt, s * .52 - .29, s * .52 + .29, .888, .912, .028, "t1.cloth", "torso", nv=1, thick=.016)
    top("explorador", "Camisa de explorador", g, ["#c98a4b", "#f0e2c0", "#6b4128"], T + ("braco_alto",))

    g = Geo()
    g.trunk(base(.013) + [(1.030, .010)], "t0.plain", cap=.01, sleeve=[(ARM_T0, .032), (.105, .036), (.132, .022), (.140, .014)])
    sleeves(g, [(.132, .014), (.136, .021), (.154, .021), (.158, .013)], "t1.plain", None, cap=(0, .01))
    collar(g, "t1.plain", .014, .035)
    buttons(g, (.70, .78, .86, .93), .015, "t1.wood")
    top("blusa", "Blusa bufante", g, ["#fbf6ec", "#f6ead4"], T + ("braco_alto",))

    g = Geo()
    torso_shell(g, [(.765, .010), (.772, .018), (.82, .016), (.875, .016), (.925, .015), (.932, .006)], "t0.knit", n=16)
    torso_shell(g, [(.758, .016), (.764, .022), (.784, .022), (.790, .014)], "t1.cloth", n=16)
    torso_shell(g, [(.912, .014), (.916, .020), (.934, .020), (.938, .008)], "t1.cloth", n=16)
    top("faixa", "Top faixa", g, ["#b9707c", "#a35c6b"], ())

    g = Geo()
    g.trunk([(.545, .018), (.565, .030), (.64, .032), (.69, .030), (.72, .026), (.79, .022), *((z, .020) for z in HOLE), (1.01, .018), (1.03, .012)], "t0.knit",
            sleeve=[(ARM_T0, .023), (.12, .026), (.18, .026), (.25, .027), (.315, .025)])
    torso_shell(g, [(.530, .018), (.534, .030), (.572, .038), (.580, .030)], "t1.knit", cap=(.03, 0))
    sleeves(g, [(.300, .020), (.304, .032), (.338, .028), (.342, .016)], "t1.knit", None, cap=(0, .01))
    g.surf(torso_pt, [(1.005, .018), (1.018, .030), (1.050, .030), (1.058, .014)], "t1.knit", "torso")
    top("sueter", "Suéter", g, ["#4f8a8b", "#f0dfbf"], T + ("quadril", "braco_alto", "braco_baixo", "antebraco"))

    g = Geo()
    torso_shell(g, base(.013)[:-2] + [(.965, .012), (.972, .002)], "t0.stripes")
    for s in (1, -1):
        g.tube([(s * .076, -.098, .94), (s * .080, -.086, .985), (s * .078, -.030, 1.022), (s * .078, .030, 1.022), (s * .080, .098, .985), (s * .076, .106, .94)],
               [(.022, .008)] * 6, "t0.plain", "torso", n=6, up=[V(u) for u in ((0, -1, .1), (0, -1, .6), (0, -.2, 1), (0, .2, 1), (0, 1, .6), (0, 1, .1))])
    top("regata", "Regata", g, ["#f3e9d6"], T)

    g = Geo()  # tudo pintado na textura: gola, botoes e bolso
    g.trunk(base(.013) + [(1.030, .010)], "t0.p_gola", sleeve=[(ARM_T0, .017), (.13, .022)])
    sleeves(g, [(.116, .0245), (.134, .0255)], "t0.cloth", None, cap=(0, .02))
    g.surf(torso_pt, [(1.010, .012), (1.032, .017), (1.040, .004)], "t0.cloth", "torso")
    top("gola_botao", "Camisa com botões", g, ["#8d9c4c"], T + ("braco_alto",))

    g = Geo()
    g.trunk(base(.012)[:-2] + [(.962, .012), (.968, .003)], "t0.p_regata")
    for s in (1, -1):
        g.tube([(s * .082, -.098, .93), (s * .088, -.084, .985), (s * .088, -.030, 1.014), (s * .088, .034, 1.014), (s * .088, .096, .985), (s * .082, .108, .93)],
               [(.026, .008)] * 6, "t0.plain", "torso", n=6, up=[V(u) for u in ((0, -1, .1), (0, -1, .6), (0, -.2, 1), (0, .2, 1), (0, 1, .6), (0, 1, .1))])
    top("regata_lisa", "Regata lisa", g, ["#efe6cf"], T)


# ================================================================ roupas de baixo
def legs_shell(g, levels, mat, group="roupa", n=8, **kw):
    for s in (1, -1): g.surf(LEGS[s], levels, mat, "leg", n=n, group=group, **kw)


def waist(g, mat, o=.018, z0=.655, z1=.700):
    torso_shell(g, [(z0, o - .006), (z0 + .004, o + .004), (z1 - .004, o + .004), (z1, -.003)], mat)


def bottom(id_, label, g, colors, hides): item("baixo", id_, label, g, colors, hides, bvh=BODY)


def skirt(g, levels, mat, n=16, tag="skirt", **kw):
    ang = [2 * PI * (i + .5) / n for i in range(n)]
    g.rings([[V((rx * sup(a, 2.1)[0], .004 - ry * sup(a, 2.1)[1], z)) for a in ang] for z, rx, ry in levels], mat, tag, **kw)


def build_bottoms():
    hip = lambda o: [(SPLIT_Z, o), (.56, o), (.62, o), (.68, o - .002)]
    g = Geo()
    g.trunk(hip(.018), "t0.cloth", legs=[(.41, .020), (.35, .022), (.30, .022), (.25, .022), (.18, .022), (.105, .024)])
    waist(g, "t0.cloth")
    for s in (1, -1): g.patch(LEGS[s], s * 1.25 - .5, s * 1.25 + .5, .34, .43, .032, "t0.cloth", "leg", thick=.016)
    bottom("calca", "Calça", g, ["#8a5a3a"], ("quadril", "coxa", "canela", "cano"))

    g = Geo()
    g.trunk(hip(.018), "t0.cloth", cap=.03, legs=[(.41, .022), (.378, .030), (.350, .034)])
    for s in (1, -1): g.surf(LEGS[s], [(.374, .034), (.370, .041), (.338, .042), (.334, .034)], "t1.cloth", "thigh.*", n=8, cap=(0, .02))
    waist(g, "t1.cloth")
    bottom("bermuda", "Bermuda", g, ["#a9804f", "#8f6a3f"], ("quadril",))

    g = Geo()  # jeans com barra dobrada, detalhes pintados
    g.trunk(hip(.016), "t0.p_jeans", cap=.03, legs=[(.41, .018), (.35, .018), (.30, .020), (.25, .018), (.165, .022)])
    legs_shell(g, [(.178, .025), (.174, .031), (.112, .033), (.108, .024)], "t1.cloth", None, cap=(0, .02))
    waist(g, "t0.cloth", .018)
    bottom("jeans", "Jeans com barra", g, ["#4d4763", "#d9d2d6"], ("quadril", "coxa", "canela", "cano"))

    g = Geo()
    g.trunk(hip(.016), "t0.p_short", cap=.03, legs=[(.43, .020), (.405, .023), (.385, .022)])
    for s in (1, -1): g.surf(LEGS[s], [(.408, .024), (.404, .031), (.372, .031), (.368, .022)], "t0.cloth", "thigh.*", n=8, cap=(0, .02))
    waist(g, "t0.cloth", .018)
    bottom("short", "Short", g, ["#a07c56"], ("quadril",))

    g = Geo()  # macacao jeans
    g.trunk([(SPLIT_Z, .025), (.56, .027), (.64, .031), (.70, .032), (.725, .026)], "t0.p_macacao", cap=.03,
            legs=[(.40, .027), (.35, .030), (.30, .032), (.25, .034), (.165, .038)])
    legs_shell(g, [(.185, .040), (.180, .048), (.130, .050), (.126, .038)], "t1.denim", None, cap=(0, .02))
    g.patch(torso_pt, -.74, .74, .70, .905, .034, "t0.denim", "torso", nu=4, nv=3, taper=.16, thick=.016)
    g.patch(torso_pt, -.64, .64, .890, .912, .039, "t1.denim", "torso", nu=4, nv=1, thick=.018)
    g.patch(torso_pt, -.34, .34, .755, .845, .043, "t1.denim", "torso", nu=2, nv=1, thick=.014)
    g.patch(torso_pt, PI - .62, PI + .62, .70, .80, .032, "t0.denim", "torso", nu=4, nv=2, taper=.3, thick=.016)
    for s in (1, -1):
        g.tube([(s * .074, -.142, .885), (s * .080, -.136, .955), (s * .080, -.082, 1.018), (s * .078, -.010, 1.046), (s * .076, .060, 1.030), (s * .066, .124, .965), (s * .046, .140, .87), (s * .034, .138, .78)],
               [(.019, .007)] * 8, "t0.denim", "torso", n=6, up=[V(u) for u in ((0, -1, .1), (0, -1, .4), (0, -1, 1), (0, 0, 1), (0, .7, 1), (0, 1, .4), (0, 1, .1), (0, 1, 0))])
        p = V((s * .074, -.147, .893))
        g.tube([p, p + V((0, -.012, 0))], .015, "t2.plain", "torso", n=8)
        g.patch(LEGS[s], s * .10 - .52, s * .10 + .52, .262, .345, .042, "t1.denim", "leg", thick=.016)
        g.patch(torso_pt, s * 1.12 - .30, s * 1.12 + .30, .53, .61, .042, "t1.denim", "torso", thick=.016)
    bottom("macacao", "Macacão jeans", g, ["#5b8fcf", "#7fb0e2", "#e8c35a"], ("quadril", "coxa", "canela", "cano", "barra"))

    g = Geo()  # saia longa com avental
    L = [(.715, .146, .120), (.66, .162, .132), (.58, .184, .156), (.46, .204, .182), (.32, .222, .204), (.185, .236, .220)]
    skirt(g, L, "t0.cloth", cap=(0, .08))
    skirt(g, [(.232, .237, .221), (.228, .240, .224), (.200, .242, .226), (.196, .238, .222)], "t2.cloth", cap=(0, .02))
    prof = sorted(L)
    def sk(th, z, o):
        rx, ry = lerp_profile(prof, z)
        a, b = sup(th, 2.1)
        return V(((rx + o) * a, .004 - (ry + o) * b, z))
    g.patch(sk, -.92, .92, .245, .700, .012, "t1.cloth", "skirt", nu=5, nv=5, thick=.016, taper=.1)
    g.patch(sk, -.94, .94, .262, .280, .016, "t2.cloth", "skirt", nu=5, nv=1, thick=.014)
    torso_shell(g, [(.672, .020), (.676, .032), (.716, .032), (.722, .012)], "t1.cloth")
    for s in (1, -1):
        g.tube([(s * .008, .134, .695), (s * .045, .160, .722), (s * .080, .152, .706)], [(.010, .010), (.030, .012), (.020, .010)], "t1.cloth", "pelvis", n=6, up=V((0, 1, 0)))
        g.tube([(s * .008, .140, .690), (s * .026, .190, .600), (s * .036, .212, .500)], [(.012, .007), (.020, .007), (.026, .006)], "t1.cloth", "skirt", n=6, up=V((0, 1, 0)))
    bottom("saia_avental", "Saia com avental", g, ["#6b5a52", "#8d7a6c", "#b8423f"], ("barra", "quadril", "coxa"))

    g = Geo()
    skirt(g, [(.700, .138, .114), (.655, .156, .126), (.58, .180, .146), (.48, .200, .168), (.385, .214, .186)], "t0.floral", cap=(0, .06), tile=.55)
    waist(g, "t1.cloth", .014, .672, .705)
    bottom("saia_floral", "Saia floral", g, ["#ffffff", "#2f5a4a"], ("barra", "quadril",))

    g = Geo()
    n = 24
    rs = []
    for z, r, pl in ((.700, .140, 0), (.65, .160, .004), (.56, .188, .012), (.44, .214, .020), (.345, .230, .024)):
        ring = []
        for k in range(n):
            a, o = 2 * PI * k / n, pl * (1 if k % 2 else -1)
            ring.append(V(((r + o) * math.sin(a), .004 - (r * .86 + o) * math.cos(a), z)))
        rs.append(ring)
    g.rings(rs, "t0.plaid", "skirt", cap=(0, .06))
    waist(g, "t1.cloth", .014, .672, .705)
    bottom("saia_pregas", "Saia de pregas", g, ["#a8424a", "#5a2730"], ("barra", "quadril",))


# ================================================================ sapatos
def build_shoes():
    sh = lambda id_, label, g, colors, hides=("pe",), **kw: item("pes", id_, label, g, colors, hides, bvh=BODY, **kw)
    def sole(g, s, off, h, mat, y0=.070, y1=-.150):
        rs = []
        for t, w in ((0, .030), (.12, .046), (.35, .048), (.58, .056), (.80, .057), (.94, .046), (1, .028)):
            y = y0 + off + (y1 - off - y0 - off) * t
            x = LEG_X + .006 * t
            rs.append([V((s * (x + px * (w + off)), y, z)) for px, z in ((-1, .0), (1, .0), (1, h), (-1, h))])
        g.rings(rs, mat, "foot")
    g = Geo()
    for s in (1, -1):
        g.rings(foot_rings(s, .020, .014), "t0.leather", "foot", group="bota%d" % s)
        g.surf(LEGS[s], [(.05, .016), (.10, .018), (.17, .014), (.228, .015)], "t0.leather", "leg", n=8, group="bota%d" % s, cap=(0, .02))
        g.surf(LEGS[s], [(.205, .014), (.210, .021), (.240, .021), (.245, .014)], "t2.cloth", "leg", n=8, cap=(0, .02))
        sole(g, s, .026, .024, "t1.leather")
        for y, z in ((-.052, .112), (-.078, .100), (-.030, .128)):
            g.tube([(s * LEG_X - .028, y, z), (s * LEG_X, y - .004, z + .010), (s * LEG_X + .028, y, z)], .006, "t1.plain", "foot", n=5)
    sh("botas", "Botas", g, ["#6b4530", "#4a2f22", "#dfe6ea"], region_fn=lambda p, tag: 11 if p.z > .18 else 0)

    g = Geo()
    for s in (1, -1):
        g.rings(foot_rings(s, .020, .018)[2:], "t0.leather", "foot")
        sole(g, s, .024, .034, "t1.wood")
        g.patch(lambda u, v, o: V((s * LEG_X + u, -.085 + v, .105 + o - abs(u) * .6 + v * .28)), -.036, .036, -.012, .012, .006, "t1.wood", "foot", nu=2, nv=1, thick=.01)
    sh("tamancos", "Tamancos", g, ["#d9b24c", "#8a6230"], ())

    g = Geo()
    for s in (1, -1):
        sole(g, s, .010, .020, "t0.leather")
        x = s * (LEG_X + .004)
        arch = [(x - .062, -.072, .016), (x - .058, -.072, .051), (x - .031, -.072, .082), (x + .031, -.072, .082), (x + .058, -.072, .051), (x + .062, -.072, .016)]
        g.tube(arch, [(.018, .006)] * 6, "t1.leather", "foot", n=4, up=[V(u) for u in ((-1, 0, .1), (-1, 0, .5), (-.3, 0, 1), (.3, 0, 1), (1, 0, .5), (1, 0, .1))])
        g.tube([(x, -.135, .045), (x, -.110, .068), (x, -.072, .084), (x, -.030, .104)], [(.009, .006)] * 4, "t1.leather", "foot", n=4)
        g.surf(LEGS[s], [(.098, .004), (.102, .010), (.120, .010), (.124, .003)], "t1.leather", "foot", n=8)
    sh("sandalias", "Sandálias", g, ["#4a3630", "#5c443c"], ())

    g = Geo()
    for s in (1, -1):
        g.rings(foot_rings(s, .014, .014), "t0.cloth", "foot", group="t%d" % s)
        g.surf(LEGS[s], [(.043, .0085), (.088, .0175), (.128, .0165)], "t0.cloth", "foot", n=8, group="t%d" % s, cap=(0, .015))
        sole(g, s, .020, .030, "t1.plain")
        for y, z in ((-.050, .104), (-.076, .092), (-.100, .080)):
            g.tube([(s * LEG_X - .026, y, z), (s * LEG_X, y - .003, z + .008), (s * LEG_X + .026, y, z)], .0055, "t1.plain", "foot", n=5)
        g.surf(LEGS[s], [(.130, .004), (.134, .010), (.160, .010), (.164, .002)], "t1.knit", "leg", n=8)
    sh("tenis", "Tênis", g, ["#c94f43", "#f4efe4"])


# ================================================================ acessorios
def build_extras():
    Y = V((0, 1, 0))
    nk = lambda id_, label, g, colors: item("pescoco", id_, label, g, colors, bvh=BODY)
    def scarf_ring(g, mat): g.surf(torso_pt, [(1.000, .030), (1.014, .046), (1.044, .046), (1.062, .026)], mat, "torso", n=12)
    g = Geo()
    scarf_ring(g, "t0.cloth")
    for s in (1, -1):
        g.tube([(s * .004, -.122, 1.016), (s * .026, -.146, .975), (s * .040, -.150, .918)], [(.016, .012), (.030, .012), (.008, .006)], "t0.cloth", "chest", n=6, up=Y)
    g.ball((0, -.126, 1.018), .021, "t0.cloth", "chest", n=6, m=4)
    nk("bandana", "Lenço no pescoço", g, ["#4e8a52"])
    g = Geo()
    c = V((0, -.136, .990))
    for s in (1, -1):
        g.tube([c, c + V((s * .032, -.004, .010)), c + V((s * .062, 0, .006))], [(.010, .010), (.024, .014), (.030, .010)], "t0.cloth", "chest", n=6, up=Y)
        g.tube([c, c + V((s * .016, -.006, -.040)), c + V((s * .026, -.008, -.075))], [(.010, .007), (.015, .007), (.018, .005)], "t0.cloth", "chest", n=6, up=Y)
    g.ball(c + V((0, -.006, 0)), .016, "t0.cloth", "chest", n=6, m=4)
    nk("laco", "Laço", g, ["#c8383f"])
    g = Geo()
    scarf_ring(g, "t0.knit")
    g.tube([(.050, -.112, 1.020), (.062, -.150, .960), (.064, -.160, .860), (.062, -.160, .780)], [(.026, .014), (.034, .014), (.036, .013), (.037, .012)], "t0.knit", "torso", n=6, up=Y)
    g.tube([(.062, -.160, .800), (.061, -.160, .765)], [(.040, .016), (.041, .015)], "t1.knit", "torso", n=6, up=Y)
    nk("cachecol", "Cachecol", g, ["#c8573f", "#f0dfbf"])

    ct = lambda id_, label, g, colors: item("cintura", id_, label, g, colors, bvh=BODY)
    def belt(g):
        torso_shell(g, [(.655, .026), (.659, .033), (.697, .032), (.701, .000)], "t0.leather")
        g.patch(torso_pt, -.22, .22, .650, .706, .039, "t1.plain", "torso", nu=2, nv=1, thick=.014)
        g.patch(torso_pt, -.12, .12, .664, .692, .042, "t0.leather", "torso", nu=1, nv=1, thick=.014)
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
        return [[V((w * a, y, z0 + (z1 - z0) * b)) for a, b in oct_] for y in (y0, y1)]
    r0, r1 = bx(.130, .118, .215, .66, .985)
    r2 = [p.lerp(V((0, .24, .82)), .12) + V((0, .018, 0)) for p in r1]
    g.rings([r0, r1, r2], "t0.cloth", "chest")
    g.rings(bx(.088, .20, .268, .68, .815), "t1.leather", "chest")
    g.rings(bx(.134, .16, .246, .885, .995), "t1.leather", "chest")
    g.tube([(-.155, .165, 1.022), (.155, .165, 1.022)], .042, "t2.stripes", "chest", n=8, up=Y, tile=.12)
    for s in (1, -1):
        g.tube([(s * .092, .125, .955), (s * .092, .080, 1.030), (s * .094, .0, 1.054), (s * .096, -.090, 1.028), (s * .100, -.142, .945), (s * .118, -.130, .84), (s * .160, -.050, .765), (s * .140, .100, .735)],
               [(.019, .008)] * 8, "t1.leather", "torso", n=6, up=[V(u) for u in ((0, .4, 1), (0, .5, 1), (0, 0, 1), (0, -.8, 1), (0, -1, .2), (.3 * s, -1, 0), (s, -.4, 0), (s, .6, 0))])
    item("costas", "mochila", "Mochila", g, ["#7d8a4e", "#8a5a3a", "#c8573f"], bvh=BODY)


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
