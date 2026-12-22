"""Gera game/assets/menu.glb: o logo SALTWICK em tabuas de barco, letra por letra, e as placas do menu.
Uso: blender -b --factory-startup -P tools/build_menu.py

Tudo olha para -Y (vira +Z no Godot). Altura 0 = linha d'agua. Letras e toras usam boat.png; as palavras das placas, props.png.
"""
import math, os, random, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S

BASE, TALL = .16, 1.55          # pe e altura das letras
# traco de cada letra, em fracoes da altura: (x, z). Cada traco e uma fileira de tabuas
LETTERS = {
    "S": [[(.60, .80), (.50, .94), (.18, .94), (.06, .82), (.06, .64), (.18, .53), (.48, .46), (.60, .35), (.60, .18), (.48, .06), (.16, .06), (.04, .19)]],
    "A": [[(.06, .0), (.34, 1.0)], [(.62, .0), (.34, 1.0)], [(.17, .30), (.51, .30)]],
    "L": [[(.10, 1.0), (.10, .0)], [(.02, .07), (.56, .07)]],
    "T": [[(.33, .95), (.33, .0)], [(.0, .93), (.66, .93)]],
    "W": [[(.04, 1.0), (.22, .0)], [(.22, .0), (.45, .72)], [(.45, .72), (.68, .0)], [(.68, .0), (.86, 1.0)]],
    "C": [[(.62, .80), (.50, .94), (.22, .94), (.07, .80), (.07, .20), (.22, .06), (.50, .06), (.62, .20)]],
    "K": [[(.10, 1.0), (.10, .0)], [(.58, .98), (.16, .46)], [(.26, .56), (.62, .0)]],
}
# fonte das placas, 5x7
GLYPHS = {
    "A": "01110 10001 10001 11111 10001 10001 10001", "C": "01111 10000 10000 10000 10000 10000 01111", "E": "11111 10000 10000 11110 10000 10000 11111",
    "G": "01111 10000 10000 10011 10001 10001 01111", "I": "111 010 010 010 010 010 111", "J": "00111 00010 00010 00010 00010 10010 01100",
    "M": "10001 11011 10101 10101 10001 10001 10001", "N": "10001 11001 10101 10011 10001 10001 10001", "O": "01110 10001 10001 10001 10001 10001 01110",
    "P": "11110 10001 10001 11110 10000 10000 10000", "R": "11110 10001 10001 11110 10100 10010 10001", "S": "01111 10000 10000 01110 00001 00001 11110",
    "K": "10001 10010 10100 11000 10100 10010 10001", "L": "10000 10000 10000 10000 10000 10000 11111", "T": "11111 00100 00100 00100 00100 00100 00100",
    "W": "10001 10001 10001 10101 10101 11011 10001",
}
MARKS = {"Õ": ("O", ["01010", "10100"], []), "Ç": ("C", [], ["00100", "01000"])}


def offset(path, d):
    """Desloca o traco para o lado, mantendo a largura nas dobras."""
    out = []
    for i, p in enumerate(path):
        a = (p - path[i - 1]).normalized() if i else (path[1] - p).normalized()
        b = (path[i + 1] - p).normalized() if i < len(path) - 1 else a
        m = V((a.z + b.z, 0, -a.x - b.x)).normalized()
        out.append(p + m * d / max(.5, m.dot(V((a.z, 0, -a.x)))))
    return out


def letter(name, ch, seed):
    rnd = random.Random(seed)
    random.seed(seed)
    g, back, nails = S.Mesh(), S.Mesh(), S.Mesh()
    paths = [[V((x * TALL, 0, BASE + z * TALL)) for x, z in s] for s in LETTERS[ch]]
    mid = (min(p.x for s in paths for p in s) + max(p.x for s in paths for p in s)) / 2
    half = max(p.x for s in paths for p in s) - mid
    for k, s in enumerate(paths):
        s = [p - V((mid, 0, 0)) for p in s]
        a, b = (s[0] - s[1]).normalized(), (s[-1] - s[-2]).normalized()
        y = -.02 * (k % 2)                                   # um traco passa por cima do outro
        wide = .145
        for j, side in enumerate((-.5, .5)):                  # duas tabuas lado a lado, de pontas desiguais
            q = offset(s, side * wide)
            q[0], q[-1] = q[0] + a * rnd.uniform(-.015, .045), q[-1] + b * rnd.uniform(-.015, .045)
            q = [p + V((rnd.uniform(-.004, .004), y - .05 + rnd.uniform(-.008, .008), 0)) for p in q]
            g.beam(q, (wide - .006, .085), (6, 5, 6, 5, 2)[(k * 2 + j + seed) % 5], up=V((0, 1, 0)))
        back.beam([s[0] + a * .075 + V((0, y + .045, 0))] + [p + V((0, y + .045, 0)) for p in s[1:-1]] + [s[-1] + b * .075 + V((0, y + .045, 0))], (wide * 2 + .115, .10), 3, up=V((0, 1, 0)))
        for end, d in ((s[0], -a), (s[-1], -b)):              # cravos
            n = V((d.z, 0, -d.x))
            for e in (-.5, .5):
                c = end + d * .09 + n * e * wide + V((0, y - .094, 0))
                nails.beam([c, c - V((0, .010, 0))], (.030, .030), 2)
    finish(name, g, back, nails, half, rnd)


def finish(name, g, back, nails, half, rnd):
    """O toco em que a letra boia, amarrado com corda, e as tres malhas."""
    r = .15
    log = [V((x, .03, rnd.uniform(-.01, .01))) for x in (-half - .16, -half - .13, 0, half + .12, half + .15)]
    g.tube(log, [r * .80, r, r * 1.04, r * .97, r * .76], 0, n=8)
    for s in (-1, 1):
        g.coil(V((s * half * .62, .03, 0)), V((1, 0, 0)), r + .012, .017, 3, .036)
    S.painted(B.finish(g, name, (back,)))
    ob = B.finish(back, name + "_fundo")
    for c in ob.data.color_attributes["Col"].data:
        c.color = (c.color[0] * .30, c.color[0] * .30, c.color[0] * .30, 1)
    B.finish(nails, name + "_cravos")


def oar(name, seed):
    """O I: um remo em pe, com a pa para cima."""
    rnd = random.Random(seed)
    random.seed(seed)
    g, back, nails = S.Mesh(), S.Mesh(), S.Mesh()
    z = lambda k: BASE + TALL * k
    p = lambda k, y=0: V((0, y, z(k)))
    g.tube([p(-.02), p(.52), p(.60)], [.060, .052, .045], 5, n=7)
    back.tube([p(-.03), p(.60)], .105, 3, n=7)
    for s in (-1, 1):
        blade = [V((s * x, -.02, z(k))) for x, k in ((.030, .46), (.070, .60), (.078, .75), (.078, .94), (.055, 1.06))]
        g.beam(blade, [(.06, .05), (.135, .055), (.150, .05), (.150, .045), (.100, .035)], 6 if s > 0 else 5, up=V((0, 1, 0)))
    back.beam([p(.44, .03), p(.60, .03), p(.75, .03), p(.95, .03), p(1.095, .03)], [(.20, .05), (.39, .06), (.42, .06), (.42, .06), (.31, .05)], 3, up=V((0, 1, 0)))
    g.coil(p(.40), V((0, 0, 1)), .062, .015, 4, .032)          # punho de corda
    g.beam([V((-.20, -.02, z(.03))), V((.20, -.02, z(.03)))], (.11, .13), 6, up=V((0, 1, 0)))
    back.beam([V((-.25, .04, z(.03))), V((.25, .04, z(.03)))], (.21, .06), 3, up=V((0, 1, 0)))
    for s in (-1, 1):
        c = V((s * .14, -.087, z(.03)))
        nails.beam([c, c - V((0, .010, 0))], (.030, .030), 2)
    finish(name, g, back, nails, .24, rnd)


def pixels(text):
    """Palavra em pixels, dobrada e com os cantos arredondados (Scale2x)."""
    rows = [""] * 11
    for ch in text:
        base, over, under = MARKS.get(ch, (ch, [], []))
        body = over + [""] * (2 - len(over)) + GLYPHS[base].split() + under + [""] * (2 - len(under))
        w = len(GLYPHS[base].split()[0])
        rows = [r + b.ljust(w, "0") + "0" for r, b in zip(rows, body)]
    at = lambda x, y: 0 <= y < len(rows) and 0 <= x < len(rows[0]) and rows[y][x] == "1"
    out = set()
    for y in range(len(rows)):
        for x in range(len(rows[0])):
            e, u, l, r, d = at(x, y), at(x, y - 1), at(x - 1, y), at(x + 1, y), at(x, y + 1)
            q = [e] * 4
            if u != d and l != r: q = [l if l == u else e, r if u == r else e, l if l == d else e, r if d == r else e]
            for k, v in enumerate(q):
                if v: out.add((2 * x + k % 2, 2 * y + k // 2))
    return out, 2 * len(rows[0]) - 2


def sign(name, text, seed):
    """Placa com a origem no prego. A palavra fica numa malha separada, para acender sozinha."""
    rnd = random.Random(seed)
    random.seed(seed)
    g, word = S.Mesh(), S.Mesh()
    px = .0135
    dots, w = pixels(text)
    half = max(.52, w * px / 2 + .13)
    for k, z in enumerate((-.075, .075)):
        a, b = -half - rnd.uniform(0, .05), half + rnd.uniform(0, .05)
        g.beam([V((a, 0, z + rnd.uniform(-.006, .006))), V((0, rnd.uniform(-.006, .006), z)), V((b, 0, z + rnd.uniform(-.006, .006)))], (.146, .05), (1, 3, 0, 4)[(seed + k) % 4], up=V((0, 1, 0)))
    for s in (-1, 1):  # travessas atras
        g.beam([V((s * half * .72, .038, -.15)), V((s * half * .72, .038, .15))], (.07, .03), 3, up=V((0, 1, 0)))
    S.painted(B.finish(g, name))
    top = .0135 * 11                                          # o corpo da letra (linhas 4 a 18) fica no meio da placa
    for y in range(22):
        x = 0
        while x < w:
            if (x, y) not in dots: x += 1; continue
            a = x
            while (x, y) in dots: x += 1
            c = [V(((a - w / 2) * px, -.036, top - (y + 1) * px)), V(((x - w / 2) * px, -.036, top - (y + 1) * px)),  # na frente da tabua
                 V(((x - w / 2) * px, -.036, top - y * px)), V(((a - w / 2) * px, -.036, top - y * px))]                # mesmo com o empeno de 6 mm
            word.solid(c, [(0, 1, 2, 3)], [[(a * .01, 1 - .4 / 8), (x * .01, 1 - .4 / 8), (x * .01, 1 - .3 / 8), (a * .01, 1 - .3 / 8)]])
    ob = B.finish(word, name + "_texto")
    for p in ob.data.polygons:
        if p.normal.y > 0: p.flip()
    print("PLACA", name, round(half, 3))


def post():
    """Estaca das placas, com um braco para o lampiao."""
    random.seed(8)
    g, p = S.Mesh(), lambda x, z: V((x, .16, z))
    g.tube([p(.03, -2.4), p(.01, .2), p(0, 1.6), p(-.02, 3.02), p(-.02, 3.06)], [.150, .135, .125, .115, .085], 1, n=8)
    g.coil(p(0, 2.62), V((0, 0, 1)), .128, .022, 4, .044)
    g.coil(p(.01, .34), V((0, 0, 1)), .142, .022, 3, .044)
    g.beam([p(.10, 2.86), p(-.78, 2.92)], (.085, .085), 3)
    g.beam([p(-.06, 2.40), p(-.517, 2.90)], (.065, .065), 1)  # a ponta entra na viga
    S.painted(B.finish(g, "estaca"))


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("menu")
    for i, ch in enumerate("SALTWICK"):
        (oar if ch == "I" else lambda n, s: letter(n, ch, s))("letra_%d" % i, 20 + i)
    for i, (t, seed) in enumerate((("JOGAR", 0), ("AMIGOS", 5), ("PERSONAGEM", 1), ("OPÇÕES", 2), ("SAIR", 3))):
        sign("placa_%d" % i, t, seed)
    post()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(B.ROOT, "menu.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "menu.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK menu")
