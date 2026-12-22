"""Superficies lisas com as texturas de make_surfaces.py (docs/texturas.md): parede, piso e bloco com a textura no tamanho certo.
Uma malha m["t_<textura>"] sai como <casa>_t_<textura> (ou <casa>_int_t_<textura>) e o jogo poe a textura do nome nela.
Pedaco de build_houses.py: roda no mesmo espaco de nomes que ele e os outros arquivos desta pasta."""


def heights(*marks, h=.5):
    """Alturas de marca em marca, com passo de no maximo h: as marcas sao onde o contorno ou um furo muda."""
    out = [marks[0]]
    for a, b in zip(marks, marks[1:]):
        k = max(1, math.ceil((b - a) / h - .01))
        out += [a + (b - a) * (i + 1) / k for i in range(k)]
    return out


def skin(g, base, u, n, lo, hi, zs, holes=(), v=Z, cell=.8):
    """Face lisa virada para n: vai de lo(z) a hi(z) ao longo de u, nas alturas zs ao longo de v.
    holes: funcoes z -> (de, ate) ou None. A textura fica presa ao lugar, entao faces vizinhas emendam."""
    def spans(z):
        cuts = [(lo(z), hi(z))]
        for hole in holes:
            q = hole(z)
            if q: cuts = [c for a, b in cuts for c in ((a, min(b, q[0])), (max(a, q[1]), b)) if c[1] - c[0] > .004]
        return cuts
    at = lambda t, z: base + u * t + v * z
    k0 = (base.dot(u), base.dot(v))
    for zb, zt in zip(zs, zs[1:]):
        for (a0, a1), (b0, b1) in zip(spans(zb + 1e-4), spans(zt - 1e-4)):
            k = max(1, math.ceil(max(a1 - a0, b1 - b0) / cell))
            f = lambda a, b, i: a + (b - a) * i / k
            for i in range(k):
                c = [(f(a0, a1, i), zb), (f(a0, a1, i + 1), zb), (f(b0, b1, i + 1), zt), (f(b0, b1, i), zt)]
                quad(g, [at(*q) for q in c], [((q[0] + k0[0]) / B.TILE, (q[1] + k0[1]) / B.TILE) for q in c], n)


def door_hole(a, b, top):
    return lambda z: (a, b) if z < top else None


def arch_hole(x, half, z0, z1):
    """Vao em arco redondo: de z0 ate z1, com a volta comecando em z1 - half."""
    def f(z):
        if not z0 < z < z1: return None
        w = half if z < z1 - half else math.sqrt(max(0, half ** 2 - (z - z1 + half) ** 2))
        return x - w, x + w
    return f


def arch(c, u, half, z0, z1, n=10):
    """Contorno do arco, do pe direito ao pe esquerdo. c: o lugar em x, y; u: a largura."""
    turn = [(math.cos(math.pi * k / n) * half, z1 - half + math.sin(math.pi * k / n) * half) for k in range(n + 1)]
    return [c + u * t + Z * z for t, z in [(half, z0)] + turn + [(-half, z0)]]


def flat(g, pts, uvs, n):
    """Placa de qualquer contorno, de um lado so, virada para n."""
    g.solid(pts, [tuple(range(len(pts)))], [uvs])
    g.bm.faces.ensure_lookup_table()
    f = g.bm.faces[-1]
    f.normal_update()
    if f.normal.dot(n) < 0: f.normal_flip()


def glass_arch(g, c, u, n, half, z0, z1, d):
    """Vitral em arco (a metade esquerda de vitral.png), d para fora da parede."""
    pts = arch(c + n * d, u, half, z0, z1)
    flat(g, pts, [((.5 + (q - c).dot(u) / half * .5) * .5, (q.z - z0) / (z1 - z0)) for q in pts], n)


def rosette(g, c, u, n, r, d, k=20):
    """Rosacea (no alto, a direita, de vitral.png)."""
    dirs = [(math.cos(2 * math.pi * i / k), math.sin(2 * math.pi * i / k)) for i in range(k)]
    flat(g, [c + n * d + u * a * r + Z * b * r for a, b in dirs], [(.75 + a * .245, .75 + b * .245) for a, b in dirs], n)


def block(g, lo, hi, skip=""):
    """Caixa com a textura inteira em cada lado. skip: lados que nao aparecem, ex.: "-z+y"."""
    size = hi - lo
    for axis, name in ((X, "x"), (Y, "y"), (Z, "z")):
        u, v = (Y if name == "x" else X), (Y if name == "z" else Z)
        for s, sign in ((-1, "-"), (1, "+")):
            if sign + name in skip: continue
            base = lo + axis * (size.dot(axis) if s > 0 else 0)
            w = size.dot(u)
            skin(g, base, u, axis * s, lambda z: 0, lambda z: w, heights(0, size.dot(v), h=.8), v=v)


def slab(g, pts, thick=.03):
    """Placa deitada de qualquer contorno (pontos do lado de cima), com a textura inteira presa ao lugar."""
    n = len(pts)
    faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    verts = list(pts) + [p - Z * thick for p in pts]
    g.solid(verts, faces, [[(verts[k].x / B.TILE, (verts[k].y + verts[k].z) / B.TILE) for k in f] for f in faces])


def floor(g, x0, x1, y0, y1, z):
    skin(g, P(x0, y0, z), X, Z, lambda y: 0, lambda y: x1 - x0, heights(0, y1 - y0, h=.8), v=Y)
