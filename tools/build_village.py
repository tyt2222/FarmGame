"""Gera game/assets/village.glb: o que faz a vila parecer vila (portal, fonte, postes, bancos, cercas, muretas, bandeirinhas...).
Uso: python tools/dev.py modelo vila

Cada peca tem a origem no chao, com a frente em -Y (+Z no Godot), e se chama <peca>_<material>: ver KINDS em village.gd, que
tambem diz onde cada uma fica. cerca e mureta sao modulos de 1 m ao longo de X; bandeirinhas tem 9 m, entre dois postes.
"""
import math, os, random, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S
import build_menu as M
import build_houses as H

P, X, Y, Z = H.P, H.X, H.Y, H.Z
SPAN, LAMP = 9.0, 2.75      # bandeirinhas: comprimento e altura em que prendem no poste


class Parts(dict):
    """Malhas de uma peca, criadas quando usadas."""
    def __missing__(self, k):
        self[k] = S.Mesh()
        return self[k]


def ring(r, z, n=8, turn=.0):
    return [P(r * math.cos(turn + 2 * math.pi * k / n), r * math.sin(turn + 2 * math.pi * k / n), z) for k in range(n)]


def fonte(m, rnd):
    """Tanque de oito lados, coluna com a taca e o peixe de cobre em cima. A agua (agua: parada, jato: caindo) e o fountain.gdshader."""
    st, mt = m["pedra"], H.tex(m, "metais")
    t = math.pi / 8
    st.loft([ring(1.4, -.3, 8, t), ring(1.36, .46, 8, t), ring(1.12, .46, 8, t), ring(1.1, .12, 8, t)], 0)
    # a borda e um aro, sem tampa: por dentro dela se ve a agua
    sheet(st, [ring(r, z, 8, t) for r, z in ((1.47, .44), (1.47, .57), (1.05, .57), (1.05, .4), (1.47, .44))],
          lambda k, i, p: (i * .72, H.tv(4, (.1, .3, .9, .7, .1)[k])))
    st.loft([ring(1.56, -.36, 8, t), ring(1.56, .09, 8, t), ring(1.3, .09, 8, t)], 4)
    for k in range(8):       # pilastras nas quinas
        a = t + k * math.pi / 4
        d = P(math.cos(a), math.sin(a), 0)
        st.beam([d * 1.37, d * 1.37 + Z * .45], (.2, .12), 2, up=d)
    st.tube([P(0, 0, z) for z in (.1, .3, .36, .5, .95, 1.1, 1.16)], [.36, .32, .2, .15, .13, .2, .24], 0, n=8)
    st.tube([P(0, 0, z) for z in (1.14, 1.2, 1.34, 1.42)], [.2, .42, .66, .7], 4, n=12)
    st.tube([P(0, 0, 1.41), P(0, 0, 1.52), P(0, 0, 1.6)], [.17, .13, .16], 2, n=8)
    c = P(0, 0, 1.98)
    H.fish(mt, c, (Z * .8 + X * .6).normalized(), -Y, .95, 3, 2, .16)
    mt.tube([P(-.05, 0, 1.58), P(-.12, .0, 1.74)], [.1, .05], 3, n=7)
    pts = ring(1.095, .125, 8, t)          # azulejo no fundo, que se ve pela agua
    H.slab(H.tex(m, "azulejo"), pts, .02)
    for z, radii in ((.42, (.05, .3, .55, .75, .88, 1.0, 1.12)), (1.434, (.05, .25, .48, .69))):
        sheet(m["agua"], [ring(r, z, 32) for r in radii], lambda k, i, p: (p.x, p.y))
    # a agua transborda da taca em cortina (o jogo abre os fios nela) e sai da boca do peixe
    fall = ((.69, 1.436), (.735, 1.425), (.775, 1.36), (.81, 1.22), (.84, 1.0), (.862, .72), (.88, .42))
    sheet(m["jato"], [ring(r, z, 32) for r, z in fall], lambda k, i, p: (i / 32, 1 - k / 6))
    a, n = P(.215, -.01, 2.26), 9
    path = [a + X * (.26 * k / n) + Z * (.5 * k / n - 1.33 * (k / n) ** 2) for k in range(n + 1)]
    hoop = lambda p, r: [p + P(r * math.cos(q * math.pi / 3), r * math.sin(q * math.pi / 3), 0) for q in range(6)]
    sheet(m["jato"], [hoop(p, .022 + .003 * k) for k, p in enumerate(path)], lambda k, i, p: (10 + i / 6, 1 - k / n))


def sheet(g, rows, uv):
    """Malha lisa por aneis fechados de pontos; uv(anel, ponto, lugar)."""
    n = len(rows[0])
    faces = [((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1)) for k in range(len(rows) - 1) for i in range(n)]
    g.solid([p for r in rows for p in r], [tuple(k * n + i % n for k, i in f) for f in faces], [[uv(k, i, rows[k][i % n]) for k, i in f] for f in faces])


def poste(m, rnd):
    """Poste de rua: fuste de ferro, dois ganchos para as bandeirinhas e o lampiao no alto."""
    mt, st = H.tex(m, "metais"), m["pedra"]
    st.beam([P(0, 0, -.3), P(0, 0, .16)], (.34, .34), 4, up=Y)
    mt.tube([P(0, 0, z) for z in (.15, .2, .34, .4, .46, 1.4, 1.46, 1.52, LAMP - .1, LAMP)], [.13, .12, .07, .09, .055, .045, .065, .042, .036, .05], 0, n=8)
    mt.tube([P(-.2, 0, LAMP - .14), P(0, 0, LAMP - .18), P(.2, 0, LAMP - .14)], .018, 0, n=5)
    mt.tube([P(0, 0, LAMP), P(0, 0, LAMP + .05), P(0, 0, LAMP + .09)], [.05, .14, .12], 0, n=6)
    m["luz"].tube([P(0, 0, LAMP + .09), P(0, 0, LAMP + .42)], [.1, .15], 0, n=6)
    for k in range(6):
        d = P(math.cos(k * math.pi / 3), math.sin(k * math.pi / 3), 0)
        mt.tube([d * .108 + Z * (LAMP + .08), d * .16 + Z * (LAMP + .43)], .014, 0, n=4)
    mt.tube([P(0, 0, LAMP + z) for z in (.42, .46, .58, .62, .68, .75)], [.21, .2, .07, .03, .045, .01], 0, n=6)


def banco(m, rnd):
    """Banco de praca: madeira grossa, bracos largos e encosto com o alto em arco. Senta-se olhando para -Y."""
    wd, wax = H.tex(m, "madeiras"), H.tex(m, "pintadas")
    for x in (-.69, .69):
        wd.beam([P(x, -.2, 0), P(x, -.2, .65)], (.1, .1), 6, up=X)
        wd.beam([P(x, .2, 0), P(x, .19, .43), P(x, .3, .9)], (.1, .096), 6, up=X)
        wd.beam([P(x, -.16, .385), P(x, .15, .385)], (.088, .07), 6, up=Z)
        wd.beam([P(x, -.16, .13), P(x, .16, .13)], (.07, .06), 6, up=Z)
        wax.beam([P(x, -.33, .645), P(x, -.25, .678), P(x, .22, .678)], (.15, .06), 6, up=Z)
    wd.beam([P(-.645, -.19, .345), P(.645, -.19, .345)], (.1, .05), 6, up=Y)
    for y in (-.135, .1): wax.beam([P(-.636, y, .43), P(.636, y, .43)], (.228, .07), 6, up=Z)
    n = P(0, -.974, .228)
    wax.beam([P(-.735, .158, .6), P(.735, .158, .6)], (.17, .05), 6, up=n)
    wax.beam([P(.76 * t, .214 + .045 * (1 - t * t), .8 + .1 * (1 - t * t)) for t in (-1, -.75, -.45, -.15, .15, .45, .75, 1)], (.19, .054), 6, up=n)


def canteiro(m, rnd):
    """Floreira de pedra, comprida."""
    st, so = m["pedra"], H.tex(m, "terra")
    for s in (-1, 1):
        st.beam([P(-.75, s * .3, .16), P(.75, s * .3, .16)], (.5, .14), 0, up=Y)
        st.beam([P(s * .672, -.24, .157), P(s * .672, .24, .157)], (.49, .14), 4, up=X)
        st.beam([P(-.8, s * .31, .43), P(.8, s * .31, .43)], (.2, .07), 4, up=Z)
        st.beam([P(s * .692, -.22, .427), P(s * .692, .22, .427)], (.2, .07), 4, up=Z)
    H.floor(so, -.62, .62, -.24, .24, .38)
    for k in range(4):
        H.sprout(P(-.45 + .3 * k, -.09 + .06 * (k % 2), .38), "flores_%d" % (k % 5), .85)
        H.sprout(P(-.36 + .26 * k, .13, .38), "folhagem", .4)


def cerca(m, rnd):
    H.POSTS[:] = [P(-.5, 0, 0), P(.5, 0, 0)]
    H.picket(m["objetos"], P(-.5, 0, 0), P(.5, 0, 0))


def mourao(m, rnd):
    paint = m["objetos"]
    paint.beam([P(0, 0, -.35), P(0, 0, 1.02)], (.13, .13), 0, up=X)
    paint.tube([P(0, 0, z) for z in (1.02, 1.06, 1.12, 1.17)], [.095, .095, .07, .01], 0, n=8)


def mureta(m, rnd):
    """Um metro de muro baixo de pedra solta, com a capa por cima."""
    st = m["pedra"]
    st.beam([P(-.5, 0, .1), P(.5, 0, .1)], (.74, .2), 2, up=Y)
    for z, cuts in ((-.12, (-.5, -.1, .5)), (.1, (-.5, .14, .5)), (.32, (-.5, -.2, .22, .5))):
        for a, b in zip(cuts, cuts[1:]):
            st.beam([P(a + .008, 0, z + rnd.uniform(-.004, .004)), P(b - .008, 0, z + rnd.uniform(-.004, .004))], (.205, .3 + rnd.uniform(0, .04)), rnd.choice((0, 2, 4)), up=Y)
    for a, b in ((-.5, .02), (.02, .5)): st.beam([P(a + .006, 0, .475), P(b - .006, 0, .475)], (.42, .1), rnd.choice((0, 4)), up=Z)


def pilar(m, rnd):
    st = m["pedra"]
    for k in range(4): st.beam([P(0, 0, -.3 + .27 * k), P(0, 0, -.036 + .27 * k)], (.42 + .02 * (k % 2),) * 2, (0, 4, 2, 0)[k], up=Y)
    st.beam([P(0, -.27, .82), P(0, .27, .82)], (.54, .1), 4, up=Z)
    st.tube([P(0, 0, z) for z in (.86, .92, 1.02, 1.12, 1.17)], [.1, .1, .15, .1, .02], 0, n=8)


def portal(m, rnd):
    """Entrada da vila: dois esteios em bases de pedra, telhadinho e a placa com o nome dos dois lados."""
    g, st, wd, rf = m["estrutura"], m["pedra"], H.tex(m, "madeiras"), H.tex(m, "telhas")
    w, top = 1.85, 3.2
    for s in (-1, 1):
        for k in range(3): st.beam([P(s * w, 0, -.3 + .27 * k), P(s * w, 0, -.036 + .27 * k)], (.5 + .02 * (k % 2),) * 2, (0, 4, 2)[k], up=Y)
        st.beam([P(s * w, -.31, .55), P(s * w, .31, .55)], (.62, .1), 4, up=Z)
        g.beam([P(s * w, 0, .58), P(s * w, 0, top)], (.2, .2), 3, up=Y)
        g.beam([P(s * w, .004, top - .72), P(s * (w - .62), .004, top - .1)], (.12, .12), 3, up=Y)
        H.lantern(m["objetos"], P(s * (w + .34), 0, top - .13), .1)
    g.beam([P(-w - .5, 0, top), P(w + .5, 0, top)], (.2, .22), 3, up=Y)
    for s in (-1, 1):
        for x in (-w, -.6, .6, w): g.beam([P(x, s * .02, top + .5), P(x, s * .52, top + .13)], (.08, .08), 3, up=X)
        n = P(0, s * .6, .8).normalized()
        u = P(0, -s * .8, .6).normalized()
        for k in range(3):
            q = P(0, s * .52, top + .2) + u * (.02 + .21 * k) + n * .012 * k
            x = -w - .62 - (.15 if k % 2 else 0)
            end = w + .62 - .006 * k - (.012 if s > 0 else 0)
            while x < w + .6:
                a, b = max(x, -end), min(x + .3, end)
                if b - a > .05: rf.beam([q + X * (a + .006), q + X * (b - .006)], (.27, .045), 0 if rnd.random() > .15 else 1, up=n)
                x += .3
    rf.tube([P(-w - .66, 0, top + .63), P(w + .66, 0, top + .63)], .08, 0, n=8)


def portal_sign():
    for n, s, t in (("portal_placa_1", 1, 0), ("portal_placa_2", -1, math.pi)):
        M.sign(n, "SALTWICK", 9)
        for k in (n, n + "_texto"):
            ob = bpy.data.objects[k]
            ob.location, ob.scale, ob.rotation_euler = (0, -.056 * s, 2.72), (1.75 if s > 0 else 1.72,) * 3, (0, 0, t)


def seta(m, rnd):
    """Placa de direcoes: peixe = pier, cruz = capela, farol = farol. As setas apontam para o lugar de verdade."""
    g, o, wd, mt = m["estrutura"], m["objetos"], H.tex(m, "madeiras"), H.tex(m, "metais")
    g.beam([P(0, 0, -.3), P(0, 0, 2.2)], (.13, .13), 3, up=Y)
    mt.tube([P(0, 0, z) for z in (2.2, 2.25, 2.33, 2.4)], [.09, .09, .07, .01], 1, n=8)
    for k, (d, row) in enumerate(((-math.pi / 2, 5), (math.radians(119), 4), (math.radians(-7), 6))):    # em graus do Blender
        z = 1.95 - .33 * k
        u = P(math.cos(d), math.sin(d), 0)
        n = Z.cross(u)
        c = n * .09 + Z * z
        wd.beam([c - u * .28, c + u * .62, c + u * .8], [(.25, .045), (.25, .045), (.02, .045)], row, up=n)
        for s in (-1, 1):
            q = c + u * .2 + n * s * .027
            if k == 0: H.fish(o, q, u, n * s, .36, 0, 0, .04)
            elif k == 1:
                mt.beam([q - u * .13, q + u * .13], (.04, .012), 4, up=n * s)
                mt.beam([q - u * .13 + u * .17 - Z * .07, q - u * .13 + u * .17 + Z * .07], (.04, .024), 4, up=n * s)
            else:
                for i in range(4): o.beam([q + u * (-.16 + .08 * i), q + u * (-.08 + .08 * i)], (.1 - .012 * i, .012), (0, 4)[i % 2], up=n * s)
                o.beam([q + u * .16, q + u * .21], (.05, .012), 3, up=n * s)


def bandeirinhas(m, rnd):
    te, o = H.tex(m, "tecidos"), m["objetos"]
    at = lambda t: P(SPAN * (t - .5), 0, LAMP - .16 - .75 * 4 * t * (1 - t) * .55)
    o.tube([at(k / 18) for k in range(19)], .011, 7, n=4)
    n = 24
    for k in range(n):
        c = at((k + .5) / n)
        w, h = .13, .27
        pts = [c + P(-w, .0, -.005), c + P(w, .0, -.005), c + P(rnd.uniform(-.02, .02), rnd.uniform(-.05, .05), -h)]
        row = (4, 0, 5, 3, 6)[k % 5]
        uv = [(k * .3, H.tv(row, .1)), (k * .3 + .17, H.tv(row, .1)), (k * .3 + .08, H.tv(row, .9))]
        o.solid([p - Y * .004 for p in pts], [(0, 1, 2)], [uv])
        o.solid([p + Y * .004 for p in pts], [(2, 1, 0)], [uv[::-1]])


def carroca(m, rnd):
    """Carrocinha de mao com verdura, barril e caixote."""
    g, o, wd, mt = m["estrutura"], m["objetos"], H.tex(m, "madeiras"), H.tex(m, "metais")
    for k in range(4): wd.beam([P(-.8, -.36 + .24 * k, .62), P(.8, -.36 + .24 * k, .62)], (.232, .05), (2, 3, 2, 1)[k], up=Z)
    for s in (-1, 1):
        for z in (.75, .93): wd.beam([P(-.8, s * .48, z), P(.8, s * .48, z)], (.16, .035), (1, 2)[z > .8], up=Y)
        g.beam([P(-.8, s * .4, .56), P(1.55, s * .4, .66)], (.07, .07), 3, up=Z)
        for x in (-.7, .7): g.beam([P(x, s * .51, .55), P(x, s * .51, 1.04)], (.07, .035), 3, up=Y)
        c = P(-.2, s * .6, .42)
        rim = [c + P(.42 * math.cos(a * math.pi / 8), 0, .42 * math.sin(a * math.pi / 8)) for a in range(16)]
        wd.tube(rim, .035, 1, n=6, closed=True)
        mt.tube([c + (q - c) * 1.09 for q in rim], .012, 0, n=4, closed=True)
        for a in range(4):
            d = P(math.cos(a * math.pi / 4), 0, math.sin(a * math.pi / 4)) * .4
            wd.beam([c - d + Y * .003 * a, c + d + Y * .003 * a], (.04, .03), 2, up=Y)
        wd.tube([c - Y * .06, c + Y * .06], .08, 1, n=8)
        g.beam([P(1.0, s * .3, 0), P(1.0, s * .33, .6)], (.06, .06), 3, up=X)
    g.beam([P(-.2, -.6, .42), P(-.2, .6, .42)], (.07, .07), 3, up=Z)
    g.beam([P(-.2, -.4, .52), P(-.2, .4, .52)], (.12, .12), 3, up=Z)
    H.barrel(g, P(-.5, .16, .645), .22, .56)
    H.crate(g, P(.35, -.14, .645), .62, .46, .24)
    for k in range(6): H.cabbage(o, P(.17 + .18 * (k % 3), -.24 + .2 * (k // 3), .78), .55)
    for k in range(5):
        q = P(-.14 + .03 * (k % 2), -.28 + .14 * k, .72)
        o.tube([q - Z * .07, q, q + Z * .06], [.05, .08, .04], 3, n=7)


def varal(m, rnd):
    """Varal com a roupa do dia."""
    g, o, te = m["estrutura"], m["objetos"], H.tex(m, "tecidos")
    for s in (-1, 1):
        g.beam([P(s * 1.7, 0, -.4), P(s * 1.7, 0, 1.85)], (.09, .09), 3, up=Y)
        g.beam([P(s * 1.7, -.3, 1.78), P(s * 1.7, .3, 1.78)], (.07, .07), 3, up=Z)
    for y, items in ((-.22, ((-1.0, .85, .95, 3), (.05, .5, .6, 0), (.95, .75, .8, 2))), (.22, ((-.8, .6, .7, 5), (.45, 1.1, .9, 7)))):
        line = lambda x: P(x, y, 1.79 - .1 * (1 - (x / 1.7) ** 2))
        o.tube([line(-1.7 + .34 * k) for k in range(11)], .009, 7, n=4)
        for x, w, h, row in items:
            n = max(2, round(w / .24))
            for k in range(n):
                c = line(x - w / 2 + w * (k + .5) / n) + Y * .005 * (k % 2)
                te.beam([c + Z * .012, c - Z * h * .5 + Y * .02, c - Z * h + Y * .035 * (1 if k % 2 else -1)], (w / n + .008, .014), row, up=Y, u0=0)
            for s in (-1, 1): g.beam([line(x + s * w * .42) - Z * .06, line(x + s * w * .42) + Z * .05], (.022, .045), 5, up=X)


def horta(m, rnd):
    """Canteiro de verduras com bordas de tabua."""
    wd, so, o = H.tex(m, "madeiras"), H.tex(m, "terra"), m["objetos"]
    for s in (-1, 1):
        wd.beam([P(-1.05, s * .46, .06), P(1.05, s * .46, .06)], (.3, .06), 3, up=Y)
        wd.beam([P(s * 1.0, -.43, .055), P(s * 1.0, .43, .055)], (.29, .06), 3, up=X)
    H.floor(so, -.98, .98, -.44, .44, .15)
    for k in range(4):
        x = -.72 + .48 * k
        H.cabbage(o, P(x, -.2, .15), .95)
        H.sprout(P(x, .22, .15), "muda_%d" % (k % 2), .95)


PROPS = (fonte, poste, banco, canteiro, cerca, mourao, mureta, pilar, portal, seta, bandeirinhas, carroca, varal, horta)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("village")
    H.use("abel")
    H.load_species()
    for make in PROPS:
        rnd = random.Random(11)
        random.seed(11)
        m = Parts()
        H.PLANTS.clear()
        make(m, rnd)
        every = list(m.values())
        for k, g in m.items():
            S.mark(B.finish(g, make.__name__ + "_" + k, [g_ for g_ in every if g_ is not g]))
        H.potted(make.__name__)
    portal_sign()
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "village.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK vila")
