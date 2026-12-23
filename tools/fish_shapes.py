"""Formas e cores dos peixes, usadas pela textura (make_textures.py) e pelo modelo (build_fishing.py).

t vai de 0 (boca) a 1 (ponta da cauda) e as alturas sao fracoes do comprimento. A ordem e a mesma do FISH em fishing.gd.
"""
W, H = 40, 20  # cada peixe ocupa uma celula de 40x20 px, duas por fileira; o espada, no fim da folha, uma de 80x40
SHEET = (80, 160)

FISH = {
    "sardinha": dict(length=.34, thick=.55, top=[(0, .01), (.10, .06), (.35, .095), (.60, .07), (.80, .028)], bottom=[(0, .01), (.10, .055), (.38, .10), (.60, .07), (.80, .028)],
                     tail=.12, fork=.09, dorsal=(.36, .54, .07), anal=(.60, .72, .05),
                     back=(62, 98, 128), side=(168, 192, 198), belly=(232, 234, 222), fin=(116, 142, 156), mark="pintas"),
    "pargo": dict(length=.42, thick=.50, top=[(0, .02), (.12, .13), (.30, .19), (.55, .14), (.80, .04)], bottom=[(0, .02), (.12, .09), (.35, .14), (.58, .10), (.80, .04)],
                  tail=.17, fork=.07, dorsal=(.22, .66, .06), anal=(.56, .72, .06),
                  back=(184, 66, 58), side=(222, 108, 84), belly=(246, 206, 176), fin=(206, 78, 60), mark="escamas"),
    "robalo": dict(length=.52, thick=.60, top=[(0, .01), (.12, .07), (.34, .12), (.60, .09), (.80, .04)], bottom=[(0, .03), (.12, .07), (.36, .10), (.60, .075), (.80, .04)],
                   tail=.13, fork=.04, dorsal=(.30, .46, .08), anal=(.58, .70, .06),
                   back=(112, 116, 74), side=(190, 182, 122), belly=(240, 232, 200), fin=(206, 170, 74), mark="linha"),
    "baiacu": dict(length=.34, thick=.95, top=[(0, .03), (.12, .15), (.32, .22), (.55, .16), (.80, .04)], bottom=[(0, .03), (.12, .15), (.34, .23), (.56, .16), (.80, .04)],
                   tail=.10, fork=0, dorsal=(.60, .72, .06), anal=(.60, .72, .05),
                   back=(150, 112, 54), side=(222, 176, 84), belly=(248, 238, 210), fin=(232, 150, 62), mark="manchas"),
    "atum": dict(length=.62, thick=.72, top=[(0, .01), (.12, .09), (.34, .14), (.60, .09), (.82, .016)], bottom=[(0, .01), (.12, .08), (.36, .13), (.60, .085), (.82, .016)],
                 tail=.20, fork=.12, dorsal=(.34, .46, .10), anal=(.60, .68, .09),
                 back=(34, 56, 96), side=(96, 128, 160), belly=(224, 226, 222), fin=(232, 186, 62), mark="faixa"),
    "palhaco": dict(length=.24, thick=.62, top=[(0, .02), (.10, .10), (.32, .165), (.58, .14), (.80, .055)], bottom=[(0, .02), (.10, .09), (.34, .155), (.58, .13), (.80, .055)],
                    tail=.12, fork=0, dorsal=(.26, .72, .07), anal=(.54, .74, .07),
                    back=(222, 92, 34), side=(242, 124, 44), belly=(250, 160, 78), fin=(240, 118, 40), mark="listras"),
    "cirurgiao": dict(length=.32, thick=.34, top=[(0, .03), (.10, .12), (.32, .205), (.60, .165), (.82, .035)], bottom=[(0, .03), (.10, .10), (.34, .195), (.60, .16), (.82, .035)],
                      tail=.15, fork=.05, dorsal=(.24, .76, .045), anal=(.40, .76, .045),
                      back=(28, 66, 170), side=(42, 104, 214), belly=(66, 138, 226), fin=(30, 48, 116), tail_fin=(250, 206, 62), mark="paleta"),
    "cavala": dict(length=.44, thick=.62, top=[(0, .008), (.12, .062), (.36, .10), (.62, .066), (.84, .016)], bottom=[(0, .008), (.12, .055), (.38, .098), (.62, .064), (.84, .016)],
                   tail=.14, fork=.10, dorsal=(.34, .46, .07), anal=(.62, .72, .05),
                   back=(30, 112, 112), side=(146, 200, 190), belly=(238, 240, 226), fin=(70, 134, 132), mark="ondas"),
    "garoupa": dict(length=.56, thick=.74, top=[(0, .035), (.12, .115), (.32, .175), (.58, .135), (.82, .06)], bottom=[(0, .05), (.12, .12), (.34, .165), (.58, .12), (.82, .055)],
                    tail=.12, fork=0, dorsal=(.24, .76, .065), anal=(.58, .74, .07),
                    back=(108, 62, 44), side=(164, 100, 66), belly=(222, 176, 128), fin=(126, 70, 46), mark="malhas"),
    "moreia": dict(length=.86, thick=.72, top=[(0, .018), (.07, .058), (.20, .074), (.50, .062), (.80, .042), (.95, .012)], bottom=[(0, .020), (.07, .050), (.20, .066), (.50, .058), (.80, .040), (.95, .010)],
                   tail=.020, fork=0, dorsal=(.16, .90, .030), anal=(.48, .90, .022), ts=(0, .035, .08, .15, .24, .34, .44, .54, .64, .74, .84, .95), eye=.055, pec=False,
                   back=(96, 74, 40), side=(196, 160, 78), belly=(232, 210, 142), fin=(120, 92, 48), mark="renda"),
    "dourado": dict(length=.74, thick=.42, top=[(0, .035), (.05, .11), (.14, .148), (.40, .115), (.66, .065), (.84, .018)], bottom=[(0, .035), (.08, .07), (.30, .10), (.60, .062), (.84, .018)],
                    tail=.18, fork=.13, dorsal=(.09, .78, .070), anal=(.46, .78, .045), ts=(0, .025, .06, .14, .26, .42, .60, .84),
                    back=(22, 128, 122), side=(236, 200, 58), belly=(250, 232, 130), fin=(28, 108, 158), tail_fin=(238, 190, 48), mark="salpicos"),
    "espada": dict(length=1.24, thick=.80, top=[(0, .003), (.27, .011), (.31, .034), (.38, .062), (.50, .074), (.70, .048), (.88, .013)], bottom=[(0, .003), (.27, .009), (.31, .026), (.38, .054), (.50, .066), (.70, .044), (.88, .013)],
                   tail=.15, fork=.10, dorsal=(.41, .53, .125), anal=(.68, .76, .055), ts=(0, .14, .27, .31, .36, .42, .50, .60, .72, .88), eye=.335, pec=.42, cell=(0, 120, 80, 40),
                   back=(38, 48, 92), side=(108, 128, 172), belly=(226, 230, 234), fin=(44, 58, 108), mark="espada"),
}


def cell(k, f):
    """Onde o peixe k esta na folha: x, y, largura, altura (px)."""
    return f.get("cell", (k % 2 * W, k // 2 * H, W, H))


CHEST = (40, 100, 40, 20)       # o vulto do bau, na folha das sombras


def at(curve, t):
    for (a, x), (b, y) in zip(curve, curve[1:]):
        if t <= b: return x + (y - x) * max(0, t - a) / (b - a)
    return curve[-1][1]


def fins(f):
    """Nadadeiras como poligonos (t, altura): cauda, dorsal e anal."""
    r, tail, k = f["top"][-1][0] - .03, f["tail"], f["fork"]
    h = f["top"][-1][1]
    a, b, d = f["dorsal"]
    c, e, g = f["anal"]
    top, bot = (lambda t: at(f["top"], t) - .015), (lambda t: -at(f["bottom"], t) + .015)
    return [[(r, h), (.97, tail), (1, tail * .92), (1 - k, 0), (1, -tail * .92), (.97, -tail), (r, -h)],
            [(a, top(a)), (a + (b - a) * .35, top(a) + d), (b, top(b) + d * .45), (b, top(b))],
            [(c, bot(c)), (c + (e - c) * .6, bot(c) - g), (e, bot(e) - g * .5), (e, bot(e))]]


def inside(poly, t, y):
    hit = False
    for (a, p), (b, q) in zip(poly, poly[1:] + poly[:1]):
        if (p > y) != (q > y) and t < (b - a) * (y - p) / (q - p) + a: hit = not hit
    return hit


# O lucio da parede da taverna (houses/jo.py e lucio.png): aneis (t, em cima, embaixo, meia espessura), da cabeca a cauda, e as
# nadadeiras (poligono, distancia da parede, quanto a ponta abre para a sala).
PIKE = ((.145, .052, .054, .031), (.20, .060, .062, .040), (.27, .069, .074, .047), (.40, .076, .084, .051), (.54, .076, .083, .049), (.67, .068, .068, .040), (.78, .049, .046, .028), (.87, .029, .027, .015), (.91, .027, .025, .010))
PIKE_FINS = (
    ([(.885, .024), (.985, .105), (1.0, .088), (.958, .0), (1.0, -.088), (.985, -.105), (.885, -.022)], 0, 0),
    ([(.70, .058), (.775, .140), (.86, .118), (.845, .030)], 0, 0),
    ([(.715, -.052), (.785, -.130), (.862, -.108), (.845, -.028)], 0, 0),
    ([(.50, -.072), (.535, -.150), (.60, -.138), (.575, -.070)], .012, .012),
    ([(.225, -.040), (.275, -.112), (.335, -.104), (.29, -.030)], .040, .022),
)
