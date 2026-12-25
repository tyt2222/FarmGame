"""Pintura dos tapetes: uma folha por tapete em game/assets/textures/tapete_<nome>.png, a 80 pixels por metro.
Uso: python tools/make_rugs.py [nomes]. As formas saem de tools/build_rugs.py e o jogo pega pronto com Rugs.make(nome).
Tapete novo: uma linha em RUGS e uma funcao com o mesmo nome, que recebe a folha e devolve ela pintada."""
import os, sys, zlib

PX, HEM = 80, 8          # pixels por metro; coluna a direita, da cor da franja
# forma ("reto", "oval", "pele"), largura, fundo, altura do pelo (0: tecido), franja nas pontas, ondinha
RUGS = {
    "zigue": ("reto", 2.0, 1.2, 0, False, 0),
    "medalhao": ("oval", 2.2, 1.2, 0, False, 0),
    "listrado": ("reto", 2.0, 1.2, 0, True, .022),
    "losangos": ("reto", 2.0, 1.3, 0, True, 0),
    "persa": ("reto", 2.4, 1.6, 0, True, 0),
    "nuvem": ("reto", 1.9, 1.2, .045, False, 0),
    "alvo": ("oval", 1.5, 1.5, .040, False, 0),
    "uva": ("oval", 1.5, 1.5, .040, False, 0),
    "mar": ("oval", 1.9, 1.1, .050, False, 0),
    "lagoa": ("oval", 1.9, 1.1, .040, False, 0),
    "trancado": ("reto", 2.0, 1.3, .022, False, 0),
    "ovelha": ("pele", 1.7, 1.15, .075, False, 0),
}


def paint(name):
    import numpy as np
    from PIL import Image
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from make_surfaces import OUT, brush, rich
    shape, wide, deep, pile, _, _ = RUGS[name]
    w, h = round(wide * PX), round(deep * PX)
    r = np.random.default_rng(zlib.crc32(name.encode()))
    Y, X = np.mgrid[0:h, 0:w]
    x, y = X - (w - 1) / 2, Y - (h - 1) / 2                    # a partir do meio
    ax, ay = np.abs(x), np.abs(y)
    edge = np.minimum(np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y))          # pixels ate a borda
    a = np.zeros((h, w, 3))

    def put(mask, c): a[mask] = c

    def stadium(inset):
        """Oval comprido: meia-volta em cada ponta."""
        rad = h / 2 - inset
        return np.hypot(np.maximum(ax - (w - h) / 2, 0), y) <= rad

    def flower(cx, cy, c, eye, s=1):
        put((np.abs(X - cx) + np.abs(Y - cy) <= 2 * s), c)
        put((np.abs(X - cx) <= .5 * s) & (np.abs(Y - cy) <= .5 * s), eye)

    def leaf(cx, cy, ang, long, fat, c):
        """Folha pontuda de cx, cy para ang, repetida nos quatro cantos."""
        u = (ax - cx) * np.cos(ang) + (ay - cy) * np.sin(ang)
        v = -(ax - cx) * np.sin(ang) + (ay - cy) * np.cos(ang)
        t = np.clip(u / long, 0, 1)
        put((u >= 0) & (u <= long) & (np.abs(v) <= fat * np.sin(np.pi * t ** .8)), c)

    hem = (226, 208, 170)
    if name == "zigue":
        put(a[..., 0] >= 0, (206, 98, 62))
        put((X + np.abs((Y % 16) - 8) * 1.25) % 20 < 10, (244, 194, 86))
        put(edge < 3, (178, 74, 54))
    elif name == "medalhao":
        plum, lilac, peach, gold = (74, 52, 82), (134, 110, 146), (238, 170, 118), (232, 146, 92)
        a[:] = plum
        rad, L = h / 2 - 5.5, (w - h) / 2
        flat, turn = 2 * L, np.pi * rad                        # anda pela borda: um losango a cada passo
        top = np.where(y < 0, x + L, flat + turn + L - x)
        ang = np.where(x > 0, flat + (np.arctan2(y, ax - L) + np.pi / 2) * rad, 2 * flat + turn + (np.arctan2(-y, ax - L) + np.pi / 2) * rad)
        walk = np.where(ax <= L, top, ang)
        n = round((2 * flat + 2 * turn) / 11)
        step = (walk / (2 * flat + 2 * turn) * n) % 1 - .5
        off = np.hypot(np.maximum(ax - L, 0), y) - rad
        put(np.abs(step) * 11 / 4.6 + np.abs(off) / 3.4 <= 1, gold)
        put(stadium(11), lilac); put(stadium(15), peach)
        for cx, cy, g, l, f, c in ((8, 13, .5, 17, 3.4, lilac), (24, 8, .35, 18, 3.4, lilac), (36, 3, .95, 15, 3.0, lilac), (3, 16, 1.0, 14, 2.8, lilac), (44, 0, 0, 15, 2.8, lilac),
                                  (0, 0, 0, 34, 4.2, plum), (0, 0, np.pi / 2, 24, 4.2, plum), (0, 0, .62, 18, 5.2, plum)): leaf(cx, cy, g, l, f, c)
        put(np.hypot(x, y) < 4.2, gold); put(np.hypot(x, y) < 1.8, plum)
    elif name == "listrado":
        plum, lilac, peach = (72, 52, 80), (138, 114, 150), (234, 150, 104)
        a[:] = lilac
        k = X % 40
        put(k < 14, peach); put((k >= 18) & (k < 20), plum); put((k >= 23) & (k < 31), plum); put((k >= 34) & (k < 36), plum)
        put(np.abs(k - 6.5) / 4.2 + np.abs((Y % 12) - 5.5) / 5.2 <= 1, lilac)
        hem = (236, 196, 150)
    elif name == "losangos":
        brown, sand, orange, cream = (166, 92, 52), (240, 212, 154), (226, 140, 84), (250, 230, 184)
        d = np.abs((x + 160) % 20 - 10) / 10 + np.abs((y + 176) % 16 - 8) / 8
        a[:] = brown
        put(d < .92, cream); put(d < .68, brown); put(d < .44, orange); put(d < .2, brown)
        put(edge < 14, cream); put(edge < 12, brown)
        for along, dist in ((X, np.minimum(Y, h - 1 - Y)), (Y, np.minimum(X, w - 1 - X))):       # triangulos em volta
            put((dist == edge) & (edge < 9) & (edge < 9 - np.abs(along % 12 - 5.5) * 1.5), sand)
        put(edge < 1, brown)
    elif name == "persa":
        night, rust, wine, cream, olive, gold = (44, 48, 60), (188, 98, 54), (126, 56, 46), (238, 218, 170), (150, 138, 62), (222, 168, 82)
        rose = (214, 124, 92)
        a[:] = rust
        # cantos: leques de oliva com contorno escuro
        cx, cy = w / 2 - 24, h / 2 - 24
        fan = np.hypot((ax - cx) * .72, ay - cy) + 1.6 * np.cos(9 * np.arctan2(ay - cy, ax - cx))
        put(fan < 28, night); put(fan < 25.5, olive); put(fan < 13, night); put(fan < 11, rose)
        # medalhao de lobos, comprido, com pontas
        t = np.arctan2(y * 1.45, x)
        lobe = np.hypot(x, y * 1.45) - 3.4 * np.abs(np.cos(6 * t)) - 5 * np.abs(np.cos(t)) ** 8
        put(lobe < 56, night); put(lobe < 53, cream)
        for k in range(12):                                     # ramos do miolo claro
            g = 2 * np.pi * (k + .5) / 12
            fx, fy = (w - 1) / 2 + 44 * np.cos(g), (h - 1) / 2 + 44 * np.sin(g) / 1.45
            flower(round(fx), round(fy), wine if k % 2 else rust, gold, 1.5)
            for s in (-1, 1): put((np.abs(X - round(fx + 5 * s)) <= 1) & (np.abs(Y - round(fy + 2 * s)) <= .5), olive)
        rr, tt = np.hypot(x, y), np.arctan2(y, x)
        put(rr < 27 + 2.2 * np.cos(12 * tt), night)
        put(np.abs(rr - 22.5 - .8 * np.cos(12 * tt)) < 1.2, gold)
        put(rr < 14.5 + 3.6 * np.abs(np.cos(4 * tt)), rose); put(rr < 11, wine); put(rr < 8.4, gold); put(rr < 4.6, night); put(rr < 2, cream)
        for s in (-1, 1): put(np.abs(x - s * 68) / 6 + ay / 9 <= 1, wine); put(np.abs(x - s * 68) / 3 + ay / 5 <= 1, gold)
        # barras em volta
        put(edge < 24, wine); put(edge < 22, gold); put(edge < 21, night); put(edge < 7, gold); put(edge < 6, wine); put(edge < 1, night)
        def round_(gap, inset):
            """Pontos igualmente espacados e simetricos na barra."""
            for n, m, flip in ((w, h, False), (h, w, True)):
                k = round((n - 2 * inset) / gap)
                for i in range(k + 1):
                    p = round(inset + i * (n - 1 - 2 * inset) / k)
                    for q in (inset, m - 1 - inset): yield (i, q, p) if flip else (i, p, q)
        for i, p, q in round_(16, 14):
            flower(p, q, cream if i % 2 else rust, wine if i % 2 else gold, 2)
        for i, p, q in round_(8, 14):
            if i % 2: put((np.abs(X - p) + np.abs(Y - q) <= 1), olive)
        for i, p, q in round_(6, 3): put((np.abs(X - p) <= .5) & (np.abs(Y - q) <= .5), gold)
    elif name == "nuvem":
        a[:] = (232, 230, 226); put((Y + np.abs((X % 20) - 10) * .9) % 16 < 6, (168, 162, 166))
    elif name in ("alvo", "uva"):
        rings = {"alvo": ((206, 62, 48), (232, 122, 76), (242, 212, 172), (40, 78, 134), (40, 124, 148), (158, 212, 220)),
                 "uva": ((110, 68, 164), (150, 104, 194), (208, 182, 226), (54, 110, 72), (88, 142, 88), (206, 224, 200))}[name]
        for c, k in zip(rings, (2, .86, .72, .53, .35, .17)): put(np.hypot(x, y) / (h / 2) <= k, c)
    elif name == "mar":
        a[:] = (52, 98, 158)
    elif name == "lagoa":
        a[:] = (58, 142, 134); put(stadium(6), (238, 226, 206)); put(stadium(13), (58, 142, 134))
    elif name == "trancado":
        a[:] = (54, 58, 74)
        flip = (X // 20 + Y // 21) % 2 == 0                    # blocos de tres barras, ora em pe, ora deitadas
        put(np.where(flip, (X % 20) % 7 >= 3, (Y % 21) % 7 >= 3), (184, 176, 168))
    elif name == "ovelha":
        a[:] = (244, 234, 214)
    soft = brush(r, h, w, max(2, h // 22), max(2, w // 22), .55 if name in ("mar", "ovelha") else .30)
    if not pile:                                               # trama: fiozinhos alternados, de leve
        soft = soft * np.where((X // 2 + Y) % 2 == 0, 1.035, .965)
    a = np.array([rich(a[j, i], soft[j, i]) for j in range(h) for i in range(w)]).reshape(h, w, 3)
    side = np.tile(np.asarray(hem, float), (h, HEM, 1)) * np.where((Y[:, :1] // 2) % 2 == 0, 1, .86)[..., None]
    Image.fromarray(np.clip(np.concatenate([a, side], 1), 0, 255).astype(np.uint8)).save("%s/tapete_%s.png" % (OUT, name))


if __name__ == "__main__":
    for n in sys.argv[1:] or RUGS: paint(n)
