"""Desenha os cursores do jogo em game/assets/ui: seta e mao, creme com contorno escuro, cantos redondos."""
import os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "ui")
K = 8          # desenha grande e reduz, para a borda sair lisa
SIZE = 32
CREAM, SHADE, EDGE = (247, 234, 208, 255), (214, 184, 140, 255), (58, 36, 22, 255)


def cursor(name, shapes):
    mask = Image.new("L", (SIZE * K, SIZE * K))
    d = ImageDraw.Draw(mask)
    for kind, pts in shapes:
        p = [(x * K, y * K) for x, y in pts]
        if kind == "poly":
            d.polygon(p, fill=255)
            d.line(p + p[:2], fill=255, width=int(2.4 * K), joint="curve")
        else:          # capsula: dedo
            d.line(p, fill=255, width=int(5.2 * K))
            for x, y in p:
                d.ellipse((x - 2.6 * K, y - 2.6 * K, x + 2.6 * K, y + 2.6 * K), fill=255)
    edge = mask.filter(ImageFilter.MaxFilter(int(2.0 * K) * 2 + 1))
    inner = Image.new("L", mask.size)
    inner.paste(mask, (-int(1.6 * K), -int(1.6 * K)))
    img = Image.new("RGBA", mask.size)
    img.paste(EDGE, (0, 0), edge)
    img.paste(SHADE, (0, 0), mask)
    img.paste(CREAM, (0, 0), Image.composite(inner, Image.new("L", mask.size), mask))
    img.resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(OUT, name))


cursor("cursor.png", [("poly", [(4, 4), (4, 23), (9.5, 18.5), (13.5, 26.5), (18, 24.5), (14, 17), (21, 16.5)])])
cursor("cursor_hand.png", [("cap", [(12, 5), (12, 18)]), ("cap", [(17.5, 13), (17.5, 19)]), ("cap", [(22.5, 15), (22.5, 20)]),
                           ("cap", [(6.5, 17), (11, 23)]), ("poly", [(10, 17), (24, 19), (22, 27), (13, 27)])])
print("OK cursor")
