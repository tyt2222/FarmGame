"""Superficies das construcoes, alem de driftwood, props e stone (make_textures.py). Lista e uso: docs/texturas.md
Uso: python tools/make_surfaces.py

Mesma receita das outras: manchas largas em poucos tons, sombra puxando para o vinho e luz para o mel, nada de risco fino.
Pintadas em 64 x 64 e dobradas para 128 (as construcoes juntam 2 x 2 pixels). 128 px = 1,536 m.
Cada uma tem o proprio sorteio: mexer numa nao muda as outras.
"""
import os, zlib
import numpy as np
from PIL import Image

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


FULL = [reboco, tijolo, lajota, xadrez, taco, terracota, azulejo, papel_flor, papel_listra, terra, sal, palhinha]
ROWS = [madeiras, tecidos, metais, telhas]

if __name__ == "__main__":
    for f in FULL + ROWS + [vitral]:
        save(f.__name__, f(dice(f.__name__)))
    for k, f in COLCHAS.items():
        r = dice("colcha_" + k)
        save("colcha_" + k, stitch(f(r), r))
    comidas()
    print("ok")
