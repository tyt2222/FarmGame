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


FULL = [reboco, tijolo, lajota, xadrez, taco, terracota, azulejo, papel_flor, papel_listra, terra, sal, palhinha]
ROWS = [madeiras, tecidos, metais, telhas]

if __name__ == "__main__":
    for f in FULL + ROWS + [vitral]:
        save(f.__name__, f(dice(f.__name__)))
    print("ok")
