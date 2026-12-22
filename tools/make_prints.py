"""Estampas compradas do Ben (refit.gd). Uso: python tools/make_prints.py

estampa_<nome>.png: adesivo do casco, com fundo transparente. Vai da proa (esquerda) ate o meio da popa pelo contorno do costado, 80 px por
metro; o alto da imagem fica em TOP m (hull.gdshader). No meio do barco so aparecem as linhas 38 a 108, e no portalo so da 77 para baixo.
papel_<nome>.png: papel de parede que se repete a cada 1,2 m (wallpaper.gdshader).
Tudo e desenhado grande e reduzido para poucas cores chapadas, sem risco fino.
"""
import math, os
import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "textures")
BIG = 6
WIDE, HIGH, TILE = 640, 112, 96


class Art:
    def __init__(self, w, h, back=None, wrap=False):
        self.w, self.h, self.back, self.wrap, self.colors = w, h, back, wrap, []
        self.img = Image.new("RGBA", (w * BIG, h * BIG), (*back, 255) if back else (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        if back: self.colors.append(back)

    def poly(self, pts, c):
        if c not in self.colors: self.colors.append(c)
        for ox in ((-self.w, 0, self.w) if self.wrap else (0,)):
            for oy in ((-self.h, 0, self.h) if self.wrap else (0,)):
                self.d.polygon([((x + ox) * BIG, (y + oy) * BIG) for x, y in pts], (*c, 255))

    def oval(self, x, y, rx, ry, c, turn=0.0, a=0.0, b=360.0):
        pts = []
        for k in range(49):
            t = math.radians(a + (b - a) * k / 48)
            u, v = rx * math.cos(t), ry * math.sin(t)
            pts.append((x + u * math.cos(turn) - v * math.sin(turn), y + u * math.sin(turn) + v * math.cos(turn)))
        self.poly(pts, c)

    def line(self, pts, wide, c):
        """Traco com a largura mudando: wide pode ser uma lista."""
        ws = wide if isinstance(wide, (list, tuple)) else [wide] * len(pts)
        for (p, a), (q, b) in zip(zip(pts, ws), zip(pts[1:], ws[1:])):
            n = max(2, int(math.dist(p, q)))
            for k in range(n + 1):
                f = k / n
                self.oval(p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f, (a + (b - a) * f) / 2, (a + (b - a) * f) / 2, c)

    def save(self, name):
        a = np.asarray(self.img.resize((self.w, self.h), Image.BOX)).astype(float)
        alpha = a[..., 3:] / 255
        rgb = a[..., :3]
        if not self.back:      # a media da beirada pesa so a parte pintada
            big = np.asarray(self.img).astype(float)
            pre = (big[..., :3] * (big[..., 3:] / 255)).reshape(self.h, BIG, self.w, BIG, 3).mean((1, 3))
            rgb = pre / np.maximum(alpha, 1e-3)
        pal = np.array(self.colors, float)
        near = ((rgb[..., None, :] - pal) ** 2).sum(-1).argmin(-1)
        out = np.dstack([pal[near], np.where(alpha > .5, 255, 0)]).astype(np.uint8)
        Image.fromarray(out if not self.back else out[..., :3]).save(f"{OUT}/{name}.png")


def turned(pts, x, y, a, k=1.0):
    return [(x + k * (u * math.cos(a) - v * math.sin(a)), y + k * (u * math.sin(a) + v * math.cos(a))) for u, v in pts]


def star4(g, x, y, long, tall, c, a=0.0, front=None):
    """Estrela de quatro pontas com os lados para dentro; front: a ponta da esquerda pode ser mais comprida."""
    tips = [(-(front or long), 0), (0, -tall), (long, 0), (0, tall)]
    pts = []
    for (ax, ay), (bx, by) in zip(tips, tips[1:] + tips[:1]):
        cx, cy = (ax + bx) * .17, (ay + by) * .17
        for k in range(12):
            t = k / 12
            pts.append(((1 - t) ** 2 * ax + 2 * t * (1 - t) * cx + t * t * bx, (1 - t) ** 2 * ay + 2 * t * (1 - t) * cy + t * t * by))
    g.poly(turned(pts, x, y, a), c)


def star5(g, x, y, r, c, a=0.0, fat=.5):
    g.poly([(x + (r if k % 2 == 0 else r * fat) * math.sin(a + k * math.pi / 5), y - (r if k % 2 == 0 else r * fat) * math.cos(a + k * math.pi / 5)) for k in range(10)], c)


def heart(g, x, y, r, c, a=0.0):
    pts = [(16 * math.sin(t) ** 3 / 16, -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16) for t in (2 * math.pi * k / 40 for k in range(40))]
    g.poly(turned(pts, x, y, a, r), c)


def moon(g, x, y, r, c, a=0.0):
    outer = [(math.cos(t), math.sin(t)) for t in (math.radians(50 + 260 * k / 30) for k in range(31))]
    inner = [(.36 + .82 * math.cos(t), .82 * math.sin(t)) for t in (math.radians(291 - 222 * k / 30) for k in range(31))]
    g.poly(turned(outer + inner, x, y, a, r), c)


def bow(g, x, y, r, c, dark, a=0.0):
    for s in (-1, 1):
        g.poly(turned([(0, 0), (s * .35, -.45), (s * 1.0, -.7), (s * 1.12, 0), (s * 1.0, .62), (s * .35, .4)], x, y, a, r), c)
        g.poly(turned([(0, 0), (s * .62, -.22), (s * .62, .20)], x, y, a, r), dark)
    g.oval(x, y, r * .27, r * .31, c)


def curve(x0, x1, f, n=60): return [(x0 + (x1 - x0) * k / n, f(k / n)) for k in range(n + 1)]


def wand(g, x, y, k, a, stick, gold, gem):
    g.line(turned([(0, 0), (0, 16)], x, y, a, k), 2.6 * k, stick)
    star5(g, x, y, 6.6 * k, gold, a)
    g.oval(x, y, 2.0 * k, 2.0 * k, gem)


# ------------------------------------------------------------------ casco
def rali():
    g = Art(WIDE, HIGH)
    y, w = (247, 217, 38), (250, 244, 226)
    for r, wide in ((62, 13), (44, 4)):        # os dois arcos atras da estrela grande
        pts = [(168 + r * 1.25 * math.cos(t), 92 + r * math.sin(t)) for t in (math.radians(176 + 92 * k / 40) for k in range(41))]
        g.line(pts, [wide * (.25 + .75 * math.sin(math.pi * min(1, .15 + k / 44))) for k in range(41)], y)
    star4(g, 218, 71, 88, 37, y, -.05, 100)
    for x, yy, k in ((330, 57, 24), (368, 88, 25), (300, 97, 16), (404, 61, 21), (440, 92, 19)): star4(g, x, yy, k, k * .74, y, -.08)
    g.line([(330, 108), (470, 104), (600, 96), (640, 95)], [3, 6, 5, 5], y)
    star4(g, 572, 72, 17, 14, y); star4(g, 604, 62, 11, 9, w)
    return g


def magica():
    g = Art(WIDE, HIGH)
    white, gold, lilac, rose, ink = (255, 247, 240), (250, 206, 84), (172, 138, 222), (240, 92, 142), (104, 48, 92)
    skin, blush, hair, hair2, eye = (255, 222, 200), (250, 164, 160), (255, 176, 92), (232, 132, 66), (74, 120, 206)
    # fita que atravessa o barco
    a = lambda t: 84 - 20 * math.sin(t * 7.2)
    g.line(curve(20, 640, a, 140), [15 + 5 * math.sin(k * .21) for k in range(141)], lilac)
    g.line(curve(20, 640, lambda t: a(t) - 3, 140), 5, white)
    for x, y, r, c in ((66, 48, 13, white), (112, 78, 9, rose), (322, 60, 14, white), (353, 92, 9, rose), (470, 98, 8, white), (556, 66, 13, white), (600, 92, 8, rose)):
        heart(g, x, y, r, c, -.12)
        if r > 12: heart(g, x, y, r * .55, rose, -.12)
    for x, y, r in ((92, 34, 8), (140, 50, 6), (294, 92, 8), (384, 60, 8), (418, 98, 6), (520, 92, 8), (584, 46, 7), (40, 82, 7)): star4(g, x, y, r, r * 1.2, gold)
    # a menina: marias-chiquinhas, laco, tiara e a varinha
    x, y = 214, 66
    for s in (-1, 1):
        tail = [(x + s * 17, y - 12), (x + s * 33, y - 14), (x + s * 43, y + 4), (x + s * 38, y + 22), (x + s * 48, y + 36)]
        g.line(tail, [15, 21, 20, 14, 4], ink)
        g.line(tail, [11, 17, 16, 10, 2], hair)
        g.line([(x + s * 34, y - 6), (x + s * 38, y + 6), (x + s * 35, y + 18)], [2, 4, 2], hair2)
    g.poly([(x - 9, y + 16), (x + 9, y + 16), (x + 22, y + 46), (x - 22, y + 46)], ink)       # vestido de gola larga
    g.poly([(x - 8, y + 17), (x + 8, y + 17), (x + 19, y + 46), (x - 19, y + 46)], white)
    g.poly([(x - 16, y + 36), (x + 16, y + 36), (x + 21, y + 46), (x - 21, y + 46)], lilac)
    g.oval(x, y, 23.5, 22, ink)
    g.oval(x, y, 21.5, 20, hair)
    g.oval(x, y + 5, 17, 14.5, skin)
    g.poly([(x - 19, y + 3), (x - 17, y - 11), (x, y - 17), (x + 17, y - 11), (x + 19, y + 3), (x + 12, y - 4), (x + 7, y + 1), (x + 1, y - 5), (x - 6, y + 1), (x - 12, y - 4)], hair)
    for s in (-1, 1):
        g.oval(x + s * 8, y + 6.5, 4.4, 5.8, ink); g.oval(x + s * 8, y + 7.6, 3.1, 4.2, eye)
        g.oval(x + s * 8 - 1.3, y + 4.6, 1.7, 1.9, white)
        g.oval(x + s * 12.5, y + 13.2, 2.8, 1.6, blush)
        bow(g, x + s * 20, y - 14, 8, rose, ink)
    g.oval(x, y + 14, 2.6, 2.0, ink, 0, 0, 180)
    star5(g, x, y - 12, 5.5, gold)
    bow(g, x, y + 23, 9, rose, ink); g.oval(x, y + 23, 2.6, 2.6, gold)
    g.line([(x + 11, y + 26), (x + 26, y + 29), (x + 39, y + 16)], [8, 8, 7], ink)
    g.line([(x + 11, y + 26), (x + 26, y + 29), (x + 39, y + 16)], [5, 5, 5], skin)
    g.oval(x + 40, y + 15, 4.6, 4.6, white)
    wand(g, x + 49, y - 12, 1.75, .30, white, gold, rose)
    moon(g, 438, 66, 17, gold, .5); star5(g, 450, 62, 6, white)
    return g


def chamas():
    g = Art(WIDE, HIGH)
    tongues = ((26, 190, 30, 34, .0), (46, 318, 50, 32, 1.4), (64, 452, 68, 34, 2.6), (84, 580, 90, 32, 4.0), (100, 330, 104, 30, 5.2))     # de onde sai, ponta, largura e fase
    for c, k, thick in (((214, 62, 34), 1.0, 1.0), ((244, 140, 40), .80, .72), ((252, 214, 92), .56, .44)):
        for y0, tip, y1, wide, phase in tongues:
            size = tip * k
            pts = curve(-20, size, lambda t: y0 + (y1 - y0) * t + 8 * t * math.sin(t * 7 + phase))
            g.line(pts, [max(1.0, wide * thick * (1 - (j / 60) ** 1.5) * (1 + .22 * math.sin(j * .33 + phase))) for j in range(61)], c)
            j = 34                                  # uma lingua que se solta para cima
            x, y = pts[j]
            g.line([(x - 26 * k, y - 2), (x, y - 9 * thick - 3), (x + 24 * k, y - 11 * thick - 9)], [12 * thick, 9 * thick, 1], c)
    return g


def ondas():
    g = Art(WIDE, HIGH)
    deep, mid, foam, gold = (36, 84, 128), (84, 156, 190), (250, 244, 228), (240, 186, 82)
    g.oval(150, 60, 21, 21, gold)
    crest = lambda x: 84 - 9 * math.sin(x * .031) - 5 * math.sin(x * .013 + 1)
    g.poly([(0, 112)] + [(x, crest(x)) for x in range(0, 641, 4)] + [(640, 112)], deep)
    for x, k in ((92, 1.0), (262, 1.3), (430, .95), (560, 1.05)):     # ondas que enrolam para a proa
        y = 92
        spiral = [(x + k * (4 + r) * math.cos(t), y - 19 * k + k * (2 + r) * math.sin(t)) for t, r in ((math.radians(80 - 400 * i / 50), 28 * (1 - i / 62)) for i in range(51))]
        g.poly([(x - 6 * k, y + 24), (x + 92 * k, y + 24), (x + 66 * k, y - 8 * k), (x + 40 * k, y - 36 * k), (x + 8 * k, y - 47 * k), (x + 20 * k, y - 20 * k)], deep)
        g.line(spiral, [12 * k * (1 - i / 70) for i in range(51)], mid)
        g.line(spiral, [6 * k * (1 - i / 70) for i in range(51)], foam)
        for i in range(5, 26, 4): g.oval(*spiral[i], 5.2 * k, 5.2 * k, foam)
        g.line([(x + 40 * k, y - 26 * k), (x + 62 * k, y), (x + 92 * k, y + 17)], [3, 6, 2], mid)
    g.line([(x, crest(x) + 17 + 2 * math.sin(x * .09)) for x in range(0, 641, 5)], 4, foam)
    return g


def tubarao():
    g = Art(WIDE, HIGH)
    belly, dark, red, white, ink = (240, 236, 222), (62, 84, 100), (176, 44, 48), (252, 248, 236), (28, 30, 38)
    g.poly([(0, 112)] + curve(0, 640, lambda t: 86 + 8 * math.sin(t * 3.2)) + [(640, 112)], belly)
    # boca aberta, com os dentes, da proa para tras
    up, low = lambda t: 62 + 24 * t ** 1.5, lambda t: 103 - 14 * t ** 2.2
    top, bot = curve(0, 176, up), curve(0, 176, low)
    g.poly([(0, 55)] + [(x, y - 5) for x, y in top] + [(186, 88)] + [(x, y + 5) for x, y in bot[::-1]], ink)
    g.poly(top + bot[::-1], red)
    for k in range(9):
        t0, t1 = k / 9.6, (k + 1) / 9.6
        for f, s in ((up, 1), (low, -1)): g.poly([(176 * t0, f(t0)), (176 * t1, f(t1)), (176 * (t0 + t1) / 2, f((t0 + t1) / 2) + s * 13 * (1 - t0 * .62))], white)
    g.oval(140, 44, 14, 10, white, .15); g.oval(136, 45, 6, 7, ink); g.oval(134, 42, 2, 2, white)
    g.line([(122, 32), (142, 32), (158, 41)], [3, 7, 2], ink)
    for k in range(4): g.line([(216 + k * 13, 56), (210 + k * 13, 70), (216 + k * 13, 85)], [2, 5, 2], dark)
    return g


def polvo():
    g = Art(WIDE, HIGH)
    body, dark, cup, white, ink = (206, 92, 116), (150, 56, 92), (252, 196, 176), (255, 246, 232), (52, 30, 58)
    def arm(pts, w0):
        n = 70; path = []
        for i in range(n + 1):     # Catmull-Rom
            t = i / n * (len(pts) - 1); k = min(int(t), len(pts) - 2); f = t - k
            p = [pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, len(pts) - 1)]]
            path.append(tuple(.5 * (2 * p[1][a] + (p[2][a] - p[0][a]) * f + (2 * p[0][a] - 5 * p[1][a] + 4 * p[2][a] - p[3][a]) * f * f + (3 * p[1][a] - p[0][a] - 3 * p[2][a] + p[3][a]) * f ** 3) for a in (0, 1)))
        ws = [w0 * (1 - i / n) ** .8 + 3 for i in range(n + 1)]
        g.line(path, [w + 4 for w in ws], dark); g.line(path, ws, body)
        for i in range(4, n - 4, 6):
            (ax, ay), (bx, by) = path[i], path[i + 1]
            d = math.dist((ax, ay), (bx, by)) or 1
            g.oval(ax - (by - ay) / d * ws[i] * .26, ay + (bx - ax) / d * ws[i] * .26, ws[i] * .17, ws[i] * .17, cup)
    arm([(190, 88), (140, 104), (96, 84), (66, 50), (34, 62), (46, 80)], 22)
    arm([(200, 94), (160, 74), (130, 46), (100, 30), (84, 46)], 17)
    arm([(236, 92), (290, 104), (340, 80), (388, 54), (416, 78), (396, 92)], 22)
    arm([(240, 88), (286, 68), (318, 52), (342, 58), (334, 72)], 16)
    arm([(250, 100), (350, 108), (440, 92), (500, 100), (560, 72), (592, 86), (574, 98)], 20)
    g.oval(216, 66, 36, 31, dark); g.oval(216, 66, 33.5, 28.5, body); g.oval(216, 92, 27, 15, body)
    g.oval(200, 50, 7, 4.4, cup, -.5)
    for s in (-1, 1): g.oval(216 + s * 13, 74, 9, 10, white); g.oval(216 + s * 13 - 2, 76, 5, 6.5, ink); g.oval(216 + s * 13 - 4, 73, 2, 2, white)
    g.oval(214, 90, 6, 4, ink, 0, 0, 180)
    return g


def leaf(g, x, y, r, a, c, vein):
    """Folha de costela: recortes dos dois lados."""
    pts = [(0, 0)]
    for s in (-1, 1):
        side = [(.10, .30), (.34, .52), (.30, .40), (.62, .52), (.55, .37), (.86, .36), (.76, .24), (1.05, 0)]
        side = [(u, s * v) for u, v in side]
        pts += side if s < 0 else side[-2::-1]
    g.poly(turned(pts, x, y, a, r), c)
    g.line(turned([(0, 0), (.9, 0)], x, y, a, r), [r * .07, 1.0], vein)


def bloom(g, x, y, r, c, dark, gold, a=0.0):
    for k in range(5):
        t = a + k * 2 * math.pi / 5
        g.oval(x + math.cos(t) * r * .55, y + math.sin(t) * r * .55, r * .50, r * .40, c, t)
    for k in range(5):
        t = a + k * 2 * math.pi / 5
        g.line([(x, y), (x + math.cos(t) * r * .55, y + math.sin(t) * r * .55)], [r * .24, r * .06], dark)
    g.line([(x, y), (x + math.cos(a + .5) * r * .72, y + math.sin(a + .5) * r * .72)], r * .13, gold)
    g.oval(x + math.cos(a + .5) * r * .78, y + math.sin(a + .5) * r * .78, r * .14, r * .14, gold)


def flores():
    g = Art(WIDE, HIGH)
    green, green2, vein, red, rose, wine, gold = (62, 132, 92), (38, 98, 84), (142, 188, 120), (226, 84, 72), (246, 150, 138), (150, 44, 62), (250, 204, 92)
    for x, y, r, a, c in ((92, 78, 52, 3.5, green2), (100, 84, 54, 2.6, green), (128, 74, 54, -.65, green2), (134, 90, 62, .25, green), (290, 86, 58, 3.35, green), (300, 78, 50, -2.3, green2), (324, 84, 60, -.42, green2), (328, 94, 56, .3, green),
                          (468, 98, 44, 3.2, green), (478, 98, 48, -.12, green2), (586, 84, 48, 3.6, green2), (596, 86, 44, -.5, green)): leaf(g, x, y, r, a, c, vein)
    for x, y, r, c, d, a in ((112, 74, 27, red, wine, .3), (150, 94, 16, rose, red, 1.2), (306, 76, 28, rose, red, -.2), (344, 95, 17, red, wine, .8), (266, 96, 15, red, wine, .1), (474, 95, 16, rose, red, .5), (590, 78, 24, red, wine, 1.0)): bloom(g, x, y, r, c, d, gold, a)
    for x, y in ((206, 66), (226, 92), (404, 62), (424, 92), (534, 90), (44, 66)): bloom(g, x, y, 8, rose, red, gold, x)
    return g


def retro():
    g = Art(WIDE, HIGH)
    for k, c in enumerate(((122, 58, 44), (206, 84, 46), (240, 150, 52), (250, 206, 104))):       # faixas que descem da proa e correm ate a popa
        f = lambda x, k=k: 34 + k * 9.5 + 38 / (1 + math.exp(-(x - 190 - k * 7) / 24)) * (1 - .0 * k) - (k * 1.2)
        g.line([(x, f(x)) for x in range(0, 641, 4)], 10.2, c)
    for r, c in ((29, (122, 58, 44)), (24, (206, 84, 46)), (18, (240, 150, 52)), (11, (250, 206, 104))): g.oval(318, 66, r, r, c, 0, 180, 360)
    return g


# ------------------------------------------------------------------ papel de parede
def p_estrelas():
    g = Art(TILE, TILE, (44, 88, 164), True)
    y, light = (246, 212, 62), (82, 130, 202)
    for ox, oy in ((0, 0), (48, 48)):
        star4(g, 24 + ox, 24 + oy, 19, 14, y, -.12)
        star4(g, 42 + ox, 40 + oy, 7, 6, y); star4(g, 4 + ox, 42 + oy, 6, 5, light); star4(g, 45 + ox, 7 + oy, 7, 6, light)
    return g


def p_magica():
    g = Art(TILE, TILE, (250, 200, 214), True)
    white, gold, lilac, rose, dark = (255, 248, 242), (244, 190, 74), (172, 140, 216), (234, 96, 142), (186, 60, 112)
    heart(g, 20, 20, 11, rose, -.15); heart(g, 17.5, 17, 3.2, white, -.15)
    wand(g, 70, 15, 1.35, .5, white, gold, rose)
    bow(g, 24, 68, 13, lilac, (126, 96, 180), .1)
    moon(g, 70, 66, 11, gold, .4); star5(g, 77, 63, 4.4, white)
    for x, y, r, c in ((44, 42, 6, white), (92, 44, 5, white), (46, 90, 5, gold), (47, 6, 4, white), (92, 88, 6, rose), (4, 46, 4, lilac)): star4(g, x, y, r, r * 1.2, c)
    return g


def p_ondas():
    deep, foam, mid = (54, 106, 146), (238, 234, 216), (102, 164, 188)
    g = Art(TILE, TILE, deep)
    for j in range(-1, 11):      # escamas de onda, de cima para baixo: a de baixo cobre a de cima
        for i in range(-1, 5):
            for r, c in ((16, foam), (13.2, deep), (9.8, mid), (6.0, foam), (3.0, deep)): g.oval(i * 32 + 16 * (j % 2), j * 12 + 4, r, r, c)
    return g


def fish(g, x, y, k, c, dark, fin, flip=1):
    p = lambda pts: [(x + u * k * flip, y + v * k) for u, v in pts]
    g.poly(p([(7, 0), (15, -6), (13, 0), (15, 6)]), dark)
    g.poly(p([(-3, -5), (2, -9), (6, -4)]), dark); g.poly(p([(-1, 4), (3, 8), (5, 3)]), dark)
    g.oval(x, y, 10 * k, 5.8 * k, c)
    g.line(p([(-1, -4.4), (.8, 0), (-1, 4.4)]), 2.4 * k, fin); g.line(p([(4, -3.6), (5.6, 0), (4, 3.6)]), 2.0 * k, fin)
    g.oval(x - 6 * k * flip, y - 1.4 * k, 1.5 * k, 1.5 * k, (40, 34, 44))


def p_peixes():
    g = Art(TILE, TILE, (238, 226, 198), True)
    red, blue, gold, green, white = (212, 94, 74), (74, 128, 160), (232, 172, 74), (112, 154, 118), (252, 246, 230)
    fish(g, 24, 16, 1.2, red, (164, 58, 56), white); fish(g, 72, 30, 1.2, blue, (44, 86, 124), white, -1)
    fish(g, 22, 54, 1.2, gold, (196, 124, 52), white); fish(g, 70, 78, 1.2, green, (68, 110, 88), white)
    fish(g, 26, 88, .8, blue, (44, 86, 124), white, -1)
    for x, y, r in ((48, 10, 2.4), (50, 44, 2.6), (44, 40, 1.7), (92, 56, 2.6), (46, 72, 2.2), (92, 8, 2.0)): g.oval(x, y, r, r, (148, 184, 184))
    return g


def p_folhas():
    g = Art(TILE, TILE, (34, 78, 70), True)
    a, b, vein, pink, red = (72, 140, 98), (48, 112, 88), (150, 194, 122), (240, 140, 124), (214, 84, 78)
    for x, y, r, t, c in ((10, 84, 44, -1.0, b), (58, 34, 42, 2.6, b), (90, 60, 42, -2.2, b), (50, 92, 40, -.3, a), (30, 38, 40, -1.9, a), (62, 60, 42, -.75, a), (22, 62, 34, .7, a)): leaf(g, x, y, r, t, c, vein)
    bloom(g, 46, 48, 11, pink, red, (250, 208, 100), .4); bloom(g, 90, 92, 9, pink, red, (250, 208, 100), 1.1)
    return g


def cat(g, x, y, c, ink, paw):
    g.line([(x + 9, y + 12), (x + 17, y + 8), (x + 15, y)], [4, 4, 3.4], c)
    g.oval(x, y + 9, 10, 9, c)
    for s in (-1, 1): g.poly([(x + s * 2, y - 8), (x + s * 9.4, y - 15), (x + s * 9.4, y - 3)], c)
    g.oval(x, y - 3, 10.2, 8.4, c)
    for s in (-1, 1): g.oval(x + s * 4.2, y - 3.4, 1.5, 1.9, ink); g.oval(x + s * 4.4, y + 16, 3.4, 2.4, paw)
    g.oval(x, y - .2, 1.4, 1.0, (232, 128, 122))


def p_gatos():
    g = Art(TILE, TILE, (226, 176, 92), True)
    white, ink, orange, gray = (252, 244, 226), (52, 42, 50), (198, 104, 56), (106, 104, 118)
    cat(g, 24, 24, white, ink, (232, 214, 190)); cat(g, 72, 24 + 48, ink, (250, 214, 96), (92, 78, 88))
    cat(g, 72, 22, orange, ink, white); cat(g, 24, 72, gray, (250, 230, 160), white)
    for x, y in ((48, 48), (0, 48), (48, 0), (0, 0)):
        g.oval(x, y + 1.6, 3.6, 3.0, white)
        for u, v in ((-4, -2), (-1.5, -4.4), (1.5, -4.4), (4, -2)): g.oval(x + u, y + v, 1.4, 1.6, white)
    return g


def p_estrelado():
    g = Art(TILE, TILE, (38, 50, 88), True)
    gold, pale, dim = (246, 208, 110), (244, 238, 220), (98, 120, 172)
    for pts in ([(8, 60), (24, 50), (38, 60), (56, 54), (62, 72), (46, 82), (38, 60)], [(58, 10), (72, 20), (88, 14), (92, 32), (76, 38), (72, 20)]):
        g.line(pts, 1.5, dim)
        for x, y in pts: star4(g, x, y, 4.6, 5.0, pale)
    moon(g, 24, 22, 13, gold, .35)
    for x, y, r in ((44, 34, 5), (80, 60, 6), (10, 84, 5), (84, 88, 4), (46, 8, 4)): star4(g, x, y, r, r * 1.25, gold)
    return g


def lemon(g, x, y, k, a, half=False):
    if half:
        g.oval(x, y, 11 * k, 11 * k, (236, 190, 58)); g.oval(x, y, 9.2 * k, 9.2 * k, (254, 246, 208))
        for s in range(8):
            t = a + s * math.pi / 4
            g.poly([(x + 1.6 * k * math.cos(t), y + 1.6 * k * math.sin(t)), (x + 7.8 * k * math.cos(t - .3), y + 7.8 * k * math.sin(t - .3)), (x + 8.2 * k * math.cos(t), y + 8.2 * k * math.sin(t)), (x + 7.8 * k * math.cos(t + .3), y + 7.8 * k * math.sin(t + .3))], (248, 214, 84))
        return
    g.poly(turned([(-15, 0), (-8, -4), (8, -4), (14, 0), (8, 4), (-8, 4)], x, y, a, k), (236, 190, 58))
    g.oval(x, y, 11.4 * k, 8.2 * k, (248, 214, 84), a)
    g.oval(*turned([(-4, -3)], x, y, a, k)[0], 3.4 * k, 1.7 * k, (254, 246, 208), a)
    for t in (-.5, .55): g.oval(*turned([(17, 6 * t * 2)], x, y, a, k)[0], 6.4 * k, 3.0 * k, (92, 148, 92), a + t)


def p_limoes():
    g = Art(TILE, TILE, (178, 212, 216), True)
    lemon(g, 22, 22, 1.15, -.5); lemon(g, 70, 20, 1.15, .2, True); lemon(g, 66, 66, 1.15, .6); lemon(g, 20, 70, 1.15, .5, True)
    for x, y in ((46, 44), (94, 44), (44, 92), (94, 90)): bloom(g, x, y, 6.5, (254, 248, 234), (240, 214, 160), (240, 180, 70), x)
    return g


HULL = [rali, magica, chamas, ondas, tubarao, polvo, flores, retro]
WALL = [p_estrelas, p_magica, p_ondas, p_peixes, p_folhas, p_gatos, p_estrelado, p_limoes]

if __name__ == "__main__":
    for f in HULL: f().save("estampa_" + f.__name__)
    for f in WALL: f().save("papel_" + f.__name__[2:])
    print("ok")
