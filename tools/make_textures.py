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
    gray("plain", .96 + .04 * soft)
    gray("cloth", .90 + .10 * soft)
    gray("denim", .84 + .12 * soft + .04 * steps(noise(N, N, 10)))
    gray("leather", .80 + .18 * steps(noise(N, N, 5)))
    gray("wood", .84 + .12 * ((yy % 5) != 0) + .04 * soft)
    gray("straw", .84 + .12 * (((xx // 2) + (yy // 2)) % 2) + .04 * soft)
    gray("knit", .86 + .12 * (((xx + (yy % 2)) % 4) < 2) + .02 * soft)
    gray("rope", .76 + .24 * (((xx + yy) % 5) < 3))
    gray("stripes", .66 + .34 * ((yy // 2) % 2))
    gray("dots", .86 + .14 * (((xx + 2 * ((yy // 5) % 2)) % 5 < 2) & (yy % 5 < 2)))
    cols = rng.random(N)
    gray("hair", .91 + .07 * steps(cols, 3)[None, :] + .02 * steps(noise(N, N, 4), 2))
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
    def __init__(self, base=.92, var=.07):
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
    p.art(2, 67, ["-++++-", ".----.", "..++.."], sk)  # joelho
    p.art(22, 66, ["+----+", ".++++."], sk)
    p.save("p_pele")

    # mao: 48x16 (frente 0-8, fora 12-20, costas 24-32, dentro 36-44), pulso em cima
    m = Paint.__new__(Paint)
    n = steps(noise(16, 48, 8))
    m.a = np.repeat((.985 + .015 * n)[..., None], 3, 2)
    m.mul(slice(12, 16), slice(None), np.array((.97, .93, .91)))
    hd = {"#": (.74, .67, .64), "+": (.82, .76, .73), "-": (.92, .88, .86)}
    m.mul(slice(0, 5), slice(None), np.array((.90, .925, .95, .97, .985))[:, None, None])
    m.art(2, 7, [".##.", "+##+", ".#+.", "..+#"], hd)  # palma fechada
    m.art(13, 12, ["+.+.+.", "#.#.#.", "#.#.#."], hd)  # entre os dedos
    m.art(25, 9, ["+##+..", "#...-.", "+..-.."], hd)
    m.save("p_mao")

    p = Paint()  # camiseta
    p.rect(0, 6, 72, 2, .84)
    p.art(24, 22, ["--........", "..---.....", "....-+-..."], SH)
    p.art(40, 25, ["....---.", ".--+...."], SH)
    p.rect(80, 8, 32, 1, .88)
    p.save("p_camiseta")

    p = Paint()  # camisa de botao curto com bolso
    p.rect(0, 6, 72, 2, .82)
    p.art(33, 6, ["#.....#", "+#...#+", ".#+o+#.", ".#+++#.", ".#+o+#.", ".#+++#.", ".#+o+#.", ".#+++#.", ".#####.", "..---.."], SH)
    p.box(43, 15, 8, 8, .72, .97)
    p.rect(43, 17, 8, 1, .80)
    p.rect(46, 16, 1, 1, .6)
    p.art(22, 23, ["---.......", "..--+-....", ".....---.."], SH)
    p.art(40, 27, ["......--", "..--+-..", "---....."], SH)
    p.art(64, 12, ["-....", ".--..", "...--"], SH)
    p.rect(80, 8, 32, 1, .86)
    p.save("p_gola")

    p = Paint(.95, .04)  # regata
    p.art(27, 11, ["#...............#", ".##...........##.", "...###.....###...", "......#####......"], SH)
    p.art(30, 24, ["--.........", "..---......", "......---.."], SH)
    p.rect(0, 11, 24, 1, .80)
    p.rect(48, 11, 24, 1, .80)
    p.save("p_regata")

    def trousers(name, knees=True):
        p = Paint(.90, .09)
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
        p.art(0, 50, ["......--.", "...-++...", "--+......"], SH)
        if knees:
            p.art(1, 65, ["-++++++-", "+......+", ".-****-.", "..****..", "+......+", "-++##++-"], SH)
            p.art(1, 78, ["++-.....", "..-++-..", ".....-++"], SH)
            p.art(20, 68, ["-++++++-", "..----..", "-++++++-"], SH)
        p.save(name)
    trousers("p_jeans")
    trousers("p_short", False)

    p = Paint(.88, .10)  # macacao: so costuras, o resto e peca separada
    p.rect(15, 48, 1, 48, .74)
    p.rect(35, 48, 1, 48, .76)
    p.rect(36, 34, 1, 13, .74)
    p.art(1, 60, ["-++++++-", "..----..", "-+....+-"], SH)
    p.save("p_macacao")


build_faces()
build_fabrics()
build_painted()
print("ok")
