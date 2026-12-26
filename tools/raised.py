"""Formas do braco erguido. O corpo e modelado com o braco baixo; girado quase meia volta, a pele e a manga so esticavam. Aqui se calcula,
para algumas direcoes do braco (POSES), onde cada vertice deveria ficar: sobre o tronco e o braco inteiros, unidos por uma curva macia, com a
mesma folga que tinha em repouso e sem esticar mais que o necessario. A diferenca vira a chave de forma "erguido_<lado>_<pose>", que
half_shoulder.gd liga conforme o braco sobe."""
import bmesh
import numpy as np
from mathutils import Quaternion, Vector as V
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

# para onde o braco esquerdo aponta (x para fora, -y para a frente, z para cima). As mesmas de half_shoulder.gd, na mesma ordem
POSES = [(.25, -.97, .0), (.29, -.77, .57), (.30, -.60, .74), (.45, -.10, .89), (1, 0, 0)]
TAGS = ("torso", "arm", "ombro", "cling", "roupa")
SOFT = .055       # raio da curva entre o braco e o tronco
REACH = .13       # ate onde, em volta do ombro, o tronco se ajeita
ROOM = .055        # a que distancia do braco a blusa sem manga comeca a abrir caminho para ele
AIR = .004        # folga a mais perto do braco, para a pele nao aparecer entre um ponto do pano e outro
ROUNDS = 80
EVEN = .25        # quanto alisa a cada passada
LONGER = .1       # quanto a forma "braco_<lado>" estica o braco, do ombro ao pulso (half_shoulder.gd)
S = {}


def setup(trunk, arm, pivot, along):
    """trunk e arm: (vertices, faces) fechados, na proporcao final; arm: o esquerdo."""
    S.update(trunk=shell(*trunk), arm=shell(*arm), pivot=V(pivot), along=V(along).normalized())


def shell(verts, faces):
    """A arvore da casca com todas as faces viradas para fora: as tampas do molde vem do avesso."""
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in verts]
    for f in faces: bm.faces.new([vs[i] for i in f])
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    tree = BVHTree.FromBMesh(bm)
    bm.free()
    return tree


def distance(tree, p):
    """Distancia com sinal ate uma casca fechada, e para onde ela cresce."""
    at, n, _, d = tree.find_nearest(p)
    out = p - at
    side = out.dot(n)
    if abs(side) < .35 * d:      # numa quina a normal de uma face so engana: conta quantas vezes um raio atravessa
        hits, q, ray = 0, p.copy(), V((.31, .87, .38)).normalized()
        for _ in range(12):
            h = tree.ray_cast(q, ray)
            if h[0] is None: break
            hits, q = hits + 1, h[0] + ray * 1e-5
        side = -1 if hits % 2 else 1
    s = 1 if side >= 0 else -1
    return d * s, out * (s / d) if d > 1e-6 else n


def field(p, turn, back, soft=SOFT):
    """O corpo com o braco girado: (distancia, direcao), com a emenda arredondada."""
    a, ga = distance(S["trunk"], p)
    b, gb = distance(S["arm"], S["pivot"] + back @ (p - S["pivot"]))
    gb = turn @ gb
    h = max(0, soft - abs(a - b)) / soft
    if a > b: a, ga, gb = b, gb, ga
    return a - h * h * soft / 4, ga.lerp(gb, h / 2)


def shape(P, tags, W, edges, faces, side, pose, under=None, keep=None):
    """P: vertices em repouso (final); W: pesos por osso; under: (repouso, erguido, faces) do que esta embaixo. Devolve {vertice: deslocamento em repouso}."""
    flip = lambda p: V((p.x * side, p.y, p.z))
    n = "L" if side > 0 else "R"
    R = [flip(p) for p in P]
    turn = S["along"].rotation_difference(V(pose).normalized())
    half = Quaternion().slerp(turn, .5)
    full, mid = np.array(turn.to_matrix()), np.array(half.to_matrix())
    o = np.array(S["pivot"])
    rest = np.array(R)
    M = np.zeros((len(P), 3, 3))
    for i, w in enumerate(W):
        t = sum(w.values()) or 1
        a = sum(x for b, x in w.items() if b.startswith(("upperarm", "forearm", "hand")) and b.endswith(n)) / t
        h = w.get("axila." + n, 0) / t
        M[i] = full * a + mid * h + np.eye(3) * (1 - a - h)
    posed = np.einsum("nij,nj->ni", M, rest - o) + o
    low = o + np.array((.01, 0, -.07))
    free = []
    for i, p in enumerate(R):
        pulled = np.abs(M[i] - np.eye(3)).max() > .002      # segue o braco, por pouco que seja
        if tags[i] not in TAGS or p.x < .02 and not pulled: continue
        t = (p - S["pivot"]).dot(S["along"])
        if tags[i] in ("arm", "ombro"):
            if t < .11: free.append(i)
        elif pulled or np.linalg.norm(rest[i] - low) < REACH: free.append(i)
    if not free: return {}
    near = {i: [] for i in free}
    for a, b in edges:
        if a in near: near[a].append(b)
        if b in near: near[b].append(a)
    free = [i for i in free if near[i]]
    level = {}
    for i in free:
        a = distance(S["trunk"], R[i])[0]
        level[i] = a if tags[i] == "cling" else min(a, distance(S["arm"], R[i])[0])
    turn3, back = turn.to_matrix(), turn.to_matrix().transposed()
    x = posed.copy()
    whole = pieces(len(P), edges)
    sleeved = {whole[i] for i, t in enumerate(tags) if t in ("arm", "ombro")}
    loose = [i for i in free if whole[i] not in sleeved]
    free = [i for i in free if whole[i] in sleeved]
    if free: relax(free, near, x, rest, M, level, turn3, back)
    # alca, gola, bolso e blusa sem manga vao presos no que esta embaixo: a propria camisa, a pele ou o molde de camisa
    if free: ride(loose, tags, x, rest, rest, x, [f for f in faces if whole[f[0]] in sleeved])
    elif under and "roupa" in tags: ride(loose, tags, x, rest, *under)
    elif under: slip(loose, x, rest, turn3, back, *under)
    if keep is not None: keep.update(rest=rest, now=np.where(np.isin(np.arange(len(P)), free + loose)[:, None], x, posed), faces=faces)
    return undo(free + loose, x, M, rest, o, flip)


def slip(loose, x, rest, turn3, back, was, now, faces):
    """Blusa sem manga: fica no tronco, e o que ficaria dentro do braco erguido escorrega para longe dele, sem dobrar uma parte sobre a outra."""
    skin = shell([V(p) for p in now], faces)
    old = shell([V(p) for p in was], faces)
    air = {}
    for i in loose:
        p = V(rest[i])
        high = distance(S["trunk"], p)[0]
        gap = distance(S["arm"], S["pivot"] + back @ (p - S["pivot"]))[0]
        air[i] = AIR * max(0, min(1, 1 - gap / .12))
        want = gap if gap > ROOM else ROOM - (ROOM - .008) * min(1, (ROOM - gap) / (ROOM + .06))
        for _ in range(16):
            b, g = distance(S["arm"], S["pivot"] + back @ (p - S["pivot"]))
            if b > want - 5e-4: break
            a, n = distance(S["trunk"], p)
            g = turn3 @ g
            g -= n * g.dot(n)
            if g.length < .05: break
            p += g.normalized() * min(.012, (want - b) / max(.4, g.length))
            a, n = distance(S["trunk"], p)
            p += n * (high - a)
        x[i] = p
    # vizinhos andam juntos: desviando cada um por si, uma alca era espremida
    idx = np.array(loose)
    apart = np.linalg.norm(rest[idx][:, None] - rest[idx][None], axis=2)
    share = np.exp(-(apart / .022) ** 2)
    share /= share.sum(1, keepdims=True)
    x[idx] = rest[idx] + share @ (x[idx] - rest[idx])
    up = [max(distance(old, V(rest[i]))[0], min(distance(S["trunk"], V(rest[i]))[0], .012)) + air[i] for i in loose]
    for k in range(10):      # por fora da pele como ela ficou
        push = np.zeros((len(loose), 3))
        for n, i in enumerate(loose):
            f, g = distance(skin, V(x[i]))
            if f < up[n]: push[n] = np.array(g) * min(.02, up[n] - f)
        x[idx] += push if k > 7 else share @ push * 1.5


def ride(loose, tags, x, rest, was, now, faces):
    """Cada ponto fica sobre o mesmo pedaco do pano ou da pele de baixo (was -> now), com a folga que tinha."""
    f = np.array(faces)
    tree = BVHTree.FromPolygons([V(p) for p in was], faces)
    side = np.cross(now[f[:, 1]] - now[f[:, 0]], now[f[:, 2]] - now[f[:, 0]])
    out = np.zeros_like(now)
    for k in range(3): np.add.at(out, f[:, k], side)
    out /= np.linalg.norm(out, axis=1, keepdims=True) + 1e-12
    for i in loose:
        p = V(rest[i])
        at, n, t, _ = tree.find_nearest(p)
        up = (p - at).dot(n)
        a, b, c = (V(was[q]) for q in faces[t])
        w = barycentric_transform(at, a, b, c, V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1)))
        x[i] = sum(now[q] * k for q, k in zip(faces[t], w)) + up * sum(out[q] * k for q, k in zip(faces[t], w))


def pieces(n, edges):
    """A que peca solta pertence cada vertice."""
    up = list(range(n))
    def top(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i
    for a, b in edges: up[top(a)] = top(b)
    return [top(i) for i in range(n)]


def relax(free, near, x, rest, M, level, turn3, back):
    """Poe a malha sobre o corpo erguido, com cada vizinhanca o mais parecida possivel com a de repouso."""
    idx = np.array(free)
    deg = max(len(near[i]) for i in free)
    nb = np.array([near[i] + [i] * (deg - len(near[i])) for i in free])
    has = np.array([[1.] * len(near[i]) + [0.] * (deg - len(near[i])) for i in free])
    has /= has.sum(1, keepdims=True)
    was = rest[idx][:, None] - rest[nb]
    spin = M.copy()      # quem nao se ajeita gira com o osso dele
    for k in range(ROUNDS):
        # cada vizinhanca quer ficar igual a que era, so girada (as-rigid-as-possible)
        now = x[idx][:, None] - x[nb]
        u, _, vt = np.linalg.svd(np.einsum("nk,nki,nkj->nij", has, now, was))
        u[:, :, 2] *= np.sign(np.linalg.det(u @ vt))[:, None]
        spin[idx] = u @ vt
        want = x[nb] + .5 * np.einsum("nkij,nkj->nki", spin[idx][:, None] + spin[nb], was)
        x[idx] = .3 * x[idx] + .7 * np.einsum("nk,nki->ni", has, want)
        x[idx] += EVEN * (np.einsum("nk,nki->ni", has, x[nb]) - x[idx])      # e sem rugas
        if k % 3 == 2 or k > ROUNDS - 4:
            for i in free:
                f, g = field(V(x[i]), turn3, back)
                x[i] += np.array(g) * max(-.03, min(.03, level[i] - f))


def undo(free, x, M, rest, o, flip):
    """Do lugar certo com o braco erguido para o deslocamento em repouso que leva ate la."""
    out = {}
    for i in free:
        d = np.linalg.solve(M[i], x[i] - o) + o - rest[i]
        if np.linalg.norm(d) > 4e-4: out[i] = flip(V(d))
    return out


def bed(name, side, k):
    """O que esta embaixo de uma peca, em repouso e com o braco erguido: a pele, ou o molde de camisa para o que se veste por cima dela."""
    who = "corpo" if name.startswith("cima") else "molde"
    if (who, side, k) not in S:
        S[who, side, k] = {}
        shape(*S["molde"], side, POSES[k], keep=S[who, side, k])
    q = S[who, side, k]
    return q["rest"], q["now"], q["faces"]


def longer(ob, tags, W, elbow, wrist):
    """Braco esticado por igual: os ossos so levam o cotovelo e o pulso, e a forma reparte o que falta entre eles."""
    me = ob.data
    if not any(t in ("arm", "ombro") for t in tags): return
    P = [v.co.copy() for v in me.vertices]
    if not me.shape_keys: ob.shape_key_add(name="Basis")
    for side, n in ((1, "L"), (-1, "R")):
        sk = ob.shape_key_add(name="braco_" + n, from_mix=False)
        for i, p in enumerate(P):
            if tags[i] not in ("arm", "ombro", "hand.*") or p.x * side < 0: continue
            t = (V((p.x * side, p.y, p.z)) - S["pivot"]).dot(S["along"]) / wrist
            q, w = min(1, max(0, t)), W[i]
            d = LONGER * (q - w.get("forearm." + n, 0) * elbow / wrist - w.get("hand." + n, 0))
            sk.data[i].co = p + V((S["along"].x * side, S["along"].y, S["along"].z)) * d


def add_keys(ob, tags, W):
    if not S or not any(t in ("arm", "ombro", "cling", "roupa") for t in tags): return
    me = ob.data
    P = [v.co.copy() for v in me.vertices]
    edges, faces = [tuple(e.vertices) for e in me.edges], [tuple(p.vertices) for p in me.polygons]
    body = ob.name == "base__corpo"
    lone = not any(t in ("arm", "ombro") for t in tags)
    for side, n in ((1, "L"), (-1, "R")):
        for k, pose in enumerate(POSES):
            keep = S.setdefault(("corpo", side, k), {}) if body else None
            off = shape(P, tags, W, edges, faces, side, pose, bed(ob.name, side, k) if lone else None, keep)
            if not off: continue
            if not me.shape_keys: ob.shape_key_add(name="Basis")
            sk = ob.shape_key_add(name="erguido_%s_%d" % (n, k), from_mix=False)
            for i, d in off.items(): sk.data[i].co = P[i] + d
