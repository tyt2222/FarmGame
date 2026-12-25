"""Superficies das construcoes, alem de driftwood, props e stone (make_textures.py). Lista e uso: docs/texturas.md
Uso: python tools/make_surfaces.py

Mesma receita das outras: manchas largas em poucos tons, sombra puxando para o vinho e luz para o mel, nada de risco fino.
Pintadas em 64 x 64 e dobradas para 128 (as construcoes juntam 2 x 2 pixels). 128 px = 1,536 m.
Cada uma tem o proprio sorteio: mexer numa nao muda as outras.
"""
import os, zlib
import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "textures")
N = 64
Y, X = np.mgrid[0:N, 0:N]


def soft(r, h, w, cy, cx):
    """Ruido suave que se repete nas bordas."""
    g = r.random((cy, cx))
    y, x = np.mgrid[0:h, 0:w].astype(float)
    y, x = y / h * cy, x / w * cx
    i, j = y.astype(int), x.astype(int)
    fy, fx = y - i, x - j
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a = g[i % cy, j % cx] * (1 - fx) + g[i % cy, (j + 1) % cx] * fx
    b = g[(i + 1) % cy, j % cx] * (1 - fx) + g[(i + 1) % cy, (j + 1) % cx] * fx
    return a * (1 - fy) + b * fy


def brush(r, h, w, cy, cx, force=1.0):
    """Pinceladas: manchas em cinco tons."""
    a = .7 * soft(r, h, w, cy, cx) + .3 * soft(r, h, w, cy * 2, cx * 2)
    a = np.argsort(np.argsort(a.ravel())).reshape(a.shape) / a.size
    v = np.ones((h, w))
    for lo, k in ((.62, .08), (.84, .08)): v[a > lo] += k * force
    for hi, k in ((.36, .10), (.14, .11)): v[a < hi] -= k * force
    return v


def rich(tone, v):
    k = np.clip(v, .4, 1.35)[..., None]
    return np.asarray(tone, float) * np.where(k < 1, k ** np.array([.85, 1.1, 1.0]), k ** np.array([.8, 1.1, 1.25]))


def save(name, a):
    a = np.clip(a, 0, 255).astype(np.uint8).repeat(2, 0).repeat(2, 1)
    assert a.shape == (128, 128, 3), name
    Image.fromarray(a).save(f"{OUT}/{name}.png")


def dice(name):
    return np.random.default_rng(zlib.crc32(name.encode()))


def bevel(v, top, bottom):
    """Luz na beirada de cima e sombra na de baixo de cada peca (mascaras)."""
    v = v.copy()
    v[top] *= 1.12
    v[bottom] *= .84
    return v


# ---------------------------------------------------------------- superficies inteiras: repetem nos dois sentidos
def reboco(r):
    return rich((228, 217, 196), brush(r, N, N, 5, 6, .32))


def tijolo(r):
    row = Y // 8
    x = (X + (row % 2) * 8) % N
    tone = r.uniform(.86, 1.10, (8, 4))[row, x // 16]
    v = bevel(brush(r, N, N, 9, 7, .55) * tone, Y % 8 == 0, Y % 8 == 6)
    out = rich((172, 98, 74), v)
    joint = (Y % 8 == 7) | (x % 16 == 15)
    out[joint] = rich((186, 166, 144), brush(r, N, N, 6, 6, .4))[joint]
    return out


def lajota(r):
    """Lajes irregulares: cada ponto e da pedra mais perto, com as bordas emendando."""
    pts = [((i + .5 + (j % 2) * .5) * 16 + r.uniform(-4, 4), (j + .5) * 16 + r.uniform(-3.5, 3.5)) for j in range(4) for i in range(4)]
    d = np.stack([np.hypot((X - px + 32) % 64 - 32, ((Y - py + 32) % 64 - 32) * 1.15) for px, py in pts])
    near = np.sort(d, 0)
    who = d.argmin(0)
    joint = near[1] - near[0] < 1.7
    tone = r.uniform(.88, 1.09, 16)[who]
    v = bevel(brush(r, N, N, 6, 6, .5) * tone, np.roll(joint, 1, 0) & ~joint, np.roll(joint, -1, 0) & ~joint)
    out = rich((168, 156, 142), v)
    out[joint] = rich((112, 98, 92), brush(r, N, N, 5, 5, .4))[joint]
    return out


def xadrez(r):
    odd = ((X // 16 + Y // 16) % 2).astype(bool)
    v = bevel(brush(r, N, N, 7, 7, .5), Y % 16 == 0, Y % 16 == 15)
    return np.where(odd[..., None], rich((92, 116, 118), v), rich((222, 208, 182), v))


def taco(r):
    """Tacos em esteira: quadrados de quatro reguas, uma vez deitadas, outra em pe."""
    stand = ((X // 16 + Y // 16) % 2).astype(bool)
    a, b = np.where(stand, X, Y), np.where(stand, Y, X)
    slat = a // 4
    tone = r.uniform(.84, 1.12, (16, 4))[slat, b // 16]
    v = brush(r, N, N, 8, 8, .5) * tone
    v = bevel(v, a % 4 == 0, a % 4 == 3)
    v[b % 16 == 15] *= .88
    return rich((168, 112, 72), v)


def terracota(r):
    row = Y // 16
    x = (X + (row % 2) * 8) % N
    v = bevel(brush(r, N, N, 7, 7, .6) * r.uniform(.90, 1.09, (4, 4))[row, x // 16], (Y % 16 == 0), (Y % 16 == 14))
    out = rich((190, 112, 78), v)
    joint = (Y % 16 == 15) | (x % 16 == 15)
    out[joint] = rich((142, 104, 86), v)[joint]
    return out


def azulejo(r):
    """Azulejo branco e azul, de quatro pecas que fecham uma flor."""
    art = ["#....++++....#", "....+....+....", "...+..##..+...", "..+..####..+..", ".+..##..##..+.", ".+.##....##.+.", "+..#..##..#..+"]
    tile = np.array([[{".": 0, "+": 1, "#": 2}[c] for c in row] for row in art + art[::-1]])
    face = np.zeros((16, 16), int)
    face[1:15, 1:15] = tile
    ink = np.tile(face, (4, 4))
    v = brush(r, N, N, 6, 6, .4)
    out = rich((224, 220, 206), v)
    out[ink == 1] = rich((124, 158, 178), v)[ink == 1]
    out[ink == 2] = rich((66, 104, 140), v)[ink == 2]
    joint = (X % 16 == 15) | (Y % 16 == 15)
    out[joint] = rich((178, 172, 160), v)[joint]
    return out


def papel_flor(r):
    art = ["..o.o....", ".ooyoo...", "..oyo.g..", ".oo.oogg.", "...g.gg..", "..gg.g...", ".ggg.g...", "..g.g....", "....g...."]
    pal = {"o": (206, 122, 106), "y": (224, 180, 96), "g": (112, 132, 88)}
    v = brush(r, N, N, 3, 4, .3)
    out = rich((214, 206, 172), v)
    for j in range(4):
        for i in range(4):
            for y, row in enumerate(art):
                for x, c in enumerate(row if (i + j) % 2 else row[::-1]):
                    if c in pal:
                        yy, xx = (j * 16 + 3 + y) % N, (i * 16 + 3 + x + (j % 2) * 8) % N
                        out[yy, xx] = rich(pal[c], v[yy, xx][None])[0]
    return out


def papel_listra(r):
    v = brush(r, N, N, 3, 4, .3)
    out = np.where(((X // 8) % 2 == 0)[..., None], rich((146, 166, 152), v), rich((208, 206, 182), v))
    line = X % 16 == 11
    out[line] = rich((190, 150, 96), v)[line]
    return out


def terra(r):
    v = brush(r, N, N, 9, 8, 1.1)
    return rich((112, 78, 58), v)


def sal(r):
    """Sal grosso: branco com sombras frias em manchas e cristais soltos, claros e escuros."""
    out = rich((222, 225, 226), brush(r, N, N, 8, 8, .30))
    grain = r.random((N, N))
    out[grain > .92] = (244, 245, 242)
    out[grain < .045] = (198, 206, 216)
    rose = soft(r, N, N, 5, 5) > .66
    out[rose] = out[rose] * (1.02, .985, .97)
    return out


def palhinha(r):
    """Trancado de palha: cestos, encostos e esteiras."""
    over = ((X // 4 + Y // 4) % 2).astype(bool)
    a = np.where(over, Y, X) % 4
    v = brush(r, N, N, 6, 6, .5) * np.where(a == 0, 1.10, np.where(a == 3, .74, 1.0))
    return rich((206, 168, 108), v)


# ---------------------------------------------------------------- folhas de oito faixas (128 x 16 cada), como props e driftwood
y, x = np.mgrid[0:8, 0:N]


def edges(v, up=1.14, down=.70):
    v = v.copy()
    v[0] *= up
    v[-1] *= down
    return v


def madeiras(r):
    out = []
    for tone in ((212, 186, 146), (98, 68, 54), (156, 88, 62), (152, 144, 134)):       # betula, nogueira, cerejeira, cinza do tempo
        out.append(rich(tone, edges(brush(r, 8, N, 3, 7, .9))))
    for tone, bare in (((224, 216, 200), (170, 130, 94)), ((100, 138, 154), (156, 118, 86)), ((124, 148, 110), (156, 118, 86))):   # pintadas e gastas
        a = soft(r, 8, N, 3, 9)
        v = edges(brush(r, 8, N, 3, 7, .5))
        out.append(np.where((a > np.quantile(a, .88))[..., None], rich(bare, v), rich(tone, v)))
    out.append(rich((122, 58, 48), edges(brush(r, 8, N, 3, 6, .8))))                    # mogno
    return np.concatenate(out)


def pintadas(r):
    out = []       # tinta lisa: tres brancos quase iguais, azul, verde, ocre, e dois tons de madeira encerada
    for tone in ((226, 216, 198), (218, 208, 190), (230, 222, 206), (104, 138, 152), (128, 148, 112), (204, 168, 104), (142, 92, 64), (118, 76, 58)):
        out.append(rich(tone, edges(brush(r, 8, N, 3, 6, .42), 1.06, .86)))
    return np.concatenate(out)


def tecidos(r):
    v = lambda f=.35: brush(r, 8, N, 2, 7, f)
    tartan = lambda: .5 * ((x % 8) < 4) + .5 * (y < 4)
    out = []
    for dark, light in (((150, 52, 46), (222, 196, 164)), ((62, 92, 124), (212, 208, 190))):       # xadrez vermelho e azul
        k = tartan()[..., None]
        out.append(rich(np.array(light) * (1 - k) + np.array(dark) * k, v()))
    k = (((x // 2) + (y // 2)) % 2)[..., None]                                                      # vichy verde
    out.append(rich(np.array((222, 214, 190)) * (1 - k) + np.array((120, 144, 102)) * k, v()))
    k = ((x % 8) < 3)[..., None]                                                                    # listra azul
    out.append(rich(np.where(k, (92, 122, 146), (226, 216, 194)), v()))
    knit = np.where((x + np.abs(y % 4 - 2)) % 4 < 2, 1.05, .84)                                     # trico ocre
    out.append(rich((204, 150, 78), knit * v()))
    pal = np.array([(182, 86, 70), (222, 202, 166), (98, 130, 146), (206, 154, 82), (124, 144, 100), (156, 104, 122)])
    q = pal[r.permutation(np.arange(8) % 6)][x // 8]                                                # retalhos
    seam = np.where((x % 8 == 7) | (y == 7), .72, np.where(((x % 8 + y) % 4 == 0), 1.06, 1.0))
    out.append(rich(q, seam * v(.2)))
    out.append(rich((112, 44, 62), edges(v(1.0), 1.12, .8)))                                        # veludo vinho
    hole = ((x % 4 == 1) & (y % 4 == 1)) | ((x % 4 == 3) & (y % 4 == 3))                            # renda
    out.append(rich((232, 224, 208), np.where(hole, .76, 1.0) * np.where(y == 7, .86, 1.0) * v(.2)))
    return np.concatenate(out)


def metais(r):
    out = []
    for tone, force in (((84, 80, 88), .8), ((198, 150, 74), .8), ((184, 104, 70), .8)):            # ferro, latao, cobre
        out.append(rich(tone, edges(brush(r, 8, N, 2, 6, force), 1.24, .72)))
    a = soft(r, 8, N, 3, 8)                                                                          # cobre esverdeado
    v = edges(brush(r, 8, N, 2, 6, .7), 1.16, .74)
    out.append(np.where((a > np.quantile(a, .8))[..., None], rich((160, 100, 72), v), rich((112, 158, 138), v)))
    out.append(rich((226, 184, 92), edges(brush(r, 8, N, 2, 5, .8), 1.24, .74)))                     # dourado
    a = soft(r, 8, N, 3, 9)                                                                          # ferrugem
    v = edges(brush(r, 8, N, 3, 8, .9), 1.12, .72)
    out.append(np.where((a > np.quantile(a, .62))[..., None], rich((96, 82, 84), v), rich((158, 88, 58), v)))
    out.append(rich((186, 188, 190), edges(brush(r, 8, N, 2, 5, .6), 1.18, .76)))                    # prata
    v = edges(brush(r, 8, N, 2, 6, .5), 1.14, .72)                                                   # chapa rebitada
    v[2:4][:, x[0] % 16 == 4] = 1.22
    v[4][x[0] % 16 == 4] *= .72
    v[:, x[0] % 16 == 15] *= .78
    out.append(rich((128, 130, 136), v))
    return np.concatenate(out)


def telhas(r):
    out = []
    # ardosia azul, ardosia roxa, barro, barro claro, lasca cinza, lasca com musgo, chapa verde, sape
    for tone, cx, force in (((92, 108, 128), 6, .8), ((104, 88, 112), 6, .8), ((178, 92, 62), 7, .8), ((206, 146, 100), 7, .7), ((146, 136, 126), 9, .9)):
        out.append(rich(tone, edges(brush(r, 8, N, 3, cx, force), 1.16, .72)))
    a = soft(r, 8, N, 3, 8)
    v = edges(brush(r, 8, N, 3, 9, .8), 1.14, .74)
    out.append(np.where((a > np.quantile(a, .6))[..., None], rich((112, 134, 74), v), rich((132, 118, 104), v)))
    out.append(rich((110, 154, 140), edges(brush(r, 8, N, 2, 6, .7), 1.18, .72)))
    out.append(rich((198, 162, 98), edges(brush(r, 8, N, 5, 6, 1.0), 1.12, .68)))
    return np.concatenate(out)


# ---------------------------------------------------------------- vitral: a esquerda uma janela em arco (32 x 64), a direita a rosacea (32 x 32 no alto)
def vitral(r):
    out = np.zeros((N, N, 3))
    lead = (58, 50, 62)
    v = brush(r, N, N, 10, 10, .7)
    yy, xx = np.mgrid[0:64, 0:32]
    sky = np.array([(232, 188, 98), (226, 150, 86), (120, 168, 186)])
    a = np.zeros((64, 32, 3))
    ray = ((np.arctan2(yy - 24, xx - 15.5) / np.pi * 8 + 16).astype(int)) % 3          # raios do sol
    a[:] = sky[ray]
    wave = 41 + (2 * np.sin(xx / 32 * 4 * np.pi)).round()                               # mar em tres faixas
    for k, tone in enumerate(((86, 158, 168), (62, 122, 156), (50, 88, 132))):
        a[yy >= wave + k * 8] = tone
    line = np.zeros((64, 32), bool)
    line |= (np.arctan2(yy - 24, xx - 15.5) / np.pi * 8 + 16) % 1 < .16
    line &= yy < wave
    for k in range(3): line |= yy == wave + k * 8
    sun = np.hypot(yy - 24, xx - 15.5)
    line &= sun > 7
    line |= (sun > 6.2) & (sun < 7.4)
    a[sun <= 6.2] = (246, 214, 120)
    fish = ["...####...#", ".#######.##", "#.#########", ".#######.##", "...####...#"]     # o peixe branco no mar
    for j, row in enumerate(fish):
        for i, c in enumerate(row):
            if c == "#": a[50 + j, 10 + i], line[50 + j, 10 + i] = (236, 228, 204), False
    line |= (xx < 1) | (xx > 30) | (yy < 1) | (yy > 62)
    a = rich(a, v[:, :32])
    a[line] = lead
    out[:, :32] = a
    yy, xx = np.mgrid[0:32, 0:32] - 15.5
    d, t = np.hypot(yy, xx), (np.arctan2(yy, xx) / np.pi * 4 + 8.5)
    pal = np.array([(190, 74, 62), (232, 184, 92)])
    b = pal[t.astype(int) % 2].astype(float)
    b[d > 10.5] = np.array([(78, 128, 160), (118, 160, 122)])[(t[d > 10.5] + .5).astype(int) % 2]
    b[d < 4.2] = (240, 226, 190)
    b = rich(b, v[:32, 32:])
    b[(np.abs(d - 10.5) < .7) | (np.abs(d - 4.4) < .7) | ((t % 1 < .10) & (d > 4.4) & (d < 10.5)) | (d > 15)] = lead
    out[:32, 32:] = b
    out[32:, 32:] = lead
    return out


# ------------------------------------------------------------------ colchas: uma por cama (bedding, em houses/interior.py)
CREAM, RED, BLUE, OCHRE, GREEN, PLUM, NAVY, TEAL, CORAL, WINE = ((226, 212, 180), (176, 66, 56), (92, 128, 156), (212, 158, 78), (118, 144, 92),
    (150, 98, 122), (52, 72, 104), (74, 134, 134), (214, 122, 92), (112, 44, 62))


def stitch(img, r, c=8, force=.2):
    """Volume do acolchoado: luz em cima e a esquerda de cada quadro de c pixels, costura funda embaixo e a direita."""
    v = brush(r, N, N, 5, 5, force)
    v[(Y % c == 0) | (X % c == 0)] *= 1.07
    v[(Y % c == c - 1) | (X % c == c - 1)] *= .80
    return rich(img, v)


def cells(r, colors, c=8):
    """Sorteio de cores por quadro, sem duas iguais encostadas (nem na emenda)."""
    n = N // c
    g = np.full((n, n), -1)
    for j in range(n):
        for i in range(n):
            near = {g[j - 1, i], g[j, i - 1], g[(j + 1) % n, i], g[j, (i + 1) % n]}
            g[j, i] = r.choice([k for k in range(len(colors)) if k not in near])
    return g


def patchwork(r, colors, c=8):
    """Retalhos: uns lisos, uns de bolinha, uns listrados, uns com moldura."""
    g, kind = cells(r, colors, c), r.integers(0, 5, (N // c, N // c))
    img = np.array(colors, float)[g][Y // c, X // c]
    k, x, y = kind[Y // c, X // c], X % c, Y % c
    mark = (k == 1) & (x % 4 == 2) & (y % 4 == 2) | (k == 2) & (x % 4 < 2) | (k == 3) & ((x == 2) | (x == c - 3) | (y == 2) | (y == c - 3)) & (np.minimum(x, y) >= 2) & (np.maximum(x, y) <= c - 3)
    return np.where(mark[..., None], img * .45 + np.array(CREAM) * .55, img)


def pick(k, *colors):
    return np.array(colors, float)[np.asarray(k).astype(int)]


def plaid(a, b, line, c=16):
    x, y = X % c < c // 2, Y % c < c // 2
    k = (.5 * x + .5 * y)[..., None]
    img = np.array(b) * (1 - k) + np.array(a) * k
    return np.where(((X % c == c * 3 // 4) | (Y % c == c * 3 // 4))[..., None], line, img)


def stamp(img, rows, color, c=16, only=None):
    """Desenho pequeno no meio de cada quadro de c pixels."""
    h, w = len(rows), len(rows[0])
    for j in range(0, N, c):
        for i in range(0, N, c):
            if only and not only(i // c, j // c): continue
            for b, line in enumerate(rows):
                for a, ch in enumerate(line):
                    if ch == "#": img[j + (c - h) // 2 + b, i + (c - w) // 2 + a] = color
    return img


SHELL = (".#.#.#.", "#.#.#.#", "#.#.#.#", "#.#.#.#", ".#####.", "..###..", "..###..")
STAR = ("...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", ".#...#.")
ANCHOR = ("...#...", "..###..", "...#...", "#..#..#", "##.#.##", ".#####.", "...#...")
diamond = lambda c: np.abs(X % c - c / 2 + .5) + np.abs(Y % c - c / 2 + .5)

COLCHAS = {
    "jo": lambda r: patchwork(r, (RED, OCHRE, GREEN, BLUE, CREAM, PLUM)),
    "barlow": lambda r: pick((np.maximum(np.abs(X % 16 - 7.5), np.abs(Y % 16 - 7.5)) // 2) % 4, OCHRE, CREAM, BLUE, NAVY),     # quadros dentro de quadros
    "nina": lambda r: stamp(pick((X // 16 + Y // 16) % 2, CORAL, CREAM), SHELL, (250, 238, 214), only=lambda i, j: (i + j) % 2 == 0),
    "bea": lambda r: pick(np.where(diamond(16) < 3, 2, diamond(16) < 7), CREAM, BLUE, NAVY),
    "ben": lambda r: plaid(NAVY, (150, 172, 180), CREAM),
    "cecily": lambda r: np.where((np.maximum(np.abs(X % 16 - 7.5), np.abs(Y % 16 - 7.5)) > 6)[..., None], CREAM,           # quadradinhos de croche com flor
                                 np.where((diamond(16) < 2)[..., None], OCHRE, np.where((diamond(16) < 6)[..., None], np.array((CORAL, PLUM, RED, BLUE), float)[cells(r, range(4), 16)][Y // 16, X // 16], GREEN))),
    "jake": lambda r: pick(np.select([Y % 32 < 14, Y % 32 < 17, Y % 32 < 20, Y % 32 < 23], [0, 1, 2, 1], 0), (64, 98, 118), CREAM, CORAL),
    "helen": lambda r: pick(np.digitize(((X + Y // 8 * 8) % 16 - 7.5) ** 2 + (Y % 8) ** 2, (40, 62)), (96, 150, 140), CREAM, (66, 116, 116)),     # escamas
    "ignatius": lambda r: patchwork(r, ((150, 100, 70), OCHRE, CREAM, (122, 132, 104), WINE), 16),
    "hospede_a": lambda r: plaid(RED, CREAM, OCHRE),
    "hospede_b": lambda r: plaid(GREEN, CREAM, WINE),
    "jonah": lambda r: plaid((82, 108, 78), RED, OCHRE),
    "lia": lambda r: pick((Y + (np.abs(X % 16 - 7.5) // 2).astype(int)) // 8 % 8, OCHRE, CORAL, PLUM, BLUE, TEAL, GREEN, CREAM, RED),    # ondas de todas as cores
    "lorraine": lambda r: pick(np.select([X % 16 < 8, X % 16 < 10, X % 16 < 14], [0, 1, 2], 1), CREAM, CORAL, TEAL),
    "marina": lambda r: pick((Y + (np.abs(X % 16 - 7.5) // 2).astype(int)) % 16 < 5, (70, 112, 146), (176, 204, 204)),
    "otto": lambda r: plaid((70, 66, 74), (166, 78, 60), CREAM),
    "tess": lambda r: pick((Y + (np.abs(X % 16 - 7.5)).astype(int)) // 4 % 4, OCHRE, CREAM, (170, 104, 62), CREAM),
    "toby": lambda r: stamp(pick((X // 16 + Y // 16) % 2, CREAM, RED), STAR, OCHRE, only=lambda i, j: (i + j) % 2 == 0),
    "jogador": lambda r: plaid((112, 110, 98), (168, 156, 132), (126, 88, 70)),
    "abel": lambda r: pick(np.where(np.abs(diamond(16) - 7.5) < .6, 1, 0), WINE, OCHRE),
}


# ------------------------------------------------------------------ comidas: 16 quadros de 32 pixels (houses/food.py diz qual e qual)
def comidas():
    r = dice("comidas")
    y, x = np.mgrid[0:32, 0:32]
    dx, dy = x - 15.5, y - 15.5
    R, A = np.hypot(dx, dy), np.arctan2(dy, dx)
    out = np.zeros((128, 128, 3))
    tone = lambda c, *a: rich(c, brush(r, 32, 32, *(a or (6, 6, .8))))

    def put(k, img):
        out[k // 4 * 32:k // 4 * 32 + 32, k % 4 * 32:k % 4 * 32 + 32] = img

    def dots(img, n, color, size=1, lim=13, low=0):
        for _ in range(n):
            a, d = r.random() * 6.28, low + (lim - low) * r.random() ** .6
            i, j = int(15.5 + d * np.cos(a)), int(15.5 + d * np.sin(a))
            img[j:j + size, i:i + size] = np.array(color) * r.uniform(.9, 1.06)
        return img

    def strips(*rows):
        return np.concatenate(rows)

    jag = R + 1.6 * np.sin(A * 7) + r.uniform(-.8, .8, (32, 32))
    # 0 pao de hamburguer visto de cima
    img = np.where((jag > 13.5)[..., None], tone((240, 200, 128)), np.where((jag > 11)[..., None], tone((226, 160, 84)), tone((206, 126, 60))))
    for _ in range(26):
        a, d = r.random() * 6.28, 11 * r.random() ** .5
        i, j = int(15.5 + d * np.cos(a)), int(15.5 + d * np.sin(a))
        img[j, i:i + 2] = (250, 228, 172)
    put(0, img)
    # 1 tiras: lado do pao, carne, tomate, queijo
    edge = lambda c, n=8: rich(c, edges(brush(r, n, 32, 2, 9, 1.0), 1.12, .8))
    put(1, strips(edge((236, 190, 116)), edge((104, 62, 48)), edge((198, 58, 46)), edge((246, 190, 70))))
    # 2 alface
    v = brush(r, 32, 32, 9, 9, 1.5)
    img = rich((108, 158, 66), v)
    img[(np.abs(np.sin(A * 6)) < .16) & (R > 4)] = (178, 204, 110)
    put(2, img)
    # 3 pao rustico: casca com cortes e farinha
    img = tone((178, 104, 54), 5, 5, 1.2)
    img[R > 13] = rich((142, 78, 44), brush(r, 32, 32, 5, 5))[R > 13]
    for k in (-6, 1, 8):
        cut = np.abs(dx + dy * .35 - k) + (np.abs(dy) > 9 - abs(k) * .3) * 9
        img[cut < 1.7] = (206, 140, 78)
        img[cut < .8] = (244, 216, 162)
    put(3, dots(img, 26, (238, 214, 172)))
    # 4 torta de frutas com trelica
    img = tone((150, 40, 60), 9, 9, 1.4)
    dots(img, 40, (206, 72, 84), 2)
    a, b = (x + y) % 9, (x - y) % 9
    for q, z in ((a, b), (b, a)):
        img[q < 4] = rich((230, 172, 96), brush(r, 32, 32, 7, 7, .6))[q < 4]
        img[q == 0] = (250, 210, 138)
        img[q == 3] = (184, 118, 62)
    rim = R > 12.6
    img[rim] = np.where(((A * 11 / np.pi).astype(int) % 2 == 0)[..., None], (240, 190, 114), (208, 146, 78))[rim]
    put(4, img)
    # 5 tiras: massa pregueada, louca branca com risco azul, barro vidrado, bambu
    crimp = edge((228, 172, 98)); crimp[:, ::4] = (190, 126, 68)
    china = edge((238, 232, 216)); china[2] = (84, 120, 158); china[4, ::2] = (84, 120, 158)
    clay = edge((166, 92, 62)); clay[:3] = edge((72, 118, 126))[:3]
    cane = edge((214, 150, 88)); cane[3] = (150, 92, 54); cane[5, ::3] = (240, 190, 124)
    put(5, strips(crimp, china, clay, cane))
    # 6 ensopado: caldo com batata, cenoura, peixe e salsa
    img = tone((206, 132, 58), 5, 5, 1.0)
    for n, c, s in ((9, (244, 216, 146), 4), (8, (226, 104, 48), 3), (7, (246, 236, 214), 4), (22, (104, 150, 66), 1)): dots(img, n, c, s, 11)
    img[R > 14] = (166, 98, 48)
    put(6, img)
    # 7 massa de taco, de lado
    img = tone((240, 188, 92), 8, 8, .7)
    dots(img, 26, (224, 120, 56), 2, 15); dots(img, 18, (250, 216, 136), 2, 15)
    img[29:] = (216, 118, 58)
    put(7, img)
    # 8 recheio: folhas, tomate, queijo e peixe
    img = rich((112, 156, 66), brush(r, 32, 32, 10, 10, 1.5))
    for n, c, s in ((16, (204, 56, 48), 3), (12, (250, 200, 86), 2), (8, (250, 240, 222), 3), (14, (70, 112, 52), 2)): dots(img, n, c, s, 15)
    put(8, img)
    # 9 queijo: massa com furos; a casca nas 6 linhas de baixo
    img = tone((246, 200, 92), 6, 6, .5)
    for i, j, s in ((5, 5, 3), (17, 3, 4), (25, 11, 3), (10, 14, 4), (19, 18, 3), (3, 20, 3)):
        img[j:j + s, i:i + s] = (214, 154, 58); img[j + s - 1, i:i + s] = (252, 224, 140)
    img[26:] = edge((196, 72, 52), 6)
    put(9, img)
    # 10 peixe assado visto de cima, cabeca para +u
    img = np.where((np.abs(dy) > 11)[..., None], tone((226, 196, 146)), np.where((np.abs(dy) > 6)[..., None], tone((190, 152, 104)), tone((120, 104, 92))))
    for k in (4, 9, 14, 19): img[(np.abs(x - k - dy * .3) < 1) & (np.abs(dy) < 11)] = (74, 50, 44)
    img[(np.abs(x - 24 + dy * dy * .02) < 1)] = (96, 78, 70)
    for s in (7, 22): img[s:s + 3, 26:29] = (248, 244, 230); img[s + 1, 27] = (30, 26, 30)
    put(10, img)
    # 11 tiras: batata frita, limao, cenoura e folha
    fry = edge((248, 204, 104)); fry[:, ::5] = (226, 160, 70)
    put(11, strips(fry, edge((246, 218, 84)), edge((232, 116, 52)), edge((96, 142, 62))))
    # 12 prato
    img = tone((240, 234, 218), 4, 4, .4)
    img[(R > 12) & (R < 13.4)] = (84, 120, 158)
    img[(R > 9) & (R < 10)] = (208, 200, 188)
    put(12, img)
    # 13 rosca de canela com cobertura
    turn = (R / 5.2 - A / 6.283) % 1
    img = np.where((turn < .32)[..., None], (140, 78, 46), tone((232, 180, 108)))
    ice = brush(r, 32, 32, 6, 6) > 1.07
    img[ice & (R < 12)] = (252, 244, 226)
    put(13, img)
    # 14 pao no vapor, com as pregas
    img = tone((248, 236, 206), 6, 6, .4)
    img[(np.abs(np.sin(A * 4 + R * .16)) < .20) & (R > 2) & (R < 11)] = (206, 178, 132)
    img[R < 2] = (190, 156, 112)
    put(14, img)
    # 15 miolo de pao cortado
    img = tone((250, 226, 172), 9, 9, .5)
    dots(img, 40, (228, 190, 126), 1, 13)
    img[R > 13.2] = (176, 104, 56)
    put(15, img)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"{OUT}/comidas.png")


# ------------------------------------------------------------------ objetos: 16 quadros de 32 pixels (houses/objects.py diz qual e qual)
def objetos():
    r = dice("objetos")
    y, x = np.mgrid[0:32, 0:32]
    dx, dy = x - 15.5, y - 15.5
    R, A = np.hypot(dx, dy), np.arctan2(dy, dx)
    out = np.zeros((128, 128, 3))
    tone = lambda c, h=32, w=32, *a: rich(c, brush(r, h, w, *(a or (5, 5, .7))))
    edge = lambda c: rich(c, edges(brush(r, 8, 32, 2, 9, .9), 1.12, .8))

    def put(k, img):
        out[k // 4 * 32:k // 4 * 32 + 32, k % 4 * 32:k % 4 * 32 + 32] = img

    def specks(img, n, color, size=1):
        h, w = img.shape[:2]
        for _ in range(n):
            i, j = r.integers(0, w - size + 1), r.integers(0, h - size + 1)
            img[j:j + size, i:i + size] = np.array(color) * r.uniform(.88, 1.08)
        return img

    # 0 e 1 lombadas: 8 livros de 8 x 32, com nervuras, titulo e friso
    gold, cream = (232, 186, 92), (238, 222, 184)
    books = [((168, 58, 52), gold, 0), ((62, 96, 134), cream, 1), ((84, 118, 72), gold, 2), ((206, 146, 66), (126, 62, 44), 0),
             ((128, 48, 60), cream, 2), ((58, 116, 122), gold, 0), ((118, 126, 62), cream, 1), ((226, 206, 164), (150, 70, 56), 2)]
    for q in (0, 1):
        img = np.zeros((32, 32, 3))
        for i in range(4):
            c, ink, style = books[q * 4 + i]
            a = rich(c, brush(r, 32, 8, 6, 2, .7))
            a[:, 0] = a[:, 0] * .74; a[:, 7] = a[:, 7] * .80; a[:, 2] = np.minimum(a[:, 2] * 1.14, 255)
            if style == 0:
                for j in (4, 22): a[j:j + 2, 1:7] = ink
                a[9:15, 2:6] = np.array(c) * .62; a[10, 3:5] = ink; a[12, 2:6] = ink
            elif style == 1:
                a[6:16, 2:6] = ink; a[8, 3:5] = c; a[10, 3:5] = c; a[12, 3:5] = c; a[24, 1:7] = ink
            else:
                for j in (3, 11, 19, 25): a[j, 1:7] = ink
                a[14:17, 3:5] = ink
            a[28:] = rich(c, np.ones((4, 8)))
            img[:, i * 8:i * 8 + 8] = a
        put(q, img)
    # 2 tiras: miolo de paginas, rolha, cafe, escuro
    pages = edge((240, 224, 188)); pages[2::3] = (206, 182, 142)
    cork = specks(edge((190, 138, 88)), 16, (140, 92, 58))
    put(2, np.concatenate([pages, cork, edge((122, 70, 44)), edge((58, 46, 52))]))
    # 3 livro aberto: linhas escritas, um desenho e a dobra
    img = tone((244, 230, 196), 32, 32, 4, 4, .35)
    for j in range(5, 28, 3):
        for x0 in (3, 18):
            if x0 == 18 and j > 15: continue
            img[j, x0:x0 + r.integers(7, 11)] = (128, 98, 92)
    img[18:27, 19:29] = (206, 220, 210); img[22:24, 21:27] = (74, 112, 134); img[21, 22:25] = (74, 112, 134); img[21:25, 27] = (74, 112, 134)
    img[:, 15:17] = (196, 170, 132)
    put(3, img)
    # 4 tiras: sal, ervas, paprica, feijao    5 tiras: picles, geleia, mel, conchinhas
    def fill(c, *bits):
        a = rich(c, brush(r, 8, 32, 3, 10, 1.0))
        for n, k, s in bits: specks(a, n, k, s)
        return a
    put(4, np.concatenate([fill((240, 228, 220), (26, (255, 250, 244), 1), (12, (226, 178, 166), 1)), fill((96, 128, 62), (24, (148, 172, 84), 1), (16, (62, 88, 50), 2)),
                           fill((198, 78, 46), (28, (232, 124, 64), 1), (10, (150, 48, 42), 1)), fill((196, 134, 76), (18, (232, 184, 120), 2), (10, (132, 76, 52), 2))]))
    put(5, np.concatenate([fill((158, 168, 78), (12, (96, 126, 56), 3), (10, (204, 206, 120), 1)), fill((112, 48, 92), (16, (158, 76, 124), 2), (8, (72, 32, 68), 2)),
                           fill((234, 164, 54), (10, (252, 206, 104), 2)), fill((226, 196, 160), (14, (250, 236, 214), 2), (8, (206, 136, 118), 2))]))
    # 6 tampa de pano xadrez com o cordao, vista de cima
    a, b = (x // 4) % 2, (y // 4) % 2
    img = np.where((a + b == 0)[..., None], tone((246, 234, 212)), np.where((a + b == 1)[..., None], tone((226, 138, 116)), tone((190, 66, 58))))
    img[(R > 10.4) & (R < 12)] = (196, 148, 92)
    put(6, img)
    # 7 tiras de louca: branca com flores azuis, vermelha com faixa creme, verde pingada, amarela com risco marrom
    china = edge((242, 236, 220)); china[1] = (78, 116, 158); china[6] = (78, 116, 158)
    for i in range(1, 32, 8):
        china[3:5, i:i + 2] = (78, 116, 158); china[4, i + 3] = (110, 150, 104); china[3, i + 4] = (110, 150, 104); china[2, i] = (128, 164, 196); china[5, i + 1] = (128, 164, 196)
    red = edge((186, 66, 56)); red[2:4] = (240, 218, 178); red[2, ::4] = (186, 66, 56)
    green = edge((112, 148, 108)); green[:2] = edge((226, 216, 178))[:2]; green[2, 1::3] = (226, 216, 178)
    ocher = edge((222, 172, 92)); ocher[2] = (138, 78, 52); ocher[5, ::2] = (138, 78, 52)
    put(7, np.concatenate([china, red, green, ocher]))
    # 8 monte de moedas
    img = tone((150, 96, 44))
    for _ in range(46):
        i, j = r.integers(2, 29), r.integers(2, 29)
        d = np.hypot(x - i, y - j)
        k = r.uniform(.9, 1.06)
        img[d < 3.3] = np.array((178, 116, 44)) * k; img[d < 2.5] = np.array((240, 190, 84)) * k; img[j - 1, i - 1:i + 1] = (255, 236, 160)
    put(8, img)
    # 9 tiras de metal: cobre, ferro, esmalte azul salpicado, latao
    def metal(c, lit):
        a = edge(c); a[2, ::1] = np.array(c) * 1.10; a[2, 4:12] = lit; a[2, 20:28] = lit
        return a
    enamel = edge((74, 108, 142)); specks(enamel, 26, (206, 220, 226)); enamel[0] = (46, 58, 84)
    put(9, np.concatenate([metal((198, 112, 70), (246, 186, 134)), metal((84, 80, 92), (138, 136, 148)), enamel, metal((218, 164, 74), (255, 226, 146))]))
    # 10 tampa de panela, aneis de metal com um brilho
    img = tone((104, 98, 108), 32, 32, 4, 4, .5)
    img[(R > 13) | ((R > 8) & (R < 9.2))] = (70, 64, 76)
    img[(R > 10) & (R < 12.4) & (np.abs(A + 2.2) < .5)] = (176, 174, 180)
    put(10, img)
    # 11 la: 4 cores de 16 x 16, fios em duas direcoes
    img = np.zeros((32, 32, 3))
    for j, c in enumerate(((196, 74, 66), (84, 128, 162), (118, 146, 84), (238, 216, 172))):
        u, v = np.meshgrid(np.arange(16), np.arange(16))
        w = np.where((u + v) % 16 < 8, (u + v * 2) % 4, (u * 2 - v) % 4)
        a = rich(c, np.array([.80, 1.0, 1.14, 1.0])[w])
        img[j // 2 * 16:j // 2 * 16 + 16, j % 2 * 16:j % 2 * 16 + 16] = a
    put(11, img)
    # 12 rosa dos ventos    13 mostrador de relogio
    base = tone((244, 232, 200), 32, 32, 4, 4, .3)
    img = base.copy()
    img[(R > 13.4)] = (120, 78, 54)
    for k in range(4):
        t = k * np.pi / 2
        u, v = dx * np.cos(t) + dy * np.sin(t), -dx * np.sin(t) + dy * np.cos(t)
        arm = (u > 0) & (u < 11.5) & (np.abs(v) < 3.2 * (1 - u / 11.5))
        c = (196, 66, 56) if k == 3 else (64, 88, 118)
        img[arm & (v >= 0)] = c; img[arm & (v < 0)] = np.array(c) * .7
        u, v = dx * np.cos(t + .785) + dy * np.sin(t + .785), -dx * np.sin(t + .785) + dy * np.cos(t + .785)
        img[(u > 4) & (u < 9) & (np.abs(v) < 1.0)] = (206, 156, 84)
    put(12, img)
    img = base.copy()
    img[(R > 14)] = (120, 78, 54)
    for k in range(12):
        t = k * np.pi / 6
        i, j = int(round(15.5 + 11.5 * np.cos(t))), int(round(15.5 + 11.5 * np.sin(t)))
        img[j - (k % 3 == 0):j + 1, i - (k % 3 == 0):i + 1] = (72, 48, 52)
    for t, n, w in ((-1.57 + .52 * 10, 7, .9), (-1.57 + .52 * 2, 10.5, .7)):
        u, v = dx * np.cos(t) + dy * np.sin(t), -dx * np.sin(t) + dy * np.cos(t)
        img[(u > -1.5) & (u < n) & (np.abs(v) < w)] = (72, 48, 52)
    put(13, img)
    # 14 concha em leque: raios que saem da base (u = 0) e faixas
    fx = x + 3.0
    t, d = np.arctan2(dy, fx), np.hypot(fx, dy)
    img = np.where((d % 9 < 5)[..., None], tone((240, 196, 166)), tone((222, 142, 122)))
    img[np.sin(t * 17) > .55] = (250, 232, 208)
    img[np.sin(t * 17) < -.82] = (184, 104, 98)
    put(14, img)
    # 15 panos: 4 padroes de 16 x 16
    u, v = np.meshgrid(np.arange(16), np.arange(16))
    pats = [np.where((v % 8 < 3)[..., None], (92, 128, 160), (240, 230, 208)), np.where(((u // 4 + v // 4) % 2 == 0)[..., None], (198, 80, 68), (240, 224, 198)),
            np.where(((u % 5 == 2) & (v % 5 == 2))[..., None], (246, 236, 210), (222, 168, 92)), np.where(((u % 8 < 2) | (v % 8 < 2))[..., None], (232, 222, 186), (120, 148, 104))]
    img = np.zeros((32, 32, 3))
    for j, a in enumerate(pats): img[j // 2 * 16:j // 2 * 16 + 16, j % 2 * 16:j % 2 * 16 + 16] = rich(a, brush(r, 16, 16, 3, 3, .5))
    put(15, img)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"{OUT}/objetos.png")


# ------------------------------------------------------------------ cartazes: mapas e desenhos de parede (POSTERS em houses/objects.py)
COAST = [(-6, -42), (1, -40), (8, -36), (24, -35), (32, -29), (27, -24), (22, -20), (25, -10), (33, -5), (28, 0), (27, 8), (21, 14), (16, 21), (14, 27),
         (8, 33), (6, 42), (-4, 41), (-12, 36), (-20, 32), (-31, 26), (-36, 18), (-42, 12), (-43, -5), (-32, -12), (-35, -20), (-30, -31), (-15, -33)]


def cartazes():
    r = dice("cartazes")
    out = np.zeros((192, 128, 3))

    def put(x0, y0, w, h, bg, draw, grain=.5):
        im = Image.new("RGB", (w, h), bg)
        draw(ImageDraw.Draw(im), w, h)
        out[y0:y0 + h, x0:x0 + w] = rich(np.asarray(im, float), brush(r, h, w, 5, 7, grain))

    paper, sea, sea2, land, sand, ink, red = (238, 216, 168), (120, 172, 184), (98, 150, 170), (130, 156, 92), (232, 200, 136), (104, 68, 58), (196, 62, 50)
    cross = lambda d, x, y, c=red: (d.line([x - 1, y - 1, x + 1, y + 1], c), d.line([x - 1, y + 1, x + 1, y - 1], c))

    def rose(d, x, y):
        d.line([x - 3, y, x + 3, y], ink); d.line([x, y - 4, x, y + 3], ink); d.point([(x, y - 4), (x, y - 3)], red)

    def world(d, w, h):
        d.rectangle([2, 2, w - 3, h - 3], sea, ink)
        for x in range(12, w - 4, 11): d.line([x, 3, x, h - 4], sea2)
        for y in (13, 24): d.line([3, y, w - 4, y], sea2)
        for pts, c in (([(6, 7), (14, 5), (21, 8), (19, 13), (14, 15), (12, 19), (8, 14)], land), ([(14, 20), (20, 22), (21, 28), (17, 36), (14, 29)], sand),
                       ([(28, 8), (35, 6), (38, 10), (33, 13), (28, 12)], land), ([(28, 16), (37, 15), (41, 21), (36, 31), (32, 32), (29, 23)], sand),
                       ([(39, 7), (52, 5), (60, 9), (57, 16), (49, 19), (43, 14)], land), ([(50, 27), (58, 26), (59, 32), (52, 33)], sand)):
            d.polygon(pts, c, ink)
        way = [(23, 15), (25, 19), (25, 24), (27, 34), (34, 36), (42, 30), (47, 24)]
        for a, b in zip(way, way[1:]): d.line([*a, (a[0] + b[0]) // 2, (a[1] + b[1]) // 2], red)
        cross(d, 47, 24); rose(d, 9, 33)

    def wreck(d, w, h):
        d.rectangle([1, 1, w - 2, h - 2], None, (190, 148, 96))
        d.polygon([(0, 0), (20, 0), (17, 7), (22, 14), (17, 21), (12, 27), (14, 35), (8, 42), (0, 42)], land, ink)
        for x, y in ((4, 8), (9, 14), (5, 25)): d.polygon([(x, y), (x + 2, y - 4), (x + 4, y)], (92, 116, 70))
        for x in range(24, 52, 4): d.line([x, 33 - (x - 24) // 2, x + 2, 32 - (x - 24) // 2], ink)
        for x, y in ((54, 14), (37, 31), (29, 8)): d.ellipse([x - 4, y - 3, x + 4, y + 3], (208, 176, 122)); cross(d, x, y)
        for x, y in ((40, 14), (50, 26), (26, 24)): d.arc([x, y, x + 4, y + 3], 180, 360, sea2); d.arc([x + 4, y, x + 8, y + 3], 180, 360, sea2)
        rose(d, 54, 34)

    def isle(d, w, h, marks):
        to = lambda x, z, k=1.0: (w * .41 + (-5 + (x + 5) * k) * .47, h / 2 + (-2 + (z + 2) * k) * .43)
        d.polygon([to(*p, 1.22) for p in COAST], (142, 190, 192))
        d.polygon([to(*p) for p in COAST], sand, ink)
        d.polygon([to(*p, .76) for p in COAST], land)
        x, y = to(41, 31); d.ellipse([x - 4, y - 4, x + 4, y + 4], sand, ink)
        marks(d, to)

    def chart(d, w, h):
        for k in range(8, w, 12): d.line([k, 0, k, h], sea2)
        for k in range(6, h, 10): d.line([0, k, w, k], sea2)
        def marks(d, to):
            x, y = to(41, 31); d.rectangle([x - 1, y - 7, x + 1, y], (246, 238, 220), ink); d.point([(x, y - 6), (x, y - 3)], red)
            x, y = to(-4, 2); d.rectangle([x - 1, y - 1, x + 1, y + 1], red)
            for p in ((-20, 8), (8, 14), (-14, -16), (12, -20)): x, y = to(*p); d.rectangle([x, y, x + 1, y + 1], (150, 82, 60))
            rose(d, 57, 7)
        isle(d, w, h, marks)
        d.rectangle([0, 0, w - 1, h - 1], None, paper)

    def reefs(d, w, h):
        def marks(d, to):
            for x, y in ((6, 9), (8, 32), (39, 5), (53, 14), (36, 38), (56, 36), (47, 24)):
                d.line([x, y + 2, x, y - 2], (232, 112, 92)); d.point([(x - 1, y - 1), (x + 1, y - 2), (x - 2, y - 2), (x + 2, y)], (232, 112, 92)); d.point([(x + 3, y + 2)], (250, 214, 130))
        isle(d, w, h, marks)
        d.rectangle([0, 0, w - 1, h - 1], None, paper)

    def fishes(d, w, h):
        for k, (c, b) in enumerate((((198, 84, 66), (246, 206, 160)), ((82, 124, 156), (222, 230, 224)), ((214, 162, 74), (248, 226, 164)))):
            x, y = (17, 45, 17)[k], (10, 20, 31)[k]
            d.ellipse([x - 11, y - 5, x + 9, y + 5], c, ink); d.chord([x - 11, y - 5, x + 9, y + 5], 20, 160, b)
            d.polygon([(x + 8, y), (x + 14, y - 4), (x + 14, y + 4)], c, ink); d.polygon([(x - 4, y - 4), (x, y - 8), (x + 4, y - 4)], c, ink)
            d.rectangle([x - 8, y - 2, x - 7, y - 1], ink); d.line([x - 4, y - 2, x - 4, y + 2], ink)
            t = 36 if x < 30 else 6
            for j, n in ((-2, 14), (1, 18), (4, 10)):
                if x < 30 or j: d.line([t, y + j, t + n, y + j], (164, 124, 96))

    def plan(d, w, h):
        white, faint = (222, 234, 238), (104, 146, 178)
        for k in range(4, w, 8): d.line([k, 0, k, h], faint)
        for k in range(3, h, 8): d.line([0, k, w, k], faint)
        d.line([(8, 23), (12, 32), (30, 35), (48, 33), (57, 20), (33, 25), (8, 23)], white)
        d.line([31, 24, 31, 4], white); d.polygon([(33, 6), (33, 21), (47, 19)], None, white); d.polygon([(29, 8), (29, 21), (17, 21)], None, white)
        for x in (20, 30, 40): d.line([x, 25, x, 34], white)
        d.line([8, 38, 57, 38], white); d.point([(8, 37), (57, 37), (8, 39), (57, 39)], white)
        d.rectangle([0, 0, w - 1, h - 1], None, white)

    def letters(d, w, h):
        glyph = {"E": "11111000111010001111", "F": "11111000111010001000", "P": "11111001111110001000", "T": "11110110011001100110", "O": "01101001100110010110", "L": "10001000100010001111", "D": "11101001100110011110", "Z": "11110001011010001111"}
        y = 3
        for row, s in (("E", 4), ("FP", 3), ("TOZ", 2), ("LPED", 1)):
            step = 5 * s + 3
            x = (w - step * len(row) + 3 + s) // 2
            for ch in row:
                for i, bit in enumerate(glyph[ch]):
                    if bit == "1": d.rectangle([x + i % 4 * s, y + i // 4 * s, x + i % 4 * s + s - 1, y + i // 4 * s + s - 1], (54, 46, 58))
                x += step
            y += 5 * s + 2
        d.rectangle([0, 0, w - 1, h - 1], None, (206, 196, 176))

    def bloom(d, x, y, c, s=3):
        for a in range(5):
            i, j = x + s * np.cos(a * 1.257 - 1.57), y + s * np.sin(a * 1.257 - 1.57)
            d.ellipse([i - s * .62, j - s * .62, i + s * .62, j + s * .62], c)
        d.ellipse([x - 1, y - 1, x + 1, y + 1], (240, 190, 84))

    def hoop(d, w, h):
        green = (104, 140, 84)
        d.arc([9, 9, 34, 34], 0, 360, green)
        for a in range(10):
            x, y = 21.5 + 14.5 * np.cos(a * .628), 21.5 + 14.5 * np.sin(a * .628); d.ellipse([x - 1.6, y - 1.6, x + 1.6, y + 1.6], green)
        bloom(d, 21, 21, (204, 84, 74), 5)
        for x, y, c in ((21, 8, (92, 134, 172)), (34, 25, (228, 168, 78)), (11, 29, (92, 134, 172))): bloom(d, x, y, c, 2.4)

    def bear(d, w, h):
        d.ellipse([5, 9, 14, 17], (236, 196, 140)); d.rectangle([4, 6, 5, 7], ink); d.rectangle([13, 6, 14, 7], ink)
        d.rectangle([8, 10, 11, 11], ink); d.line([9, 12, 9, 13], ink); d.line([7, 14, 12, 14], ink)

    def cottage(d, w, h):
        d.rectangle([0, 22, w, h], (156, 178, 112)); d.rectangle([26, 17, w, 21], sea)
        d.rectangle([12, 13, 25, 23], (240, 206, 150), ink); d.polygon([(10, 13), (18, 5), (27, 13)], (198, 78, 66), ink); d.rectangle([17, 17, 20, 23], (112, 74, 58)); d.rectangle([22, 16, 23, 17], sea2)
        for x, y, c in ((4, 24, (204, 84, 74)), (8, 26, (228, 168, 78)), (30, 25, (204, 84, 74)), (35, 24, (246, 236, 214))): d.line([x, y, x, y + 3], (88, 120, 70)); d.rectangle([x - 1, y - 2, x + 1, y], c)
        d.polygon([(32, 16), (32, 9), (37, 16)], (250, 244, 230), ink); d.ellipse([2, 2, 6, 6], (240, 190, 84))
        for x in range(0, w, 2): d.point([(x, 0), (x, h - 1)], red)

    put(0, 0, 64, 42, paper, world); put(64, 0, 64, 42, paper, wreck); put(0, 42, 64, 42, sea, chart); put(64, 42, 64, 42, sea, reefs)
    put(0, 84, 64, 42, (242, 230, 200), fishes); put(64, 84, 64, 42, (68, 112, 152), plan, .4); put(0, 126, 44, 64, (244, 238, 222), letters, .25)
    put(44, 126, 44, 44, (244, 234, 212), hoop, .3); put(88, 126, 20, 20, (190, 134, 82), bear, .3); put(88, 148, 40, 30, (226, 232, 220), cottage, .3)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"{OUT}/cartazes.png")


FULL = [reboco, tijolo, lajota, xadrez, taco, terracota, azulejo, papel_flor, papel_listra, terra, sal, palhinha]
ROWS = [madeiras, pintadas, tecidos, metais, telhas]

# ------------------------------------------------------------------ armarinho: 16 quadros de 32 pixels (houses/oficina.py)
def armarinho():
    """0 a 3, 8 e 9: panos enrolados (x ao longo do rolo, y em volta, emenda); 4 a 7, 10 e 11: a ponta do rolo de cada um;
    12: linha de carretel, 4 cores; 13: almofada de alfinetes vista de cima; 14: porta do fogao; 15: madeira torneada, de cima."""
    r = dice("armarinho")
    y, x = np.mgrid[0:32, 0:32]
    dx, dy = x - 15.5, y - 15.5
    R, A = np.hypot(dx, dy), np.arctan2(dy, dx)
    out = np.zeros((128, 128, 3))
    tone = lambda c, a=.45: rich(c, brush(r, 32, 32, 4, 4, a))
    red, blue, ochre, green, plum, cream = (190, 70, 60), (84, 126, 160), (218, 160, 78), (110, 144, 96), (122, 66, 92), (242, 230, 204)

    def put(k, img): out[k // 4 * 32:k // 4 * 32 + 32, k % 4 * 32:k % 4 * 32 + 32] = img

    def bands(base, ink, *at):
        img = tone(base)
        for a, b in at: img[:, a:b] = tone(ink)[:, a:b]
        return img
    put(0, bands(red, cream, (3, 6), (8, 9), (23, 24), (26, 29)))
    put(1, bands(cream, blue, (3, 8), (10, 11), (21, 22), (24, 29)))
    u, v = x % 16, y % 16
    dots = ((u // 2 == 1) & (v // 2 == 1)) | ((u // 2 == 5) & (v // 2 == 5))
    put(2, np.where(dots[..., None], tone(cream), tone(ochre)))
    a, b = (x % 16 < 6), (y % 16 < 6)
    img = np.where((a & b)[..., None], tone((74, 108, 70)), np.where((a | b)[..., None], tone(green), tone((216, 218, 180))))
    put(3, img)
    put(8, np.where(((np.abs(u - 4) + np.abs(v - 4) < 2.5) | (np.abs(u - 12) + np.abs(v - 12) < 2.5))[..., None], tone((228, 178, 104)), tone(plum)))
    img = tone(cream)
    for i, j, c in ((4, 4, (214, 104, 88)), (12, 12, blue)):
        d = np.abs(u - i) + np.abs(v - j)
        img[(d < 2.5)] = c; img[(u == i) & (v == j)] = (240, 196, 96)
        img[(u == i + 3) & (np.abs(v - j - 2) < 1.5)] = green
    put(9, img)
    # pontas: voltas do pano, claras, com a sombra entre elas
    for k, c in ((4, red), (5, blue), (6, ochre), (7, green), (10, plum), (11, (206, 180, 148))):
        turn = (R + A / (2 * np.pi) * 4.6) % 4.6
        lit = np.array(c) * .45 + np.array(cream) * .55
        img = np.where((turn < 1.7)[..., None], np.array(c, float) * .80, tone(lit, .3))
        img[R > 13.6] = tone(c)[R > 13.6]
        put(k, img)
    # linha enrolada: 16 x 16 por cor, voltas de 2 pixels um pouco tortas, com um brilho no meio
    img = np.zeros((32, 32, 3))
    u, v = np.meshgrid(np.arange(16), np.arange(16))
    for j, c in enumerate((red, ochre, green, blue)):
        w = np.array([1.16, 1.0, .74])[(v + u // 6) % 3]
        w = w * np.where((u % 8 > 1) & (u % 8 < 5), 1.08, .96)
        img[j // 2 * 16:j // 2 * 16 + 16, j % 2 * 16:j % 2 * 16 + 16] = rich(c, w)
    put(12, img)
    # almofada: tomate de gomos com a folhinha no meio
    img = tone((200, 70, 58))
    img[np.abs(np.sin(A * 3)) < .16] = (146, 44, 46)
    img[(R > 6) & (R < 10) & (np.abs((A + 2.2 + np.pi) % (2 * np.pi) - np.pi) < .3)] = (232, 122, 100)
    img[R < 2.4 + 3.6 * np.abs(np.cos(A * 2.5))] = (96, 134, 80)
    img[R < 1.6] = (68, 98, 62)
    put(13, img)
    # porta de ferro: moldura, tres fendas acesas, dobradicas e macaneta de latao
    iron, brass, lit = (112, 108, 122), (224, 172, 82), (255, 226, 146)
    img = tone(iron, .5)
    img[:2] = (160, 158, 170); img[:, :2] = (142, 140, 154); img[-2:] = (62, 56, 70); img[:, -2:] = (74, 68, 82)
    img[4, 4:28] = img[4:28, 4] = (78, 72, 86); img[27, 4:28] = img[4:28, 27] = (150, 148, 160)
    for j in (8, 14, 20):
        img[j - 1, 7:22] = (58, 50, 62)
        img[j:j + 4, 7:22] = (236, 120, 44); img[j + 1:j + 3, 8:21] = (252, 176, 70); img[j + 1:j + 3, 11:18] = (255, 222, 130)
        img[j:j + 4, [6, 22]] = (58, 50, 62); img[j + 4, 7:22] = (150, 148, 160)
    for j in (5, 23): img[j:j + 4, 0:5] = brass; img[j, 0:5] = lit; img[j + 3, 0:5] = (156, 104, 50)
    img[13:19, 24:28] = brass; img[13, 24:28] = lit; img[14:16, 25] = lit; img[18, 24:28] = (156, 104, 50); img[19, 24:28] = (58, 50, 62)
    put(14, img)
    img = tone((176, 116, 70), .5)
    img[(R > 6.5) & (R < 8)] = (138, 86, 54); img[R > 13.5] = (138, 86, 54); img[R < 2.6] = (84, 50, 40)
    put(15, img)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(f"{OUT}/armarinho.png")


# ------------------------------------------------------------------ fogao e ferraria: cada peca com o seu pedaco (houses/ironwork.py)
class Sheet:
    """Folha de 128 x 128 em que cada pedaco e pintado no lugar dele."""
    def __init__(self, name):
        self.name, self.r, self.a = name, dice(name), np.zeros((128, 128, 3))

    def tone(self, x, y, w, h, c, amp=.45, grain=4):
        self.a[y:y + h, x:x + w] = rich(c, brush(self.r, h, w, max(2, h // 8 + 1), max(2, w // 8 + 1), amp))
        return self.a[y:y + h, x:x + w]

    def bevel(self, p, lit=1.28, dark=.66, n=1):
        for i in range(n):
            p[i] *= lit; p[-1 - i] *= dark; p[1:-1, i] *= (1 + lit) / 2; p[1:-1, -1 - i] *= (1 + dark) / 2

    def scratches(self, p, n, lit=1.16, long=(3, 9)):
        h, w = p.shape[:2]
        for _ in range(n):
            i, j, k = self.r.integers(0, w), self.r.integers(1, h - 1), self.r.integers(*long)
            p[j, i:i + k] *= lit

    def save(self): Image.fromarray(np.clip(self.a, 0, 255).astype(np.uint8)).save(f"{OUT}/{self.name}.png")


BRASS_, STEEL_, CAST = (222, 168, 80), (152, 156, 168), (84, 78, 90)


def fogao():
    s = Sheet("fogao")
    p = s.tone(0, 0, 44, 34, (150, 148, 160), .3); s.bevel(p, 1.25, .62)               # porta: ferro liso com moldura clara
    p[3:31, 3:41] = rich((98, 92, 106), brush(s.r, 28, 38, 5, 6, .4))
    s.tone(64, 0, 56, 44, CAST, .5)                                                    # caixa: ferro liso, so com as manchas
    p = s.tone(0, 44, 64, 56, (142, 144, 156), .4); s.bevel(p, 1.22, .74, 2)          # chapa lisa
    s.scratches(p, 26, 1.10)
    p = s.tone(98, 44, 30, 32, (88, 84, 98), .35); p[:, 5:9] *= 1.30; p[:, 9:11] *= 1.12; p[:, 20:28] *= .84; p[0] *= .7
    p = s.tone(98, 76, 30, 6, (160, 160, 172), .3); s.bevel(p, 1.25, .62)
    # chaleira: esmalte azul-petroleo com faixa creme de florzinhas, fuligem no pe
    p = s.tone(0, 100, 64, 28, (52, 122, 134), .3)
    p[2:5, 4:60:1] *= 1.12
    for i in (6, 7, 8, 38, 39, 40): p[5:11, i] = (150, 208, 208)
    p[13:20] = rich((240, 230, 204), brush(s.r, 7, 64, 2, 8, .25)); p[12] = p[20] = (36, 80, 94)
    for i in range(4, 64, 8):
        p[15:18, i] = p[16, i - 1:i + 2] = (204, 88, 72); p[16, i] = (246, 200, 98); p[18, i + 2:i + 4] = (98, 140, 92)
    p[24] *= .8; p[25:] = rich((62, 60, 72), brush(s.r, 3, 64, 2, 8, .5))
    p = s.tone(64, 100, 16, 16, (52, 122, 134), .3); p[:, 5:8] *= 1.35; p[0:2] = (36, 80, 94)
    p = s.tone(80, 100, 16, 8, (164, 104, 62), .4); p[2] *= 1.25; p[6:] *= .78
    p = s.tone(100, 84, 16, 16, (94, 88, 102), .35); p[:, 4:7] *= 1.28; p[:, 12:] *= .8
    p = s.tone(64, 70, 28, 28, (52, 122, 134), .25)
    y, x = np.mgrid[0:28, 0:28]; d = np.hypot(x - 13.5, y - 13.5)
    p[(d > 11.4)] = (36, 80, 94); p[(d > 8.6) & (d < 10)] *= 1.30; p[(d < 5)] *= .82
    s.save()


def pelucia():
    """Ursinhos: uma fileira de 32 pixels para cada: barriga, pelo, focinho e quatro pedacos de 16 (pano claro, um vazio, olho e nariz)."""
    s = Sheet("pelucia")
    y, x = np.mgrid[0:32, 0:32]
    dx = np.abs(x - 15.5)

    def plush(X, Y, w, h, c):
        """Pelucia: gominhos baixos, com luz de um lado e sombra do outro."""
        p = s.tone(X, Y, w, h, c, .16)
        b = s.r.random((h + 1, w + 1)); b = (b[:-1, :-1] + b[1:, :-1] + b[:-1, 1:] + b[1:, 1:]) / 4
        p *= (1 + .22 * (b - np.roll(b, 1, (0, 1))))[..., None]
        return p
    for k, (fur, soft) in enumerate((((226, 154, 120), (250, 214, 164)), ((166, 108, 70), (238, 206, 156)), ((236, 222, 198), (252, 240, 218)))):
        Y, seam = 32 * k, np.array(fur) * .70
        p = plush(0, Y, 32, 32, fur)                                           # corpo: a barriga clara, com a costura em volta
        top, low = 4, 26
        half = np.interp(y, (4, 9, 18, 23, 26), (5.0, 6.6, 9.4, 8.6, 5.0))
        panel = (y >= top) & (y <= low) & (dx <= half)
        rim = (y >= top - 1) & (y <= low + 1) & (dx <= half + 1.0) & ~panel
        light = plush(32, Y, 32, 32, soft).copy()
        p[panel] = light[panel]; p[rim] = seam
        p[28:, 15:17] = seam
        plush(32, Y, 32, 32, fur)
        q = plush(64, Y, 32, 32, fur)                                          # focinho: a boca em ^ e a costura do nariz
        for j, i in ((12, 15), (13, 15), (14, 15), (15, 14), (16, 13), (17, 12), (17, 11)): q[j, i] = q[j, 31 - i] = np.array(fur) * .52
        plush(96, Y, 16, 16, soft)
        e = s.tone(96, Y + 16, 16, 16, (40, 32, 42), .2); e[3:6, 4:7] = (222, 216, 226)
        e = s.tone(112, Y + 16, 16, 16, (40, 32, 42), .2); e[2:4, 4:10] = (124, 112, 128)
    s.save()


def sucata():
    """Madeira do mar, caixas, corda e ferro do gancho (tools/houses/salvage.py)."""
    s = Sheet("sucata")
    def wood(x, y, w, h, c, amp=.30):
        p = s.tone(x, y, w, h, c, amp)
        for _ in range(3):                                                    # veio largo e macio
            j, i, k = s.r.integers(2, h - 4), s.r.integers(0, w // 2), s.r.integers(w // 4, w // 2)
            p[j:j + 2, i:i + k] *= s.r.uniform(.91, .95)
        p[:2] *= 1.12; p[-2:] *= .84
    wood(0, 0, 64, 16, (186, 146, 104)); wood(0, 16, 64, 16, (150, 108, 74)); wood(0, 32, 64, 16, (124, 96, 78))
    s.tone(0, 48, 64, 24, (112, 78, 58), .55)
    wood(64, 24, 64, 16, (222, 178, 116)); wood(64, 40, 64, 16, (204, 154, 96)); wood(64, 56, 64, 16, (86, 142, 164), .4); wood(64, 72, 64, 16, (196, 70, 56), .4)
    y, x = np.mgrid[0:24, 0:24]                                                # topo da tora
    R = np.hypot(x - 11.5, y - 11.5)
    ends = np.where((R > 9.6)[..., None], (112, 78, 58), np.where(((R // 2.4) % 2 == 0)[..., None], (226, 184, 126), (204, 156, 102)))
    s.a[0:24, 64:88] = ends * brush(s.r, 24, 24, 3, 3, .25)[..., None]
    s.tone(88, 0, 40, 12, (232, 194, 138), .3); s.tone(88, 12, 16, 12, (54, 38, 38), .3)
    y, x = np.mgrid[0:12, 0:64]                                                # corda torcida
    s.a[72:84, 0:64] = np.array((222, 190, 132)) * np.where((x + y) % 8 < 3, .78, 1.0)[..., None] * brush(s.r, 12, 64, 2, 8, .2)[..., None]
    p = s.tone(0, 84, 64, 12, (112, 114, 130), .35); p[2:4] *= 1.32; p[9:] *= .8
    p = s.tone(0, 96, 64, 12, (128, 96, 88), .5); p[2:4] *= 1.25; p[9:] *= .8
    wood(0, 108, 64, 16, (178, 120, 70))
    s.save()


def vara():
    """As partes da vara de pesca (tools/houses/rod.py): madeiras, bambu, cabo, metais, esmalte e as tres linhas enroladas."""
    s = Sheet("vara")
    def wood(x, y, w, h, c, amp=.30):
        p = s.tone(x, y, w, h, c, amp)
        for _ in range(3):
            j, i, k = s.r.integers(3, h - 5), s.r.integers(0, w // 2), s.r.integers(w // 4, w // 2)
            p[j:j + 2, i:i + k] *= s.r.uniform(.89, .94)
        p[:2] *= 1.13; p[-2:] *= .82
    wood(0, 0, 64, 16, (164, 112, 70)); wood(0, 16, 64, 16, (138, 50, 40)); wood(0, 32, 64, 16, (226, 186, 104)); s.tone(0, 48, 64, 8, (170, 122, 62), .3)
    s.tone(0, 56, 64, 12, (214, 162, 108), .7); s.tone(0, 68, 64, 12, (206, 184, 150), .35); s.tone(0, 80, 64, 12, (62, 62, 84), .4)
    for y, c in ((92, (112, 116, 134)), (104, (218, 164, 74))):                # metal: brilho largo e a sombra embaixo
        p = s.tone(0, y, 64, 12, c, .3); p[2:5] *= 1.30; p[-3:] *= .76
    s.tone(0, 116, 64, 12, (44, 40, 56), .3)
    for y, c in ((0, (204, 72, 56)), (16, (58, 122, 152))):
        p = s.tone(64, y, 64, 16, c, .3); p[3:6] *= 1.16; p[-3:] *= .80
    for y, c in ((32, (238, 226, 198)), (44, (92, 158, 104)), (56, (246, 194, 74))):      # voltas de linha, grossas
        p = s.tone(64, y, 64, 12, c, .2); p[:, np.arange(64) % 6 >= 4] *= .80
    wood(64, 68, 64, 16, (222, 178, 120))
    s.save()


def fundo():
    """O fundo do mar (tools/houses/wreck.py): madeira afogada, limo, ferrugem, pedra, corais e algas."""
    s = Sheet("fundo")
    def wood(y, c):
        p = s.tone(0, y, 64, 16, c, .45)
        for _ in range(3):
            j, i, k = s.r.integers(3, 11), s.r.integers(0, 32), s.r.integers(16, 32)
            p[j:j + 2, i:i + k] *= s.r.uniform(.84, .92)
        p[:2] *= 1.14; p[-2:] *= .78
    wood(0, (150, 122, 96)); wood(16, (124, 100, 86)); wood(32, (84, 66, 66)); wood(48, (112, 128, 84))
    s.tone(0, 64, 64, 16, (52, 44, 52), .3); s.tone(0, 80, 64, 16, (150, 88, 62), .7)
    s.tone(0, 96, 64, 32, (118, 122, 134), .7); s.tone(64, 96, 64, 32, (132, 120, 122), .7)
    light = np.interp(np.arange(32), [0, 8, 31], [1.26, 1.06, .74])[:, None, None]      # as pontas mais claras
    for x, y, c in ((64, 0, (232, 104, 128)), (96, 0, (242, 142, 70)), (64, 32, (150, 106, 190)), (96, 32, (240, 208, 150)), (64, 64, (96, 142, 62)), (96, 64, (70, 128, 86))):
        p = s.tone(x, y, 32, 32, c, .45); p *= light
    s.save()


def bau():
    """O bau do jogador (tools/houses/trunk.py): madeira laranja, ferro azulado com brilho largo e o fecho."""
    s = Sheet("bau")
    def wood(x, y, w, h, c, amp=.30):
        p = s.tone(x, y, w, h, c, amp)
        for _ in range(3):
            j, i, k = s.r.integers(3, h - 5), s.r.integers(0, w // 2), s.r.integers(w // 4, w // 2)
            p[j:j + 2, i:i + k] *= s.r.uniform(.89, .94)
        p[:2] *= 1.13; p[-2:] *= .80
    wood(0, 0, 64, 16, (206, 112, 48)); wood(0, 16, 64, 16, (184, 92, 42)); wood(0, 32, 64, 16, (224, 134, 62)); wood(0, 48, 64, 16, (206, 114, 50))
    wood(0, 64, 64, 16, (122, 48, 34)); s.tone(0, 80, 64, 16, (74, 38, 34), .35)
    wood(64, 48, 64, 16, (222, 176, 112)); wood(64, 64, 64, 16, (204, 152, 92))
    across = np.interp(np.arange(16), [0, 2, 5, 10, 13, 15], [.70, .95, 1.25, 1.25, .95, .70])[:, None, None]      # cinta: mais clara no meio
    for y, low, high in ((0, (40, 84, 98), (52, 98, 112)), (16, (44, 88, 102), (190, 212, 222))):
        k = np.interp(np.arange(64), [0, 26, 40, 52, 63], [0, .10, 1, .35, 0])[None, :, None]      # o brilho na curva da frente
        s.a[y:y + 16, 64:128] = (np.array(low) * (1 - k) + np.array(high) * k) * across ** (1 - .6 * k) * brush(s.r, 16, 64, 5, 12, .25)[..., None]
    p = s.tone(64, 32, 32, 16, (146, 162, 172), .3); p[:3] *= 1.22; p[-3:] *= .76
    s.tone(96, 32, 16, 16, (66, 30, 34), .3)
    s.save()


def ferraria():
    s = Sheet("ferraria")
    p = s.tone(0, 0, 64, 16, (104, 102, 116), .45); p[0:2] = (206, 210, 218); p[2] = (164, 166, 178); p[13:] *= .72; s.scratches(p[3:13], 9, 1.18)     # lado da bigorna
    p = s.tone(0, 16, 32, 24, (76, 72, 86), .55); p[0] *= 1.45; p[1] *= 1.2; p[-3:] *= .8                       # pe e cintura
    p = s.tone(0, 40, 64, 18, (186, 190, 200), .28); s.bevel(p, 1.18, .72); s.scratches(p, 22, 1.12); s.scratches(p, 10, .88)       # mesa polida, com os dois furos
    p[6:10, 7:11] = (48, 44, 54); p[10, 7:11] = (222, 224, 230)
    p[7:10, 16:19] = (48, 44, 54); p[10, 16:19] = (222, 224, 230)
    p = s.tone(32, 16, 32, 16, (78, 74, 88), .5); p[2:4] *= 1.25; p[-2:] *= .74                                   # ferro escuro
    p = s.tone(64, 0, 64, 32, (72, 74, 90), .5)                                                                       # ancora: ferro com ferrugem nas manchas
    b = brush(s.r, 32, 64, 5, 9, 1.0)
    p[b > 1.12] = rich((150, 88, 58), brush(s.r, 32, 64, 6, 12, .5))[b > 1.12]; p[(b > 1.06) & (b <= 1.12)] = (104, 70, 66)
    p[:, 2:62:9] *= 1.10
    # rebolo de lado: pedra em aneis gastos, com a cunha no eixo
    y, x = np.mgrid[0:48, 0:48]; dx, dy = x - 23.5, y - 23.5
    R, A = np.hypot(dx, dy), np.arctan2(dy, dx)
    p = s.tone(64, 32, 48, 48, (184, 170, 150), .35)
    p[R > 20.5] *= 1.14; p[(R > 18.6) & (R <= 20.5)] *= .80; p[(R > 11) & (R < 12.2)] *= .86
    for _ in range(46):
        i, j = s.r.integers(3, 45, 2)
        if 8 < np.hypot(i - 23.5, j - 23.5) < 20: p[j:j + 2, i:i + 2] *= s.r.choice([.84, 1.12])
    p[R < 6.8] = (92, 88, 102); p[(R < 6.8) & (R > 5.6)] = (140, 138, 152); p[(np.abs(dx) < 2.6) & (np.abs(dy) < 2.6)] = (52, 46, 56)
    p = s.tone(0, 60, 64, 12, (184, 170, 150), .35); p[4:8] *= 1.16; p[3] *= .84; p[8] *= .84                    # e a beirada
    for _ in range(26): i, j = s.r.integers(0, 62), s.r.integers(0, 11); p[j:j + 2, i:i + 2] *= s.r.choice([.86, 1.12])
    p = s.tone(0, 76, 24, 20, (178, 182, 192), .2)                                                                    # mordente recartilhado
    y, x = np.mgrid[0:20, 0:24]; p[((x + y) % 6 < 1) | ((x - y) % 6 < 1)] *= .74; s.bevel(p, 1.2, .74)
    p = s.tone(96, 96, 32, 32, (62, 112, 92), .4); s.bevel(p, 1.5, .62, 2)                                          # tinta verde, gasta nas quinas
    for i, j, w, h in ((0, 0, 7, 2), (0, 2, 2, 5), (25, 0, 7, 2), (12, 30, 8, 2), (30, 20, 2, 6)): p[j:j + h, i:i + w] = (160, 160, 170)
    p = s.tone(0, 96, 32, 16, (168, 172, 184), .3); p[3:6] *= 1.20; p[-3:] *= .72; s.scratches(p, 6, 1.12)       # aco
    p = s.tone(32, 96, 32, 16, (92, 96, 114), .3); p[3:6] *= 1.42; p[-4:] *= .70
    p = s.tone(64, 80, 32, 16, BRASS_, .3); p[3:6] = (250, 214, 130); p[-4:] *= .72
    p = s.tone(96, 80, 32, 16, (156, 100, 62), .5); p[4:6] *= 1.18; p[-4:] *= .78; s.scratches(p, 8, .82, (5, 14))
    s.save()


if __name__ == "__main__":
    for f in FULL + ROWS + [vitral]:
        save(f.__name__, f(dice(f.__name__)))
    for k, f in COLCHAS.items():
        r = dice("colcha_" + k)
        save("colcha_" + k, stitch(f(r), r))
    comidas()
    objetos()
    armarinho()
    fogao()
    ferraria()
    pelucia()
    sucata()
    vara()
    fundo()
    bau()
    cartazes()
    print("ok")
