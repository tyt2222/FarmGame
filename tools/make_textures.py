"""Gera rostos, tecidos e roupas pintadas em pixel art. Uso: python tools/make_textures.py

Densidade unica em tudo: 1 pixel = ~1,2 cm no personagem.
"""
import json, os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "textures")
S = 32  # cada celula do atlas de rosto cobre a frente inteira da cabeca
rng = np.random.default_rng(7)


def cell():
    return np.zeros((S, S, 4), np.uint8)


def stamp(img, rows, x, y, pal, mirror=True):
    """Desenha linhas ASCII na metade direita da imagem e espelha."""
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c in pal:
                col = pal[c] if len(pal[c]) == 4 else (*pal[c], 255)
                img[y + j, x + i] = col
                if mirror:
                    img[y + j, S - 1 - x - i] = col


# coluna 0 = lado do nariz. L cilio e D contorno (tom escuro da iris), I iris, i iris clara, P pupila, W branco, w branco na sombra
EYES = {
    "redondo": ["LLLLL", "DIIww", "DPIWW", "DPIWW", "DIIWW", "iiiW."],
    "gentil": [".....", "LLLLL", "DIIww", "DPIWW", "DIIWW", "iiiW."],
    "cilios": ["LLLLLL", "DIIwwL", "DPIWW.", "DPIWW.", "DIIWW.", "iiiW.."],
    "sonolento": [".....", "LLLLL", "LLLLL", "DPIww", "DIIWW", "iiiW."],
    "bravo": ["...LL", "LLLww", "DIIWW", "DPIWW", "DIIWW", "iiiW."],
    "pontinho": [".....", ".DD..", ".DD..", ".DD..", ".DD..", "....."],
}
CLOSED = [".....", ".....", ".....", ".....", "LLLLL", "....."]
BROWS = {  # B cheio, b ponta suave; comeca 1 pixel mais perto do nariz
    "normal": ["bBBBb.", "bBBBBb"],
    "grossa": ["bBBBBb", "BBBBBB", ".bbbb."],
    "fina": [".bBBb.", "b....b"],
    "brava": ["..bBBb", "BBBBb.", "Bb...."],
    "preocupada": ["bBb...", "bBBBB.", "...bBb"],
}
D, R, T, Wt = (132, 78, 60), (186, 96, 84), (206, 118, 104), (240, 226, 208)
MOUTHS = {
    "sorriso": (["d........d", ".DDDDDDDD."], 11, 24),
    "aberto": ([".DDDDDDDD.", "..WWWWWW..", "...RRRR..."], 11, 24),
    "neutro": (["DDDDDDD"], 13, 25),
    "batom": (["..RRRR..", "DDDDDDDD", ".RRRRRR."], 12, 24),
    "ladino": ([".........d", "........D.", "DDDDDDDD.."], 12, 23),
    "surpreso": ([".DD.", "DRRD", ".DD."], 14, 24),
}
EX, EY = 20, 15


def build_faces():
    eyes = np.concatenate([np.concatenate([cell() for _ in EYES], 1) for _ in range(3)], 0)
    for k, rows in enumerate(EYES.values()):
        op, cl, ir = cell(), cell(), cell()
        stamp(op, rows, EX, EY, {"W": (232, 222, 208), "w": (192, 176, 164), **{k: (128, 128, 128) for k in "LDPIi"}})
        stamp(cl, CLOSED, EX, EY, {"L": (96, 56, 44)})
        # mascara de iris: R = brilho da cor, A = onde pintar
        stamp(ir, rows, EX, EY, {"L": (14, 14, 14), "D": (30, 30, 30), "P": (48, 48, 48), "I": (112, 112, 112), "i": (170, 170, 170)})
        for r, c in enumerate((op, cl, ir)):
            eyes[r * S:(r + 1) * S, k * S:(k + 1) * S] = c
    Image.fromarray(eyes).save(f"{OUT}/face_eyes.png")

    def strip(items, fn, name):
        out = []
        for it in items:
            c = cell()
            fn(c, it)
            out.append(c)
        Image.fromarray(np.concatenate(out, 1)).save(f"{OUT}/{name}.png")

    strip(BROWS.values(), lambda c, r: stamp(c, r, EX - 1, EY - 4, {"B": (255, 255, 255), "b": (255, 255, 255, 130)}), "face_brows")
    strip(MOUTHS.values(), lambda c, m: stamp(c, m[0], m[1], m[2], {
        "D": D, "d": (*D, 120), "R": R, "T": T, "W": Wt}, False), "face_mouths")

    marks = {k: cell() for k in ("nenhuma", "corado", "sardas", "rugas")}
    for c in marks.values():  # sombra pintada embaixo do nariz e do labio, comum a todos
        stamp(c, ["ss"], 16, 27, {"s": (150, 84, 60, 45)})
    blush = [".ccc.", "ccccc", ".ccc."]
    for k in ("corado", "sardas"):
        stamp(marks[k], blush, 22, 22, {"c": (214, 100, 80, 70 if k == "corado" else 22)})
    for x, y in ((22, 22), (24, 21), (26, 22), (24, 23)):
        for q in (x, S - 1 - x):
            marks["sardas"][y, q] = (150, 90, 62, 140)
    stamp(marks["rugas"], ["....s", ".sss."], EX, EY + 7, {"s": (150, 84, 62, 100)})
    strip(marks.values(), lambda c, m: np.copyto(c, m), "face_marks")
    with open(f"{OUT}/../faces.json", "w") as fh:
        json.dump({"eyes": list(EYES), "brows": list(BROWS), "mouth": list(MOUTHS), "marks": list(marks)}, fh, indent=1)


# ---------------------------------------------------------------- tecidos que repetem (1 tile = 22 cm = 20 px)
N = 20


def noise(h, w, cells):
    """Ruido suave que repete nas bordas."""
    g = np.pad(rng.random((cells, cells)), (0, 1), "wrap")
    ty, tx = (np.linspace(0, cells, n, endpoint=False) for n in (h, w))
    (iy, fy), (ix, fx) = ((t.astype(int), t % 1) for t in (ty, tx))
    a = g[iy][:, ix] * (1 - fx) + g[iy][:, ix + 1] * fx
    b = g[iy + 1][:, ix] * (1 - fx) + g[iy + 1][:, ix + 1] * fx
    return a * (1 - fy[:, None]) + b * fy[:, None]


def steps(a, n=4):
    """Poucos tons, como pincelada de pixel art."""
    return np.round(a * n) / n


def gray(name, a):
    a = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(np.stack([a] * 3, -1)).save(f"{OUT}/{name}.png")


def build_fabrics():
    yy, xx = np.mgrid[0:N, 0:N]
    soft = steps(noise(N, N, 5))
    gray("plain", .98 + .02 * soft)
    gray("cloth", .95 + .05 * soft)
    gray("denim", .92 + .06 * soft + .02 * steps(noise(N, N, 10)))
    gray("leather", .90 + .09 * steps(noise(N, N, 5)))
    gray("wood", .84 + .12 * ((yy % 5) != 0) + .04 * soft)
    gray("straw", .84 + .12 * (((xx // 2) + (yy // 2)) % 2) + .04 * soft)
    gray("knit", .86 + .12 * (((xx + (yy % 2)) % 4) < 2) + .02 * soft)
    gray("rope", .76 + .24 * (((xx + yy) % 5) < 3))
    gray("stripes", .66 + .34 * ((yy // 2) % 2))
    gray("dots", .86 + .14 * (((xx + 2 * ((yy // 5) % 2)) % 5 < 2) & (yy % 5 < 2)))
    cols = rng.random(N)
    gray("hair", .90 + .10 * steps(np.repeat(cols[::2], 2), 2)[None, :])
    gray("plaid", .64 + .18 * ((xx // 5) % 2) + .18 * ((yy // 5) % 2))
    f = np.zeros((48, 48, 3), np.uint8)
    f[:] = (28, 66, 56)
    for _ in range(95):
        x, y = rng.integers(0, 48, 2)
        c = [(44, 100, 70), (66, 128, 78), (20, 48, 48)][rng.integers(3)]
        for d in range(2):
            f[(y + d) % 48, (x + d) % 48] = c
    flower = ["...ppp...", ".ppPPPpp.", "pPPdPdPPp", "pPddyddPp", "pPPyYyPPp", ".pPdydPp.", ".ppPPPpp.", "..pp.pp.."]
    pal = {"p": (190, 110, 124), "P": (236, 168, 164), "d": (160, 72, 96), "y": (222, 160, 70), "Y": (250, 214, 110)}
    for ox, oy in ((3, 4), (27, 28), (29, 5), (5, 29)):
        for j, r in enumerate(flower):
            for i, c in enumerate(r):
                if c in pal:
                    f[(oy + j) % 48, (ox + i) % 48] = pal[c]
    Image.fromarray(f).save(f"{OUT}/floral.png")


# ---------------------------------------------------------------- roupas pintadas (UV proprio, ver Geo.trunk)
class Paint:
    """Tela 128x96 multiplicada pela cor da peca.
    Tronco: x 0..72 (frente em 36, costas em 0/72, lado esquerdo do personagem em 54), y = (1.10 - z) * 80.
    Braco:  x 80..112 (frente 96, fora 104, costas 112/80, dentro 88), y = distancia do ombro * 80.
    Perna:  x 0..40 (frente 5, fora 15, costas 25, dentro 35), y = 48 + (0.50 - z) * 96."""
    def __init__(self, base=.97, var=.025):
        n = steps(noise(96, 128, 24)) * .6 + steps(noise(96, 128, 12)) * .4
        self.a = np.repeat((base + var * (n - .5) * 2)[..., None], 3, 2)
        yy, xx = np.mgrid[0:96, 0:128]
        # sombra pintada: lados do tronco e parte de dentro dos membros
        side = np.zeros((96, 128))
        for cx in (18, 54): side[:48] += np.clip(1 - np.abs(xx[:48] - cx) / 6, 0, 1) * (xx[:48] < 72)
        side[:48] += np.clip(1 - np.abs(xx[:48] - 88) / 7, 0, 1) * (xx[:48] >= 80)
        side[48:] += np.clip(1 - np.abs(xx[48:] - 35) / 7, 0, 1) * (xx[48:] < 40)
        self.mul(slice(None), slice(None), 1 - .14 * steps(side, 3)[..., None])

    def mul(self, ys, xs, v): self.a[ys, xs] = self.a[ys, xs] * v

    def rect(self, x, y, w, h, v): self.mul(slice(y, y + h), slice(x, x + w), np.array(v))

    def box(self, x, y, w, h, line=.70, fill=1.0):
        self.rect(x, y, w, h, fill)
        for q in ((x, y, w, 1), (x, y + h - 1, w, 1), (x, y + 1, 1, h - 2), (x + w - 1, y + 1, 1, h - 2)): self.rect(*q, line)

    def art(self, x, y, rows, pal, flip=False):
        for j, r in enumerate(rows):
            for i, c in enumerate(r[::-1] if flip else r):
                if c in pal: self.mul(y + j, x + i, np.array(pal[c]))

    def save(self, name):
        Image.fromarray((np.clip(self.a, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/{name}.png")


SH = {"#": .68, "+": .82, "-": .91, "o": .50, "*": 1.10}


def build_painted():
    # pele: multiplicadores avermelhados em vez de cinza
    sk = {"#": (.88, .74, .68), "+": (.94, .85, .80), "-": (.975, .93, .91)}
    p = Paint(.985, .012)
    p.art(29, 8, ["--.........--", ".--+.....+--.", "....-...-...."], sk)  # claviculas
    p.art(35, 33, [".-", "+-"], sk)  # umbigo
    p.save("p_pele")

    # mao: 64x32, pulso em cima (ver build_body em build_characters.py). Tres linhas separam os quatro dedos
    m = Paint.__new__(Paint)
    m.a = np.ones((32, 64, 3)) * .99
    for k, x in enumerate((8, 16, 24)):
        m.mul(slice(18 + (k != 1), 32), slice(x - 1, x + 1), np.array((.84, .70, .63)))
        m.mul(slice(17 + (k != 1), 18 + (k != 1)), slice(x - 1, x + 1), np.array((.93, .86, .82)))
    m.save("p_mao")

    p = Paint()  # camiseta
    p.rect(0, 6, 72, 2, .84)
    p.rect(80, 8, 32, 1, .88)
    p.save("p_camiseta")

    p = Paint()  # camisa de botao curto com bolso
    p.rect(0, 6, 72, 2, .82)
    p.art(33, 6, ["#.....#", "+#...#+", ".#+o+#.", ".#+++#.", ".#+o+#.", ".#+++#.", ".#+o+#.", ".#+++#.", ".#####.", "..---.."], SH)
    p.box(43, 15, 8, 8, .72, .97)
    p.rect(43, 17, 8, 1, .80)
    p.rect(46, 16, 1, 1, .6)
    p.rect(80, 8, 32, 1, .86)
    p.save("p_gola")

    p = Paint(.97, .025)  # regata
    p.art(27, 11, ["#...............#", ".##...........##.", "...###.....###...", "......#####......"], SH)
    p.rect(0, 11, 24, 1, .80)
    p.rect(48, 11, 24, 1, .80)
    p.save("p_regata")

    def trousers(name, knees=True):
        p = Paint(.95, .04)
        p.rect(0, 35, 72, 1, .66)  # cos
        for x in (8, 20, 28, 43, 51, 63): p.rect(x, 31, 1, 5, .62)
        p.rect(36, 36, 1, 10, .68)  # braguilha
        p.art(37, 36, ["..+", "..+", "..+", "..+", ".+.", "+.."], SH)
        p.art(24, 36, ["......#", "....##.", "..##...", "##....."], SH)
        p.art(42, 36, ["......#", "....##.", "..##...", "##....."], SH, True)
        for x in (4, 60):  # bolsos de tras
            p.box(x, 37, 8, 8, .66, .95)
            p.rect(x + 1, 39, 6, 1, .80)
        p.rect(0, 36, 1, 12, .68)
        p.rect(15, 48, 1, 48, .74)  # costura lateral
        p.rect(35, 48, 1, 48, .76)
        if knees:
            p.box(1, 64, 8, 8, .78, 1.06)  # remendo no joelho
        p.save(name)
    trousers("p_jeans")
    trousers("p_short", False)

    p = Paint(.95, .04)  # macacao: so costuras, o resto e peca separada
    p.rect(15, 48, 1, 48, .74)
    p.rect(35, 48, 1, 48, .76)
    p.rect(36, 34, 1, 13, .74)
    p.save("p_macacao")


def build_boat():
    """Atlas 128x128 do barco: 8 tabuas de 16 px. As fileiras repetem na horizontal (128 px = 1,54 m)."""
    out = np.zeros((128, 128, 3))
    tones = [(160, 98, 56), (148, 88, 50), (170, 108, 62), (138, 81, 47), (154, 93, 52), (184, 121, 70), (192, 135, 82), (196, 162, 110)]
    for r, tone in enumerate(tones):
        a = np.ones((16, 128))
        if r == 7:  # corda
            yy, xx = np.mgrid[0:16, 0:128]
            a = np.where((xx + yy) % 8 < 2, .66, np.where((xx + yy) % 8 == 2, .84, np.where((xx + yy) % 8 == 6, 1.10, 1.0)))
        else:
            a *= 1 + .10 * (steps(noise(16, 128, 8), 4) - .5)
            for _ in range(15 if r < 5 else 9):  # veios longos, com as pontas mais claras
                x, y, n = rng.integers(128), rng.integers(2, 14), rng.integers(10, 38)
                v = [.84, .89, 1.08][rng.integers(3)]
                for i in range(n):
                    a[y + (1 if i > n * .6 and n % 2 else 0), (x + i) % 128] *= v if 2 < i < n - 3 else (1 + v) / 2
            a[0] *= 1.22    # quina gasta que pega luz
            a[1] *= 1.09
            a[14] *= .86
            a[15] *= .62    # sombra na emenda com a tabua de baixo
            if r < 5:
                kx, ky = 24 + 17 * r, 5 + (r * 3) % 5  # no da madeira
                for j, row in enumerate([".+++..", "+#oo#+", "+#oo#+", "..+++."]):
                    for i, c in enumerate(row):
                        if c in "+#o": a[ky + j, (kx + i) % 128] *= {"+": .86, "#": .72, "o": .58}[c]
                j = (r * 37 + 9) % 128  # emenda de topo com dois pregos de cada lado
                a[1:15, j] *= .60
                a[1:15, (j + 1) % 128] *= 1.12
                for dx in (-4, 5):
                    for y in (4, 11):
                        a[y, (j + dx) % 128] *= .50
                        a[y - 1, (j + dx) % 128] *= 1.12
        # sombra puxa para o vinho e luz para o mel, em vez de so escurecer
        k = np.clip(a, .4, 1.35)[..., None]
        out[r * 16:(r + 1) * 16] = np.array(tone) * np.where(k < 1, k ** np.array([.85, 1.1, 1.0]), k ** np.array([.8, 1.1, 1.25]))
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"{OUT}/boat.png")


def build_fishing():
    """Atlas 128x128 da vara, no mesmo esquema de fileiras do barco (ordem em build_fishing.py)."""
    out = np.zeros((128, 128, 3))
    tones = [(158, 78, 36), (206, 172, 124), (92, 96, 104), (232, 216, 180), (206, 62, 46), (240, 226, 196), (84, 66, 64), (150, 96, 66)]
    for r, tone in enumerate(tones):
        a = 1 + .12 * (steps(noise(16, 128, 8), 4) - .5)
        if r in (0, 6, 7):  # veios
            for _ in range(20):
                x, y, n = rng.integers(128), rng.integers(1, 15), rng.integers(8, 30)
                a[y, (x + np.arange(n)) % 128] *= [.66, .80, 1.28][rng.integers(3)]
        elif r == 1:  # pano enrolado: dobras
            a[:, ::9] *= .80
            a[:, 1::9] *= 1.08
        elif r == 2:  # ferro batido: mossas claras
            for _ in range(26):
                x, y = rng.integers(127), rng.integers(1, 15)
                a[y, x:x + 2] *= [.80, 1.22][rng.integers(2)]
        elif r == 3:
            yy, xx = np.mgrid[0:16, 0:128]
            a = np.where((xx + yy) % 6 < 2, .80, 1.0)
        a[2:4] *= 1.14
        a[12:14] *= .84
        k = np.clip(a, .4, 1.35)[..., None]
        out[r * 16:(r + 1) * 16] = np.array(tone) * np.where(k < 1, k ** np.array([.85, 1.1, 1.0]), k ** np.array([.8, 1.1, 1.25]))
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"{OUT}/fishing.png")


def build_fish():
    """Peixes de lado, um por celula."""
    from fish_shapes import FISH, W, H, at, fins, inside
    sheet = np.zeros((H * 3, W * 2, 4), np.uint8)
    for k, f in enumerate(FISH.values()):
        polys = fins(f)
        for j in range(H):
            for i in range(W):
                t, y = (i + .5) / W, (H / 2 - j - .5) / W
                top, bot = at(f["top"], t), at(f["bottom"], t)
                body = t < f["top"][-1][0] and -bot - .008 <= y <= top + .008
                h = y / max(top if y > 0 else bot, .01)
                if body or not any(inside(p, t, y) for p in polys) and t < f["top"][-1][0] and abs(y) < .04:
                    c = np.array(f["back"] if h > .42 else f["side"] if h > -.38 else f["belly"], float)
                    if f["mark"] == "pintas" and abs(h - .30) < .16 and i % 5 == 0 and t > .25: c = c * .62
                    if f["mark"] == "escamas" and h > -.5 and (i + 2 * (j % 2)) % 4 == 0 and t > .24: c = c * 1.10
                    if f["mark"] == "linha" and abs(h - .12) < .11 and t > .22: c = np.array(f["back"], float) * .70
                    if f["mark"] == "manchas" and h > .05 and (i // 3 * 7 + j // 3 * 5) % 4 == 0 and t > .2: c = c * .66
                    if f["mark"] == "faixa" and abs(h - .40) < .10: c = c * 1.22
                    if h < -.75: c = c * .88
                    if h > .78: c = c * 1.12
                    if abs(t - .225) < .013 and abs(h) < .62: c = c * .70      # guelra
                else:
                    c = np.array(f["fin"], float) * (.80 if (i + j) % 3 == 0 else 1.0)
                real = body or any(inside(p, t, y) for p in polys)
                sheet[k // 2 * H + j, k % 2 * W + i] = (*np.clip(c, 0, 255).astype(int), 255 if real else 0)
        ex, ey = k % 2 * W + 4, k // 2 * H + H // 2 - max(1, round(at(f["top"], .12) * W * .45))
        sheet[ey - 1:ey + 1, ex:ex + 2, :3] = (244, 240, 226)
        sheet[ey, ex, :3] = sheet[ey - 1, ex, :3] = (38, 30, 40)
    Image.fromarray(sheet[..., :3]).save(f"{OUT}/fish.png")


def build_stone():
    """Pedra da praia, musgo e madeira gasta do mar. Quem mistura e o shore.gdshader."""
    r = np.random.default_rng(21)

    def soft(n, cx, cy):  # ruido suave que se repete nas bordas
        g = r.random((cy, cx))
        y, x = np.mgrid[0:n, 0:n] / n
        y, x = y * cy, x * cx
        i, j = y.astype(int), x.astype(int)
        fy, fx = y - i, x - j
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        a = g[i % cy, j % cx] * (1 - fx) + g[i % cy, (j + 1) % cx] * fx
        b = g[(i + 1) % cy, j % cx] * (1 - fx) + g[(i + 1) % cy, (j + 1) % cx] * fx
        return a * (1 - fy) + b * fy

    def soften(a, pal):  # poucos tons em manchas largas, sem pixel solto
        a = (a - a.min()) / (a.max() - a.min())
        return np.array(pal, float)[np.clip((a * len(pal)).astype(int), 0, len(pal) - 1)]

    a = .75 * soft(128, 4, 6) + .25 * soft(128, 8, 13)
    Image.fromarray(soften(a, [(138, 131, 131), (147, 139, 136), (156, 148, 142), (165, 157, 149)]).astype(np.uint8)).save(f"{OUT}/stone.png")
    a = .7 * soft(64, 4, 4) + .3 * soft(64, 9, 9)
    Image.fromarray(soften(a, [(92, 116, 56), (104, 130, 61), (117, 144, 67)]).astype(np.uint8)).save(f"{OUT}/moss.png")

    def rich(tone, v):  # a sombra puxa para o vinho e a luz para o mel, como no barco
        k = np.clip(v, .4, 1.35)[..., None]
        return np.array(tone) * np.where(k < 1, k ** np.array([.85, 1.1, 1.0]), k ** np.array([.8, 1.1, 1.25]))

    def brush(h, cx=14, force=1.0):  # pinceladas: manchas de 3 a 6 pixels, alongadas, em poucos tons
        a = .65 * soft(128, cx, 32) + .35 * soft(128, cx * 2, 43)
        y = r.integers(0, 129 - h)
        a = a[y:y + h]
        v = np.ones((h, 128))
        v[a > .60] = 1 + .10 * force
        v[a > .72] = 1 + .19 * force
        v[a < .42] = 1 - .12 * force
        v[a < .31] = 1 - .24 * force
        return v

    def edges(v):  # quina de cima gasta, a de baixo na sombra
        v[0] *= 1.20; v[1] *= 1.10; v[-2] *= .84; v[-1] *= .66
        return v

    def sheet(name, rows):
        out = np.concatenate([rich(t, v) for t, v in rows], 0)
        assert out.shape == (128, 128, 3), name
        Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"{OUT}/{name}.png")

    y, x = np.mgrid[0:16, 0:128]
    rope = np.where((x + y) % 8 < 2, .66, np.where((x + y) % 8 == 2, .84, np.where((x + y) % 8 == 6, 1.10, 1.0)))
    # madeira gasta do mar, nas mesmas 8 fileiras do barco (a 7 e a corda)
    wood = [(166, 116, 76), (152, 104, 68), (178, 128, 84), (142, 94, 62), (160, 110, 72), (186, 138, 94), (130, 88, 62)]
    sheet("driftwood", [(t, edges(brush(16, 7))) for t in wood] + [((196, 162, 110), rope)])

    # enfeites: branco, cinza, grafite, laranja, vermelho, azul, verde, corda
    feather = edges(brush(16, 20, .5)) * np.where((x + y) % 7 < 2, .80, 1.0)      # penas sobrepostas
    white = brush(16, 14, .35) * np.repeat([1.06, 1.0, .93, .82], [4, 5, 4, 3])[:, None]  # dorso claro, barriga na sombra
    sheet("props", [((232, 224, 208), white), ((138, 142, 152), feather), ((72, 64, 74), brush(16, 16)), ((206, 140, 58), brush(16, 16)),
                    ((176, 66, 52), brush(16, 16)), ((70, 108, 130), brush(16, 16)), ((100, 130, 76), brush(16, 16)), ((196, 162, 110), rope)])

    # plantas: 0-1 folha de palmeira, 2-3 tronco, 4 capim, 5 alga escura, 6 alga avermelhada, 7 coco
    y, x = np.mgrid[0:32, 0:128]
    d = np.abs(y - 15.5)                                                          # distancia da nervura
    leaf = np.where((x - d).astype(int) % 9 < 4, 1.0, .84) * np.where((x - d).astype(int) % 9 == 0, 1.14, 1.0)
    leaf = leaf * brush(32, 10, .5) * np.where(d < 1, 1.30, np.where(d < 3, .80, 1.0)) * np.where(d > 13, 1.14, 1.0)
    bark = brush(32, 24) * np.where(x % 16 < 2, .64, np.where(x % 16 < 4, 1.18, np.where(x % 16 > 13, .84, 1.0)))
    y, x = np.mgrid[0:16, 0:128]
    d = np.abs(y - 7.5)
    blade = brush(16, 12, .6) * np.where(d < 1, 1.22, np.where(d > 5, .86, 1.0))
    kelp = brush(16, 18) * np.where(d < 1, .74, 1.0) * np.where((x + d).astype(int) % 11 < 3, .86, 1.0)
    sheet("plants", [((104, 136, 58), leaf), ((158, 116, 76), bark), ((110, 146, 70), blade), ((62, 104, 72), kelp), ((136, 82, 62), kelp[:, ::-1]), ((112, 74, 50), brush(16, 16))])

    # corais: rosa, laranja, roxo, ocre, creme, vermelho, azul, verde, com polipos claros de 2 pixels
    rows = []
    for t in [(204, 96, 104), (208, 122, 70), (140, 92, 148), (212, 162, 80), (214, 190, 154), (182, 70, 60), (86, 132, 160), (108, 154, 112)]:
        v = brush(16, 18, .9)
        for k in range(44):
            i, j = r.integers(0, 64) * 2, r.integers(0, 8) * 2 + 1
            v[j:j + 2, i:i + 2] = 1.26
            v[(j + 2) % 16, i:i + 2] *= .82
        rows.append((t, v))
    sheet("corals", rows)


def build_foliage():
    """Folhagem no estilo da referencia de vegetacao: cada fileira e uma cor lisa em degrade da base (u = 0) para a
    ponta (u = 1) da folha, com a nervura um pouco mais clara no meio e a borda um tom abaixo. Sem ruido."""
    rows = [((40, 96, 54), (126, 188, 90)), ((62, 122, 48), (172, 214, 98)), ((28, 80, 68), (86, 152, 112)),
            ((66, 38, 104), (172, 104, 204)), ((128, 36, 42), (234, 104, 92)), ((28, 58, 136), (72, 146, 224)),
            ((176, 96, 30), (236, 220, 70)), ((96, 66, 138), (232, 152, 192))]
    a = np.zeros((128, 128, 3), np.float32)
    x = np.arange(128) / 127.0
    for k, (base, tip) in enumerate(rows):
        t = np.floor((x ** .85) * 10) / 10  # degrade em faixas largas, como pixel
        grad = np.array(base, np.float32)[None, :] * (1 - t[:, None]) + np.array(tip, np.float32)[None, :] * t[:, None]
        for j in range(16):
            d = abs(j - 7.5)
            f = 1.10 if d < 1 else (.9 if d > 6 else 1.0)
            a[k * 16 + j] = grad * f
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f"{OUT}/foliage.png")


build_faces()
build_fabrics()
build_painted()
build_boat()
build_fishing()
build_fish()
build_stone()
build_foliage()
print("ok")
