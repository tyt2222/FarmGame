"""Procura defeitos de modelagem num .glb: z-fighting (faces de pecas diferentes no mesmo plano, sobrepostas) e frestas
numa quina (duas superficies viradas para lados diferentes que nao se encontram, como tabuas de duas paredes que param na
quina). Frestinhas entre tabuas do mesmo plano (piso do pier, deck) sao do estilo e nao contam; para ver tambem as vazadas
(da para ver atras por elas) use --through.
Z-fighting enterrado dentro de outra peca tambem nao conta: nao aparece.

Uso:
  blender -b --factory-startup --python-exit-code 1 -P tools/check_model.py -- game/assets/town.glb [outro.glb ...]
          [--since antes.glb] [--apart int_] [--variants peixe_] [--skip colisao] [--no-gaps] [--through]

  --apart PREFIXO  pecas com esse prefixo nao aparecem junto das outras no jogo (ex.: o interior do farol): checadas a parte
  --variants A,B,C  pecas com esses prefixos sao alternativas (so uma aparece por vez): nao sao comparadas entre si.
                   Nomes com numero ja contam: toldo_0 e toldo_1 sao alternativas; placa_1 e placa_1_texto andam juntas
                   e nao sao comparadas com placa_2 nem com placa_2_texto (cada numero e posto no lugar pelo jogo).
  --since ANTES    so as pecas novas ou mexidas em relacao a esse outro .glb (as outras contam so como vizinhas)
  --skip TEXTO     ignora pecas cujo nome tem esse texto (padrao: colisao)
  --through        conta tambem as frestas vazadas (muitas sao de proposito: revise uma a uma)
  --no-gaps        so z-fighting (as frestas levam alguns segundos por modelo)

As coordenadas do relatorio sao do Blender (Z para cima); no Godot: (x, z, -y).
Sai com codigo 1 se achar algum defeito, para dar para usar no build.
"""
import math, re, sys
import bpy, bmesh
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

# z-fighting
PLANE_TOL = .003        # faces a menos disso do mesmo plano brigam na tela
NORMAL_TOL = .9995
MIN_OVERLAP = 2e-4      # m2 (1,4 cm de lado): menos que isso nao aparece
# frestas
STEP = .01              # espaco entre raios ao longo da linha
LINE_GAP = .04          # espaco entre as linhas
MAX_SLIT = .035         # mais largo que isso e abertura de proposito (janela, vao entre postes)
JUMP = .08              # o raio do meio vai pelo menos isso mais fundo que os vizinhos
SAME = .04              # os dois vizinhos batem na mesma superficie (profundidade parecida)


def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = {"files": [], "apart": [], "variants": [], "skip": ["colisao"], "gaps": True, "through": False, "since": None}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--apart":
            out["apart"].append(argv[i + 1]); i += 1
        elif a == "--variants":
            out["variants"].append(tuple(argv[i + 1].split(","))); i += 1
        elif a == "--skip":
            out["skip"].append(argv[i + 1]); i += 1
        elif a == "--since":
            out["since"] = argv[i + 1]; i += 1
        elif a == "--through":
            out["through"] = True
        elif a == "--no-gaps":
            out["gaps"] = False
        else:
            out["files"].append(a)
        i += 1
    return out


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def triangles(obs):
    """Triangulos no mundo: lista de (a, b, c, normal, objeto, ilha)."""
    out = []
    for ob in obs:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bm.transform(ob.matrix_world)
        bm.verts.ensure_lookup_table()
        # ilhas: pecas soltas dentro da mesma malha (uma tabua nao briga com ela mesma)
        island, n = {}, 0
        for v in bm.verts:
            if v.index in island:
                continue
            stack = [v]
            island[v.index] = n
            while stack:
                for e in stack.pop().link_edges:
                    for u in e.verts:
                        if u.index not in island:
                            island[u.index] = n
                            stack.append(u)
            n += 1
        for f in bm.faces:
            if f.calc_area() < 1e-7:
                continue
            k = island[f.verts[0].index]
            pts = [v.co.copy() for v in f.verts]
            for i in range(1, len(pts) - 1):
                out.append((pts[0], pts[i], pts[i + 1], f.normal.copy(), ob.name, k))
        bm.free()
    return out


def shape(t):
    """O mesmo triangulo no mesmo lugar, com folga de 1 mm e sem ligar para a textura."""
    return t[4].split(".")[0], tuple(sorted(tuple(round(x * 1000) for x in p) for p in t[:3]))


def changed(tris, old):
    """Pecas (objeto, ilha) com algum triangulo que nao existia, e a caixa em volta de cada grupo delas."""
    had = {shape(t) for t in old}
    new = {(t[4], t[5]) for t in tris if shape(t) not in had}
    boxes = {}
    for t in tris:
        if (t[4], t[5]) in new:
            b = boxes.setdefault((t[4], t[5]), [V(t[0]), V(t[0])])
            for p in t[:3]:
                b[0], b[1] = V(map(min, b[0], p)), V(map(max, b[1], p))
    groups = []
    for lo, hi in boxes.values():                       # junta as que se encostam: um prop inteiro vira uma caixa so
        near = [g for g in groups if all(g[0][i] < hi[i] + .02 and g[1][i] > lo[i] - .02 for i in range(3))]
        for g in near:
            lo, hi = V(map(min, lo, g[0])), V(map(max, hi, g[1]))
            groups.remove(g)
        groups.append([lo, hi])
    return new, groups


def clip(poly, a, b):
    """Corta o poligono (2D) pelo lado esquerdo da aresta a->b."""
    out = []
    side = lambda p: (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
    for i, p in enumerate(poly):
        q = poly[(i + 1) % len(poly)]
        sp, sq = side(p), side(q)
        if sp >= 0:
            out.append(p)
        if (sp >= 0) != (sq >= 0):
            t = sp / (sp - sq)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def area(poly):
    return abs(sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(poly, poly[1:] + poly[:1]))) / 2


def overlap(t1, t2, n):
    u = n.orthogonal().normalized()
    w = n.cross(u)
    flat = lambda t: [(p.dot(u), p.dot(w)) for p in t[:3]]
    a, b = flat(t1), flat(t2)
    for tri in (a, b):  # anti-horario
        if (tri[1][0] - tri[0][0]) * (tri[2][1] - tri[0][1]) - (tri[1][1] - tri[0][1]) * (tri[2][0] - tri[0][0]) < 0:
            tri.reverse()
    poly = a
    for i in range(3):
        poly = clip(poly, b[i], b[(i + 1) % 3])
        if len(poly) < 3:
            return 0.0
    return area(poly)


def buried(tree, p, n):
    """O trecho esta coberto por outra peca encostada (nao aparece na tela)?"""
    hit = tree.ray_cast(p + n * .002, n, .02)
    return hit[0] is not None


VARIANTS = []
THROUGH = False


def family(name):
    """(familia, escolha) para pecas alternativas; None para as que aparecem sempre."""
    for group in VARIANTS:
        for p in group:
            if name.startswith(p):
                return (group, p if len(group) > 1 else name.split(".")[0])  # um prefixo so: cada nome e uma alternativa
    m = re.match(r"^(.*?)_(\d+)(_.*)?$", name.split(".")[0])
    return (m.group(1), m.group(2)) if m else None


def rivals(a, b):
    fa, fb = family(a), family(b)
    return fa is not None and fb is not None and fa[0] == fb[0] and fa[1] != fb[1]


def zfight(tris, tree, only=None):
    buckets = {}
    for t in tris:
        n = t[3]
        if n.length < .5:
            continue
        d = n.dot(t[0])
        key = (round(n.x * 40), round(n.y * 40), round(n.z * 40), round(d / PLANE_TOL))
        buckets.setdefault(key, []).append(t)
    found = []
    seen = set()
    for key, group in buckets.items():
        others = []
        for dd in (-1, 0, 1):  # o plano pode ter caido no balde vizinho
            others += buckets.get((key[0], key[1], key[2], key[3] + dd), [])
        for t1 in group:
            if only is not None and (t1[4], t1[5]) not in only:
                continue
            lo1 = [min(p[i] for p in t1[:3]) for i in range(3)]
            hi1 = [max(p[i] for p in t1[:3]) for i in range(3)]
            for t2 in others:
                if t2 is t1 or (t1[4], t1[5]) == (t2[4], t2[5]) or rivals(t1[4], t2[4]):
                    continue
                if t1[3].dot(t2[3]) < NORMAL_TOL or abs(t1[3].dot(t1[0]) - t1[3].dot(t2[0])) > PLANE_TOL:
                    continue
                if any(max(p[i] for p in t2[:3]) < lo1[i] - 1e-4 or min(p[i] for p in t2[:3]) > hi1[i] + 1e-4 for i in range(3)):
                    continue
                a = overlap(t1, t2, t1[3])
                if a > MIN_OVERLAP and not buried(tree, (t1[0] + t1[1] + t1[2]) / 3, t1[3]):
                    pair = tuple(sorted([(t1[4], t1[5]), (t2[4], t2[5])]))
                    if pair in seen:
                        continue
                    seen.add(pair)
                    found.append((t1[4], t2[4], (t1[0] + t1[1] + t1[2]) / 3, a))
    return found


def build_tree(tris):
    verts, polys, owner = [], [], []
    for t in tris:
        polys.append((len(verts), len(verts) + 1, len(verts) + 2))
        verts += [t[0], t[1], t[2]]
        owner.append(t[4])
    return BVHTree.FromPolygons(verts, polys) if polys else None, verts, owner


def gaps(tris, tree, verts, owner, box=None):
    if tree is None:
        return []
    lo = V([min(v[i] for v in verts) for i in range(3)])
    hi = V([max(v[i] for v in verts) for i in range(3)])
    if box: lo, hi = box
    mid, radius = (lo + hi) / 2, (hi - lo).length / 2 + (.03 if box else .5)
    found = []
    for k in range(8):
        a = 2 * math.pi * k / 8
        d = V((math.cos(a), math.sin(a), 0))
        side = V((-d.y, d.x, 0))
        start = mid - d * radius
        half_w = abs(side.x) * (hi.x - lo.x) / 2 + abs(side.y) * (hi.y - lo.y) / 2 + .05
        cast = lambda s, z: tree.ray_cast(start + side * s + V((0, 0, z - mid.z)), d, 2 * radius)
        # linhas deitadas (frestas em pe) e de pe (frestas deitadas)
        for along_side in (True, False):
            outer = [lo.z + LINE_GAP / 2 + LINE_GAP * i for i in range(int((hi.z - lo.z) / LINE_GAP))] if along_side else \
                    [-half_w + LINE_GAP * i for i in range(int(2 * half_w / LINE_GAP))]
            inner = [-half_w + STEP * i for i in range(int(2 * half_w / STEP))] if along_side else \
                    [lo.z + STEP * i for i in range(int((hi.z - lo.z) / STEP))]
            for o in outer:
                depth, who, nrm = [], [], []
                for i in inner:
                    hit = cast(i, o) if along_side else cast(o, i)
                    depth.append(hit[3] if hit[0] is not None else 1e9)
                    who.append(owner[hit[2]] if hit[0] is not None else None)
                    nrm.append(hit[1] if hit[0] is not None else None)
                j = 1
                while j < len(depth) - 1:
                    if depth[j] - depth[j - 1] > JUMP:
                        e = j
                        while e < len(depth) and depth[e] - depth[j - 1] > JUMP and (e - j) * STEP <= MAX_SLIT:
                            e += 1
                        corner = nrm[j - 1] is not None and e < len(nrm) and nrm[e] is not None and nrm[j - 1].dot(nrm[e]) < .9
                        through = THROUGH and any(depth[q] > 1e8 for q in range(j, min(e, len(depth))))
                        if e < len(depth) and (e - j) * STEP <= MAX_SLIT and abs(depth[e] - depth[j - 1]) < SAME and depth[j - 1] < 1e8 and (corner or through):
                            s = inner[(j + e - 1) // 2]
                            p = (start + side * s + V((0, 0, o - mid.z)) if along_side else start + side * o + V((0, 0, s - mid.z))) + d * depth[j - 1]
                            found.append((p, (e - j) * STEP, who[j - 1], who[e], d))
                        j = e
                    j += 1
    # junta achados vizinhos (a mesma fresta vista de varias linhas e direcoes)
    merged = []
    for p, w, a, b, dd in found:
        for m in merged:
            if (m[0] - p).length < .15:
                m[2] += 1
                break
        else:
            merged.append([p, w, 1, a, b, dd])
    return [m for m in merged if m[2] >= 2]   # uma linha so pode ser ruido de borda


def report(name, tris, do_gaps, old=None):
    bad = 0
    only, boxes = changed(tris, old) if old is not None else (None, [None])
    tree, verts, owner = build_tree(tris)
    for a, b, p, ar in zfight(tris, tree, only):  # (a arvore tem todas as alternativas: so serve para ver se esta enterrado)
        print("ZFIGHT %s: %s / %s em (%.2f, %.2f, %.2f), %.0f cm2" % (name, a, b, p.x, p.y, p.z, ar * 1e4))
        bad += 1
    if do_gaps:
        first = {}  # frestas: so a primeira de cada familia de alternativas, para elas nao se cobrirem
        for t in tris:
            f = family(t[4])
            if f is not None:
                first.setdefault(f[0], f[1])
        alone = [t for t in tris if family(t[4]) is None or first[family(t[4])[0]] == family(t[4])[1]]
        tree, verts, owner = build_tree(alone)
        for p, w, hits, a, b, dd in (g for box in boxes for g in gaps(alone, tree, verts, owner, box)):
            print("FRESTA %s: entre %s e %s em (%.2f, %.2f, %.2f), ~%.0f cm de largura, vista %d vezes, olhando para (%.1f, %.1f)" % (name, a, b, p.x, p.y, p.z, w * 100, hits, dd.x, dd.y))
            bad += 1
    print("CHECK %s: %d defeito(s)%s" % (name, bad, "" if only is None else " em %d lugar(es) mexido(s)" % len(boxes)))
    return bad


if __name__ == "__main__":
    opt = args()
    VARIANTS += opt["variants"]
    THROUGH = opt["through"]
    total = 0
    before = triangles(load(opt["since"])) if opt["since"] else None
    for path in opt["files"]:
        obs = [o for o in load(path) if not any(s in o.name for s in opt["skip"])]
        groups = {}
        for o in obs:
            key = next((p for p in opt["apart"] if o.name.startswith(p)), "")
            groups.setdefault(key, []).append(o)
        for key, group in groups.items():
            total += report(path.split("/")[-1] + (" [%s*]" % key if key else ""), triangles(group), opt["gaps"], before)
    print("CHECK_TOTAL %d" % total)
    sys.exit(1 if total else 0)
