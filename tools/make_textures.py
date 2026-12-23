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


def build_strands():
    """Fios do cabelo: uma volta da cabeca na largura; os escuros nascem na barra (embaixo) e sobem ate alturas diferentes."""
    r, a = np.random.default_rng(5), np.full((72, 112), .965)
    x = 1
    while x < 110:   # reflexos claros, no meio do comprimento
        y, h = r.integers(14, 30), r.integers(8, 20)
        a[72 - y - h:72 - y, x:x + 2] = 1
        x += r.integers(7, 14)
    x = 0
    while x < 110:
        w, h, v = r.choice([1, 2, 2, 3]), r.integers(5, 14) if r.random() < .6 else r.integers(14, 28), r.choice([.86, .89, .92])
        a[72 - h:, x:x + w] = v
        a[72 - h - 3:72 - h, x + 1:x + w] = (v + .965) / 2   # a ponta de cima afina
        x += w + r.integers(2, 5)
    gray("fios", a)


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
    rng.random(N)  # mantem o sorteio das texturas que vem depois
    gray("hair", np.full((1, 20), .985))  # lisa: quem faz as mechas e a forma
    build_strands()
    gray("plaid", .64 + .18 * ((xx // 5) % 2) + .18 * ((yy // 5) % 2))
    for _ in range(95): rng.integers(0, 48, 2), rng.integers(3)  # mantem o sorteio das texturas que vem depois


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


class Cloth(Paint):
    """Tela pintada como pano: dobras com um lado na sombra e outro na luz, bainhas e pesponto. A sombra puxa para o frio, a luz para o quente."""
    def __init__(self, base=.90, var=.03):
        super().__init__(base, var)
        self.yy, self.xx = np.mgrid[0:96, 0:128] + .5

    def fold(self, pts, w=2.2, d=.20):
        """Prega que nasce fina, engorda e some. pts: 2 ou 3 pontos (curva). Sombra de um lado, luz do outro."""
        a, b, c = pts if len(pts) == 3 else (pts[0], [(p + q) / 2 for p, q in zip(*pts)], pts[1])
        t = np.linspace(0, 1, 40)[:, None]
        q = np.array(a) * (1 - t) ** 2 + np.array(b) * 2 * t * (1 - t) + np.array(c) * t ** 2
        tan = np.gradient(q, axis=0)
        dx, dy = self.xx[..., None] - q[:, 0], self.yy[..., None] - q[:, 1]
        i = np.argmin(dx ** 2 + dy ** 2, -1)
        pick = lambda v: np.take_along_axis(v, i[..., None], -1)[..., 0]
        side = (pick(dx) * tan[i, 1] - pick(dy) * tan[i, 0]) / np.hypot(tan[i, 0], tan[i, 1])
        far = np.sqrt(pick(dx) ** 2 + pick(dy) ** 2)
        k = np.sin(np.pi * (i / 39) ** .7) * w
        dark = np.clip(1 - far / (k + .01), 0, 1) * (side <= .3)
        light = np.clip(1 - far / (k * .8 + .01), 0, 1) * (side > .3)
        self.a *= (1 - d * steps(np.sqrt(dark), 3) + d * .45 * steps(np.sqrt(light), 2))[..., None]

    def hem(self, x, y, w, stitch=3):
        """Bainha: borda clara, vinco escuro e pesponto falhado em cima."""
        self.rect(x, y, w, 1, 1.07)
        self.rect(x, y - 1, w, 1, .84)
        for i in range(x + 1, x + w, stitch): self.rect(i, y - 2, 1, 1, .90)

    def seam(self, x, y, h):
        """Costura de pe: vinco de um lado, tecido repuxado do outro."""
        self.rect(x, y, 1, h, .84)
        self.rect(x + 1, y, 1, h, 1.05)
        for j in range(y + 2, y + h - 1, 5): self.rect(x - 1, j, 1, 2, .93)

    def wear(self, x, y, rx, ry, k=1.10):
        """Pano gasto: mancha clara de borda quebrada."""
        r = np.hypot((self.xx - x) / rx, (self.yy - y) / ry) + .5 * (noise(96, 128, 16) - .5)
        self.a *= (1 + (k - 1) * steps(np.clip(1.25 - r, 0, 1), 3))[..., None]

    def save(self, name):
        k = np.clip(self.a, .35, 1)
        self.a = k ** np.array([1.0, 1.06, .84])
        super().save(name)


SH = {"#": .68, "+": .82, "-": .91, "o": .50, "*": 1.10}


def build_skin():
    """Pele do corpo (tools/new_body.py): cor quente nas juntas e sombra pintada, em poucos tons."""
    yy, xx = np.mgrid[0:96, 0:128] + .5
    p = Paint(.965, .03)
    wrap = lambda c, x0, w: np.minimum(np.abs(xx - x0 - c), w - np.abs(xx - x0 - c))   # distancia em volta do membro
    def blot(area, dx, y, rx, ry, col, n=4):
        k = np.clip(1.35 - np.hypot(dx / rx, (yy - y) / ry), 0, 1) * area
        p.a *= 1 - .5 * steps(k, n)[..., None] * (1 - np.array(col))
    body, arm, leg = (yy < 48) & (xx < 72), (yy < 48) & (xx >= 80) & (xx < 112), (yy >= 48) & (xx < 40)
    warm, shade = (1.0, .80, .72), (.86, .70, .66)
    blot(body, wrap(36, 0, 72), 3.5, 15, 3, (.92, .80, .76))                                  # sob o queixo
    blot(body, wrap(36, 0, 72), 9, 13, 2.2, (.95, .84, .79))                # claviculas
    blot(body, wrap(0, 0, 72), 22, 2.2, 15, (.92, .79, .74))                # sulco das costas
    for c in (18, 54): blot(body, wrap(c, 0, 72), 16, 5, 7, shade)          # axila
    blot(body, wrap(36, 0, 72), 34, 1.6, 1.8, (.80, .62, .56))              # umbigo
    blot(arm, wrap(0, 80, 32), 14.5, 6.5, 3.6, warm)                        # cotovelo
    blot(arm, wrap(16, 80, 32), 14.5, 7, 1.7, (.92, .79, .74))              # dobra do braco
    blot(arm, wrap(24, 80, 32), 2.5, 9, 4, (1.0, .88, .82))                 # ombro queimado de sol
    blot(leg, wrap(5, 0, 40), 66.5, 6.5, 4.2, warm)                         # joelho
    blot(leg, wrap(5, 0, 40), 71.5, 6.5, 1.4, (.90, .74, .68))              # sombra embaixo dele
    blot(leg, wrap(25, 0, 40), 67, 7, 2.2, (.90, .75, .69))                 # dobra atras do joelho
    for area, a, b in ((arm, 19, 24), (leg, 74, 80), (body, 11, 7)):   # perto da mao, do pe e da cabeca chega ao tom delas: sem emenda
        k = np.clip((yy - a) / (b - a), 0, 1) * area
        p.a += (.99 - p.a) * steps(k, 5)[..., None]
    p.save("p_pele")
    m = Paint.__new__(Paint)   # dedos separados por um risco mais claro e quente
    m.a = np.ones((32, 64, 3)) * .99
    for k, x in enumerate((8, 16, 24)): m.mul(slice(18 + (k != 1), 32), slice(x - 1, x + 1), np.array((.93, .82, .76)))
    m.save("p_mao")
    m = Paint.__new__(Paint)   # dedos do pe: as mesmas divisoes, por cima e pela frente do bloco
    m.a = np.ones((32, 64, 3)) * .99
    for x in (21, 33, 44, 55): m.mul(slice(8, 32), slice(x - 1, x + 1), np.array((.93, .82, .76)))
    m.save("p_pe")


def build_painted():
    build_skin()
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


def build_clothes():
    """Roupas pintadas como pano (ver Cloth). Sorteio proprio: mexer aqui nao muda as outras texturas."""
    global rng
    rng = np.random.default_rng(21)
    p = Cloth()  # polo solta: puxa nos ombros, cai em pregas e junta na barra
    for a in (((20, 13), (26, 21), (28, 34)), ((52, 14), (47, 23), (46, 36)), ((19, 26), (25, 33), (34, 36)), ((4, 13), (9, 22), (7, 36)), ((68, 13), (62, 22), (65, 36)), ((12, 38), (8, 32), (1, 29))): p.fold(a, 4.2, .11)
    for a in (((30, 41), (31, 37), (29, 33)), ((43, 41), (41, 37), (43, 33)), ((22, 41), (22, 37), (24, 34)), ((60, 41), (59, 37), (61, 33))): p.fold(a, 2.6, .13)
    p.hem(0, 41, 72)
    for a in (((92, 4), (96, 8), (102, 9)), ((109, 3), (105, 7), (106, 12)), ((85, 5), (89, 8), (94, 10))): p.fold(a, 2.8, .12)
    p.save("p_polo")

    p = Cloth(.90, .03)  # jeans: pregas na virilha, atras do joelho e amontoadas na canela
    for a in (((36, 45), (31, 43), (24, 44)), ((37, 46), (43, 44), (50, 42)), ((2, 46), (8, 45), (14, 43)), ((70, 46), (64, 45), (58, 44)),
              ((34, 50), (27, 53), (20, 53)), ((38, 51), (33, 56), (25, 58)), ((0, 51), (5, 54), (12, 54)),
              ((18, 66), (24, 69), (32, 66)), ((19, 72), (26, 73), (33, 71)), ((1, 74), (6, 76), (12, 74)), ((14, 80), (22, 82), (31, 79)), ((1, 82), (8, 85), (15, 82)), ((16, 87), (22, 89), (28, 87))): p.fold(a, 3.2, .15)
    p.wear(5, 66, 4.5, 7, 1.10)
    p.wear(5, 54, 3, 6, 1.06)
    p.wear(25, 56, 5, 5, 1.06)
    for x, y, h in ((15, 48, 48), (35, 48, 48), (18, 35, 13), (54, 35, 13), (36, 36, 10)): p.seam(x, y, h)
    for i, y in enumerate((36, 38, 40, 42, 43, 44)): p.rect(39 - (i > 4), y, 1, 1, .78)
    for m in (0, 1):  # boca dos bolsos da frente, em curva
        for x, y in ((46, 35), (46, 36), (47, 37), (48, 38), (49, 39), (51, 40), (52, 40)):
            x = 71 - x if m else x
            p.rect(x, y, 1, 1, .70)
    p.save("p_jeans2")

    p = Cloth(.98, .015)  # regata listrada: faixas que acompanham a curva do corpo
    x = np.arange(72)
    wave = np.where(np.abs(x % 36 - 18) < 4, -1, 0)  # sobem um pouco nas costuras dos lados
    for y in range(15, 48, 5):
        for i in (*x, 72, 127): p.rect(i, y + wave[i % 72 if i < 73 else 0], 1, 2, (.42, .50, .60))  # uma coluna a mais de cada lado: a costura das costas nao abre
    for a in (((24, 13), (27, 21), (26, 32)), ((49, 15), (46, 22), (47, 33)), ((21, 30), (27, 35), (34, 34)), ((6, 14), (9, 22), (7, 34)), ((64, 15), (62, 24), (66, 34))): p.fold(a, 4.0, .11)
    p.save("p_marinheira")

    TEE = ((((21, 13), (27, 21), (28, 33)), 4.0, .11), (((51, 14), (46, 23), (45, 34)), 4.0, .11), (((20, 28), (27, 32), (35, 32)), 3.4, .10), (((4, 13), (9, 22), (7, 33)), 4.0, .11),
           (((67, 13), (62, 22), (65, 33)), 4.0, .11), (((13, 33), (8, 29), (2, 27)), 3.4, .10), (((92, 4), (96, 8), (102, 9)), 2.8, .12), (((109, 3), (105, 7), (106, 12)), 2.8, .12))
    PANTS = ((((36, 45), (31, 43), (24, 44)), 3.0, .13), (((37, 46), (43, 44), (50, 42)), 3.0, .13), (((2, 46), (8, 45), (14, 43)), 3.0, .13), (((70, 46), (64, 45), (58, 44)), 3.0, .13),
             (((34, 50), (27, 53), (20, 53)), 3.2, .14), (((0, 51), (5, 54), (12, 54)), 3.0, .12))
    LEGS = ((((18, 66), (24, 69), (32, 66)), 3.2, .14), (((19, 72), (26, 73), (33, 71)), 3.2, .14), (((1, 74), (6, 76), (12, 74)), 3.2, .13), (((14, 80), (22, 82), (31, 79)), 3.4, .14), (((1, 82), (8, 85), (15, 82)), 3.4, .14))
    def folds(p, *sets):
        for t in sets:
            for a, w, d in t: p.fold(a, w, d)

    p = Cloth()
    folds(p, TEE)
    p.save("p_camiseta2")

    p = Cloth(.89, .035)
    folds(p, TEE)
    p.seam(18, 13, 28)
    p.seam(54, 13, 28)
    for x in range(1, 72, 3): p.rect(x, 12, 1, 1, .88)  # pesponto da pala
    p.rect(0, 11, 72, 1, .90)
    p.save("p_explorador")

    p = Cloth(.95, .02)  # franzido embaixo da gola e na cintura
    folds(p, TEE)
    for i, x in enumerate((25, 29, 33, 40, 44, 48, 3, 8, 65, 70)): p.fold(((x, 9), (x + (1 if i % 2 else -1), 13), (x, 17 + 2 * (i % 3))), 1.8, .12)
    for i, x in enumerate((23, 28, 32, 41, 45, 50, 5, 11, 61, 67)): p.fold(((x, 34), (x, 30), (x + (1 if i % 2 else -1), 26 + i % 3)), 1.8, .12)
    for i, x in enumerate((82, 86, 91, 95, 100, 104, 109)): p.fold(((x, 14), (x, 10), (x + i % 2, 6)), 1.9, .14)
    p.save("p_blusa")

    p = Cloth(.93, .02)  # malha: fileiras em V e duas trancas na frente
    y, x = np.mgrid[0:96, 0:128]
    v = ((y + np.abs(x % 4 - 2)) % 3 == 0)
    p.a *= np.where(v, .915, 1.0)[..., None]
    for cx in (28, 44, 8, 64):
        for j in range(8, 48):
            k = np.sin(j * .55) * 1.6
            p.rect(cx - 4, j, 1, 1, .86)
            p.rect(cx + 4, j, 1, 1, .86)
            for sg in (1, -1):
                q = int(round(cx + sg * k))
                p.rect(q, j, 1, 1, 1.12 if sg * np.cos(j * .55) > 0 else .84)
    folds(p, [(a, w, d * .8) for a, w, d in TEE])
    for j in (16, 22): p.fold(((84, j), (92, j + 2), (102, j)), 2.6, .12)
    p.save("p_sueter")

    p = Cloth(.98, .015)
    folds(p, TEE)
    for y in (17, 19, 21): p.rect(35, y, 2, 1, .93)
    p.seam(35, 14, 8)
    p.save("p_regata2")

    for name, long in (("p_calca", True), ("p_short2", False)):
        p = Cloth(.89, .035)
        folds(p, PANTS, *([LEGS] if long else []))
        if long:
            p.wear(5, 66, 4.5, 7, 1.08)
            p.rect(1, 60, 9, 1, .88)  # recorte do joelho
            p.rect(1, 74, 9, 1, .88)
        for x, y, h in ((15, 48, 48), (35, 48, 48), (18, 35, 13), (54, 35, 13), (36, 36, 10)): p.seam(x, y, h)
        for m in (0, 1):
            for x, y in ((46, 35), (47, 36), (48, 37), (49, 38), (50, 39), (51, 40), (52, 41)): p.rect(71 - x if m else x, y, 1, 1, .74)
        p.save(name)

    p = Cloth(.91, .03)
    folds(p, PANTS, LEGS)
    p.wear(25, 56, 5, 5, 1.06)
    for x, y, h in ((15, 48, 48), (35, 48, 48), (18, 32, 16), (54, 32, 16), (36, 34, 12)): p.seam(x, y, h)
    p.save("p_macacao2")

    y, x = np.mgrid[0:N, 0:N]
    gray("canelado", np.where(x % 4 < 2, .97, .87) + .03 * steps(noise(N, N, 5)))

    # floral: hibiscos e folhas grandes, cada um numa posicao e num giro
    f = np.zeros((48, 48, 3), np.uint8)
    f[:] = (30, 70, 60)
    yy, xx = np.mgrid[0:48, 0:48] + .5
    def polar(cx, cy, turn):  # distancia e angulo, dando a volta na borda
        dx, dy = (xx - cx + 24) % 48 - 24, (yy - cy + 24) % 48 - 24
        return np.hypot(dx, dy), np.arctan2(dy, dx) - turn, dx, dy
    for cx, cy, turn, ln, c in ((21, 8, .5, 7, 0), (4, 22, 2.3, 7, 1), (25, 27, -.6, 8, 0), (45, 31, 1.2, 6, 1), (17, 44, 2.7, 7, 1), (41, 2, -.9, 6, 0), (12, 27, .2, 5, 0)):
        _, _, dx, dy = polar(cx, cy, 0)
        u, v = dx * np.cos(turn) + dy * np.sin(turn), dy * np.cos(turn) - dx * np.sin(turn)
        leaf = np.abs(v) < 2.9 * np.sqrt(np.clip(1 - (u / ln) ** 2, 0, 1)) * (1 - .35 * u / ln)
        f[leaf] = ((62, 122, 78), (44, 98, 76))[c]
        f[leaf & (v > .4)] = ((50, 104, 70), (37, 84, 68))[c]
    for cx, cy, turn, r, c in ((11, 12, .3, 7.6, 0), (35, 17, 1.0, 6.6, 1), (31, 39, .7, 7.6, 0), (6, 37, .1, 5.0, 1)):
        d, a, dx, dy = polar(cx, cy, turn)
        edge = r * (.66 + .34 * np.abs(np.cos(a * 2.5)) ** .7)
        tones = (((236, 158, 150), (206, 112, 118), (164, 66, 88)), ((246, 226, 190), (222, 186, 146), (190, 120, 90)))[c]
        f[d < edge] = tones[0]
        f[(d < edge) & (np.abs(np.cos(a * 2.5)) < .38)] = tones[1]
        f[d < r * .36] = tones[2]
        f[(np.abs(dx - .5) < 1) & (np.abs(dy + .5) < 1)] = (248, 208, 104)
    Image.fromarray(f).save(f"{OUT}/floral.png")

    # xadrez de la: faixas de larguras diferentes e um fio claro
    M = 40
    band = np.ones(M)
    band[3:13] = .72
    band[15:17] = .84
    band[26:33] = .84
    t = (band[:, None] * band[None, :])[..., None] ** np.array([.92, 1.05, .98])
    t[22, :] = t[22, :] * .4 + np.array((1.0, .90, .66)) * .6
    t[:, 22] = t[:, 22] * .4 + np.array((1.0, .90, .66)) * .6
    t = t * (.96 + .04 * steps(noise(M, M, 10)))[..., None]
    Image.fromarray((np.clip(t, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/tartan.png")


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
    """Peixes de lado, um por celula, e na mesma ordem os vultos deles para a sombra na agua (fish_shade)."""
    from fish_shapes import CHEST, FISH, SHEET, at, cell, fins, inside
    sheet = np.zeros((SHEET[1], SHEET[0], 4), np.uint8)
    for k, f in enumerate(FISH.values()):
        polys = fins(f)
        cx, cy, W, H = cell(k, f)
        eye, end = f.get("eye", .11), f["top"][-1][0]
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
                    if f["mark"] == "ondas" and h > .10 and (i + (j % 4 > 1)) % 4 < 2 and t > .24: c = c * .60
                    if f["mark"] == "listras":
                        d = min(abs(t - b) for b in (.23, .49, .76))
                        c = np.array((250, 246, 234), float) if d < .036 else np.array((58, 36, 38), float) if d < .062 else c
                    if f["mark"] == "paleta" and t > .28 and (.10 < h < .62 or h >= .62 and t > .62) and not (.40 < t < .56 and h < .40): c = np.array((22, 30, 74), float)
                    if f["mark"] == "malhas" and t > .16 and (i // 3 * 2 + j // 2 * 7) % 5 == 0: c = c * 1.28
                    if f["mark"] == "malhas" and t > .16 and (i // 3 * 2 + j // 2 * 7) % 5 == 2: c = c * .74
                    if f["mark"] == "renda" and t > .09 and ((i + 2 * (j % 3)) % 5 < 2) == (j % 2 == 0): c = c * .52
                    if f["mark"] == "salpicos" and t > .22 and h < .5 and (i * 5 + j * 7) % 11 == 0: c = np.array((40, 124, 170), float)
                    if f["mark"] == "espada" and t < .29: c = np.array((58, 64, 92) if y > 0 else (120, 126, 146), float)
                    if f["mark"] == "espada" and t > .40 and abs(h - .34) < .10: c = c * 1.30
                    if h < -.75: c = c * .88
                    if h > .78: c = c * 1.12
                    if abs(t - eye - .115) < .52 / W and abs(h) < .62 and f["mark"] != "listras": c = c * .70      # guelra
                else:
                    c = np.array(f.get("tail_fin", f["fin"]) if t > end else f["fin"], float) * (.80 if (i + j) % 3 == 0 else 1.0)
                real = body or any(inside(p, t, y) for p in polys)
                sheet[cy + j, cx + i] = (*np.clip(c, 0, 255).astype(int), 255 if real else 0)
        ex, ey = cx + int(eye * W), cy + H // 2 - max(1, round(at(f["top"], eye + .01) * W * .45))
        sheet[ey - 1:ey + 1, ex:ex + 2, :3] = (244, 240, 226)
        sheet[ey, ex, :3] = sheet[ey - 1, ex, :3] = (38, 30, 40)
    Image.fromarray(sheet[..., :3]).save(f"{OUT}/fish.png")
    x, y, w, h = CHEST
    for j in range(h):
        for i in range(w):
            sheet[y + j, x + i, 3] = 255 if abs(i - w / 2 + .5) < 13 - (2 if j < 4 else 0) and 2 < j < h - 2 else 0
    Image.fromarray(sheet[..., 3]).save(f"{OUT}/fish_shade.png")


def build_pike():
    """O lucio empalhado da taverna, de lado: 126 px da boca a cauda, meio do corpo na linha 24. Dorso verde-escuro, flanco oliva com
    fileiras de manchas claras, barriga creme e nadadeiras ruivas de raios escuros."""
    from fish_shapes import PIKE, PIKE_FINS, inside
    rnd = np.random.default_rng(7)
    out = np.zeros((128, 128, 3), float)
    ts = [p[0] for p in PIKE]
    for j in range(48):
        for i in range(128):
            t, y = (i - .5) / 126, (24 - j - .5) / 126
            top, bot = np.interp(t, ts, [p[1] for p in PIKE]), np.interp(t, ts, [p[2] for p in PIKE])
            h = y / (top if y > 0 else bot)
            c = np.array((60, 88, 42) if h > .60 else (92, 120, 52) if h > .18 else (128, 146, 68) if h > -.42 else (226, 214, 166), float)
            if t > .21 and -.40 < h < .62:       # manchas em fileiras desencontradas
                r = int(np.floor(h * 5))
                if (i + r * 3) % 7 < 3 and (j % 2 == 0 or r % 2 == 0): c = np.array((198, 196, 112), float)
            if t > .21 and h > -.4 and (i + 2 * (j % 2)) % 4 == 0: c = c * .90
            if h > .85: c = c * .85
            if abs(t - (.215 - .02 * h * h)) < .006 and h > -.85: c = c * .55      # guelra
            if t < .20 and -.35 < h < .3 and (i + j) % 5 == 0: c = c * .86
            if (abs(h) > 1.06 and t > .2 or t > .905) or any(inside(p, t, y) for p, o, _ in PIKE_FINS[3:]):
                c = np.array((190, 98, 46), float) * (.72 if (i + (j // 3 if y > 0 else -j // 3)) % 3 == 0 else 1.0)
                if (i * 5 + j * 3) % 17 == 0: c = c * .6
            out[j, i] = c * (1 + rnd.uniform(-.03, .03))
    out[48:] = (128, 146, 68)
    for j, line in enumerate((".dddd.", "doKKod", "doKKod", "dooood", ".dddd.")):       # olho pintado, com um brilho
        for i, k in enumerate(line):
            if k != ".": out[18 + j, 13 + i] = {"d": (40, 56, 30), "o": (236, 178, 58), "K": (22, 20, 24)}[k]
    out[19, 16] = (255, 250, 232)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"{OUT}/lucio.png")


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



def build_trees():
    """Arvores: 0 folha, 1 folha clara, 2-3 casca em manchas largas no comprimento (sem aneis nem riscos), 6 flor ou folha velha, 7 fruta."""
    from PIL import ImageFilter

    def fade(base, tip):
        t = np.floor(np.linspace(0, 1, 128) * 10) / 10
        d = np.abs(np.arange(16) - 7.5) / 7.5
        k = np.where(d < .12, 1.14, np.where(d > .8, .93, 1.0))
        base, tip = np.array(base, float), np.array(tip, float)
        return (base + (tip - base) * t[:, None])[None] * k[:, None, None]

    for name, leaf, light, bark, warm, fruit in (
            ("amendoeira", ((72, 126, 52), (142, 194, 84)), ((74, 130, 50), (166, 204, 90)), (176, 148, 122), ((168, 70, 46), (232, 140, 72)), (206, 150, 60)),
            ("flamboyant", ((78, 132, 50), (152, 200, 84)), ((80, 136, 50), (172, 206, 92)), (172, 138, 110), ((176, 42, 40), (244, 112, 66)), (200, 90, 60)),
            ("mangueira", ((62, 118, 56), (122, 184, 84)), ((84, 146, 58), (164, 208, 94)), (160, 122, 94), ((150, 160, 60), (190, 200, 90)), (236, 152, 58)),
            ("pinheiro", ((58, 116, 86), (112, 174, 124)), ((76, 136, 92), (150, 200, 136)), (170, 116, 88), ((90, 130, 90), (120, 150, 100)), (150, 100, 60))):
        r = np.random.default_rng(4)
        n = r.random((7, 14))
        im = Image.fromarray((np.concatenate([n, n], 1) * 255).astype(np.uint8)).resize((256, 32), Image.BICUBIC).filter(ImageFilter.GaussianBlur(1.4))
        v = np.asarray(im).astype(float)[:, :128]
        a = np.zeros((128, 128, 3))
        a[0:16], a[16:32] = fade(*leaf), fade(*light)
        a[32:64] = np.array(bark, float) * np.array([.86, .95, 1.03, 1.10])[np.digitize((v - v.mean()) / v.std(), [-.9, -.1, .8])][..., None]
        a[64:96] = a[0:32]
        a[96:112] = fade(*warm)
        a[112:] = np.array(fruit, float) * np.linspace(1.12, .86, 16)[:, None, None]
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(f"{OUT}/arvore_{name}.png")


build_faces()
build_fabrics()
build_painted()
build_boat()
build_fishing()
build_fish()
build_pike()
build_stone()
build_foliage()
build_trees()
build_clothes()
print("ok")
