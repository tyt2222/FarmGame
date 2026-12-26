"""Gera game/assets/houses/<nome>.glb: as casas dos moradores (ver docs/npcs.md): as palafitas da Marina Cole, do Grandpa Jonah e do Rook,
e as casas no chao dos Barlow, da Granny Cecily com o Jake, do Ben Hale, da Lia Hart, do Toby Wren, da Bea Salter, da Tess Smokewell, do Otto Brandt, da Lorraine Pike, da Dra. Helen Moss, a capela do Father Ignatius, a taverna da Jo Marsh e o casarao do Mayor Abel Thorne.
Uso: python tools/dev.py modelo casas (ou so uma: casas/cecily). Direto: blender -b --factory-startup -P tools/build_houses.py -- cecily

Aqui ficam as medidas (HOMES) e a montagem (house); as pecas estao em tools/houses/, um arquivo por morador.

Cada casa tem a origem no meio da frente do piso, na altura do piso; o mar fica em -Y (+Z no Godot) e a casa em +Y.
<nome> (estrutura, driftwood), <nome>_paredes, _oitao, _piso, _estacas (driftwood), _telhado, _beiral, _janela e _objetos
(props). Ver HouseBuilder em house_builder.gd. <nome>_int_* e o interior (outra dimensao, maior que a casa): origem na soleira da porta,
sala em +Y. As medidas de cada casa estao em HOMES; use() as poe nas variaveis do modulo antes de montar.
"""
import math, os, random, sys
import bmesh
import bpy
from mathutils import Matrix, Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fish_shapes import PIKE, PIKE_FINS
import fish_model
import build_boat as B
import build_shore as S
import build_town as T

P = lambda x, y, z: V((x, y, z))
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))

STEP, RUN, STEPS = .2, .27, 6     # escada do lado +X, descendo para fora
STAIR_Y = (.2, .95)
ROWS = (2, 4, 5, 0, 4, 2)          # fileiras de madeira das paredes
HOMES = {
    # FW, FD: meia largura e fundo do piso; W, Y0, Y1: meia largura do corpo, parede da frente e do fundo (a frente e a
    # varanda); EAVE, RIDGE: beiral e cumeeira; DOOR: de x a x e altura; janelas (meio, meia largura, de z a z);
    # cores (fileiras de props.png) da porta, venezianas e telhado; LEAN: a casa entorta para o lado (m por m de altura).
    "marina": dict(FW=2.2, FD=4.4, W=1.85, Y0=1.45, Y1=4.3, EAVE=2.05, RIDGE=3.0, DOOR=(-.45, .45, 1.9),
                   WIN_FRONT=(1.05, .32, 1.0, 1.6), WIN_SIDE=(2.85, .34, 1.0, 1.6), WIN_BACK=(-.6, .26, 1.0, 1.6),
                   PAINT=5, ROOF=(4, 1, .07), LEAN=0.0, RW=2.8, RD=5.0, RH=2.6, FINISH="azul"),
    "jonah": dict(FW=1.95, FD=3.9, W=1.6, Y0=1.25, Y1=3.8, EAVE=1.95, RIDGE=2.75, DOOR=(-.42, .42, 1.85),
                  WIN_FRONT=(.98, .26, 1.0, 1.55), WIN_SIDE=(2.55, .3, 1.0, 1.55), WIN_BACK=(.5, .24, 1.0, 1.55),
                  PAINT=6, ROOF=(1, 4, .12), LEAN=.03, RW=2.6, RD=4.6, RH=2.5, FINISH="verde"),
    # Rook: telhado de uma agua so (SHED, alto do lado -X), escotilhas redondas (meio, raio, altura) no lugar das janelas
    "rook": dict(FW=2.1, FD=4.2, W=1.7, Y0=1.35, Y1=4.0, EAVE=1.95, RIDGE=2.85, DOOR=(-.42, .42, 1.85), SHED=True,
                 PORTS=((1.0, .2, 1.35), (2.7, .2, 1.45), (2.7, .22, 1.6), (-.5, .2, 1.4)),
                 PAINT=3, ROOF=(1, 3, .15), RW=2.7, RD=4.8, RH=2.6),
    # Barlow: casa de familia no chao (KIND cottage): fundacao de pedra, varanda com telhado proprio, paredes de tabua
    # pintada (creme), telhado de telha com janela de sotao no oitao da frente e chamine de pedra
    "barlow": dict(KIND="cottage", FW=2.5, FD=6.4, W=2.5, Y0=1.7, Y1=6.4, EAVE=2.55, RIDGE=4.45, DOOR=(-.5, .5, 2.0),
                   ROOF_Y=(1.3, 6.8), WIN_FRONT=((-1.45, .36, 1.0, 1.6), (1.45, .36, 1.0, 1.6)), WIN_SIDE=(4.0, .38, 1.0, 1.6),
                   WIN_BACK=(1.2, .3, 1.0, 1.6), ATTIC=(.3, 3.1, 3.7), PAINT=5, ROOF=(4, 3, .06), RW=3.6, RD=6.4, RH=2.7, FINISH="azul", PORCH_Z=(1.8, 2.05)),
    # Granny Cecily e Jake: cumeeira de lado a lado (RIDGE_Y), a agua da frente desce por cima da varanda e tem o sotao do
    # Jake saindo dela (DORMER: meio, meia largura, y da frente, altura da parede, inclinacao); WIN_RIGHT/LEFT sao dos oitoes
    "cecily": dict(KIND="cecily", FW=2.6, FD=5.6, W=2.6, Y0=1.55, Y1=5.6, EAVE=2.55, RIDGE=4.5, DOOR=(-.5, .5, 2.0), RIDGE_Y=3.2,
                   PITCH=.75, OVER=.4, DORMER=(-.95, .68, .95, 3.9, .8), WIN_FRONT=((-1.5, .38, 1.0, 1.6), (1.5, .38, 1.0, 1.6)),
                   WIN_RIGHT=((2.6, .36, 1.0, 1.6), (3.05, .27, 3.1, 3.5)), WIN_LEFT=((4.2, .36, 1.0, 1.6),),
                   WIN_BACK=(.9, .34, 1.0, 1.6), PAINT=3, ROOF=(6, 2, .02), RW=3.6, RD=6.2, RH=2.7, FINISH="ocre"),
    # Ben Hale: corpo estreito de telhado ingreme e madeira sem pintura (PLANKS), com a oficina aberta do lado +X
    # (WING: ate que x, y da frente e do fundo, beiral e cumeeira)
    "ben": dict(KIND="ben", FW=1.8, FD=5.2, W=1.8, Y0=1.4, Y1=5.2, EAVE=2.4, RIDGE=4.2, DOOR=(-.45, .45, 2.05), ROOF_Y=(1.0, 5.6),
                WIN_FRONT=(), WIN_SIDE=(2.75, .34, 1.0, 1.6), WIN_BACK=(.6, .3, 1.0, 1.6),
                ATTIC=None, PLANKS=(2, 4, 5, 4, 2), WING=(4.7, 1.7, 4.9, 2.18, 3.14), PAINT=5, ROOF=(5, 1, .06),
                RW=3.1, RD=5.6, RH=2.7, FINISH="madeira"),
    # Lia Hart: celeiro de telhado quebrado (KNEE: x e z do joelho), janelao LOFT na frente e terraco ANNEX (ate que x e y)
    "lia": dict(KIND="lia", FW=2.3, FD=5.7, W=2.3, Y0=1.5, Y1=5.7, EAVE=2.3, RIDGE=4.55, KNEE=(1.5, 3.7), DOOR=(-.45, .45, 2.05),
                ROOF_Y=(1.12, 6.08), WIN_FRONT=((-1.42, .32, 1.0, 1.6), (1.42, .32, 1.0, 1.6)), WIN_SIDE=(4.3, .36, 1.0, 1.6),
                WIN_BACK=(0, .4, 1.0, 1.6), LOFT=(0, .85, 2.5, 3.5), ANNEX=(4.8, 3.4), PAINT=6, ROOF=(3, 4, .06),
                RW=3.6, RD=6.0, RH=2.8, FINISH="madeira"),
    # Toby Wren: pedra caiada, cumeeira de lado entre duas empenas
    "toby": dict(KIND="toby", FW=2.3, FD=4.9, W=2.3, Y0=1.5, Y1=4.9, EAVE=2.3, RIDGE=3.9, DOOR=(-.45, .45, 2.0),
                 WIN_FRONT=((-1.4, .34, 1.0, 1.6), (1.4, .34, 1.0, 1.6)), WIN_RIGHT=(2.9, .36, 1.0, 1.6), WIN_LEFT=(3.2, .36, 1.0, 1.6), WIN_BACK=(.5, .36, 1.0, 1.6),
                 PAINT=4, ROOF=(1, 2, .12), INNER_ROWS=(0,),
                 RW=3.2, RD=5.4, RH=2.7),
    # Bea Salter: baixa e comprida, telhado de palha de quatro aguas (EAVE: a beirada); PANS: canto e tamanho dos tanques de sal, e de um ao outro
    "bea": dict(KIND="bea", FW=3.0, FD=4.3, W=3.0, Y0=1.3, Y1=4.3, EAVE=2.18, RIDGE=3.6, DOOR=(-.45, .45, 2.05),
                WIN_FRONT=((-1.65, .4, 1.0, 1.6), (1.65, .4, 1.0, 1.6)), WIN_SIDE=(2.8, .36, 1.0, 1.6), WIN_BACK=(.8, .36, 1.0, 1.6),
                PANS=(6.55, -6.2, 1.8, 2.1, 3.0), PAINT=5, ROOF=(7, 3, .12), INNER_ROWS=(0,), RW=3.6, RD=5.0, RH=2.5),
    # Tess Smokewell: pedra bruta, alta e estreita; VENT: respiro das empenas (meia largura, de z a z); STACK: y da chamine;
    # SHED_SIDE: puxadinho dos peixes (ate que x, de y a y)
    "tess": dict(KIND="tess", FW=2.0, FD=5.0, W=2.0, Y0=1.4, Y1=5.0, EAVE=2.35, RIDGE=4.5, DOOR=(-.45, .45, 2.05), ROOF_Y=(1.0, 5.4),
                 WIN_FRONT=((1.3, .3, 1.0, 1.6),), WIN_SIDE=(2.1, .28, 1.0, 1.6), WIN_BACK=(.5, .34, 1.0, 1.6), VENT=(.3, 2.95, 3.5),
                 STACK=3.75, SHED_SIDE=(3.95, 1.85, 4.7), PAINT=3, ROOF=(2, 1, .12), INNER_ROWS=(0, 2, 4), RW=3.4, RD=5.4, RH=2.7),
    # Otto Brandt: a forja aberta ocupa a varanda (0 a Y0) debaixo do mesmo telhado; casa de pedra atras
    "otto": dict(KIND="otto", FW=2.7, FD=5.7, W=2.7, Y0=2.6, Y1=5.7, EAVE=2.5, RIDGE=4.4, DOOR=(-.45, .45, 2.05), ROOF_Y=(-.4, 6.1),
                 WIN_FRONT=((1.3, .3, 1.0, 1.6),), WIN_SIDE=(3.65, .32, 1.0, 1.6), WIN_BACK=(.6, .36, 1.0, 1.6),
                 PAINT=2, ROOF=(4, 2, .16), RW=3.4, RD=5.4, RH=2.7),
    # Lorraine Pike: sobrado. Loja de pedra recuada (Y0) e o andar de cima (piso em FLOOR2, frente em YU) por cima da varanda
    "lorraine": dict(KIND="lorraine", FW=2.7, FD=4.7, W=2.7, Y0=1.3, Y1=4.7, YU=.2, FLOOR2=2.6, EAVE=4.7, RIDGE=6.5, DOOR=(-.45, .45, 2.05),
                     ROOF_Y=(-.2, 5.1), WIN_FRONT=((-1.65, .4, 1.0, 1.6), (1.65, .4, 1.0, 1.6)), WIN_SIDE=(3.0, .34, 1.0, 1.6),
                     WIN_BACK=(.9, .36, 1.0, 1.6), WIN_UP=((-1.45, .36, 3.45, 4.15), (1.45, .36, 3.45, 4.15)), WIN_LOFT=(0, .26, 5.1, 5.6),
                     WIN_SIDE_UP=(2.45, .36, 3.45, 4.15), WIN_BACK_UP=(-.9, .36, 3.45, 4.15), PAINT=4, ROOF=(3, 4, .3), INNER_ROWS=(0,),
                     RW=3.6, RD=6.2, RH=2.7, FINISH="azul"),
    # Dra. Helen Moss: dois andares, telhado de quatro aguas (EAVE: o beiral), sacada e laboratorio de vidro (LAB, em helen.py)
    "helen": dict(KIND="helen", FW=2.6, FD=5.4, W=2.6, Y0=1.3, Y1=5.4, EAVE=4.62, RIDGE=6.2, DOOR=(-.45, .45, 2.05),
                  WIN_FRONT=((-1.62, .36, 1.0, 1.6), (1.62, .36, 1.0, 1.6)), WIN_UP=((0, .42, 2.86, 4.1), (-1.68, .34, 3.25, 3.95), (1.68, .34, 3.25, 3.95)),
                  WIN_LEFT=((3.3, .36, 1.0, 1.6), (3.3, .36, 3.25, 3.95)), WIN_RIGHT=((3.3, .36, 3.25, 3.95),),
                  WIN_BACK=((-1.1, .36, 1.0, 1.6), (1.1, .36, 1.0, 1.6), (0, .36, 3.25, 3.95)), PAINT=6, ROOF=(2, 1, .12), INNER_ROWS=(0,),
                  RW=3.6, RD=6.2, RH=2.7, FINISH="verde"),
    # Father Ignatius: capela de reboco (ate NAVE) com a casinha de tijolo atras (COT: beiral e cumeeira); GLASS: meio dos vitrais;
    # BEDS: canteiros da horta. Dentro, PEWS: bancos e SCREEN: o biombo entre a nave e o quarto. Porta e telhas nas texturas novas
    "ignatius": dict(KIND="ignatius", FW=2.3, FD=9.1, W=2.3, Y0=1.4, Y1=9.1, NAVE=6.4, EAVE=2.9, RIDGE=4.9, COT=(2.2, 3.5), DOOR=(-.45, .45, 2.05),
                     ROOF_Y=(1.75, 6.8), GLASS=(3.09, 4.87), BEDS=(3.1, 4.6, 6.1), WIN_BACK=(.6, .36, 1.0, 1.6), PAINT=7, ROOF=(0, 1, .2), LINING=1,
                     RW=3.4, RD=8.8, RH=2.9, PEWS=(1.45, 2.4, 3.35), SCREEN=5.6),
    # Jo Marsh: taverna. Pedra ate FLOOR2, andar de cima de enxaimel saindo ate YU, cumeeira de lado a lado (PITCH) e empena
    # cruzada na frente (CROSS, em jo.py); GARDEN: mesas de barril la fora; TABLES: mesas do salao (meio, largura, fundo)
    "jo": dict(KIND="jo", FW=3.1, FD=6.6, W=3.1, Y0=1.6, Y1=6.6, YU=.1, FLOOR2=2.6, EAVE=4.6, RIDGE=6.9, PITCH=2.3 / 3.25, DOOR=(-.45, .45, 2.05),
               GARDEN=((4.75, 1.5), (4.75, 5.3)), TABLES=(((-1.85, 1.25), .8, 1.1), ((-1.3, 3.35), .8, 1.1)), PAINT=6, ROOF=(4, 5, .25), LINING=4,
               RW=3.6, RD=6.2, RH=2.7),
    # Mayor Abel Thorne: casarao de tijolo de dois andares, telhado de quatro aguas, portico e alas (PORTICO e WINGS, em abel.py)
    "abel": dict(KIND="abel", FW=3.3, FD=7.2, W=3.3, Y0=1.8, Y1=7.2, EAVE=5.1, RIDGE=7.0, DOOR=(-.45, .45, 2.05),
                 WIN_FRONT=((-1.8, .4, .85, 1.75), (1.8, .4, .85, 1.75)), WIN_UP=((0, .42, 2.86, 4.1), (-1.8, .38, 3.35, 4.15), (1.8, .38, 3.35, 4.15)),
                 WIN_SIDE=((3.3, .36, 3.35, 4.15), (5.6, .36, 3.35, 4.15)), WIN_BACK=((-1.9, .4, .85, 1.75), (1.9, .4, .85, 1.75), (-1.9, .38, 3.35, 4.15), (0, .38, 3.35, 4.15), (1.9, .38, 3.35, 4.15)),
                 PAINT=7, ROOF=(0, 1, .14), LINING=1, RW=3.6, RD=6.2, RH=2.7),
}


def use(name):
    """Poe as medidas da casa nas variaveis do modulo (as funcoes abaixo leem delas)."""
    h = HOMES[name]
    globals().update(SHED=False, LEAN=0.0, KIND="palafita", PLANKS=(0,), LINING=2, INNER_ROWS=(2, 4, 5, 4, 2), FINISH=None)
    globals().update(h)
    globals().update(SLOPE=(h["RIDGE"] - h["EAVE"]) / h["W"], SLOPE2=(h["RIDGE"] - h["EAVE"]) / (2 * h["W"]),
                     ROOF_Y=h.get("ROOF_Y", (-.35, h["Y1"] + .45)))


def house(name, rnd, things):
    use(name)
    parts = ("estrutura", "paredes", "oitao", "piso", "telhado", "beiral", "janela", "porta", "objetos")
    m = {k: S.Mesh() for k in parts + (("pedra",) if KIND != "palafita" else ("estacas",))}
    g = m["estrutura"]
    globals()["LEAF"] = m["porta"]
    globals()["DARK"] = m["escuro"] = S.Mesh()
    globals()["FISH_MESH"] = m["t_fish"] = S.Mesh()
    if KIND == "cottage":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(g)
        cottage_body(m, rnd)
        roof(m, rnd)
        chimney(m["pedra"], rnd, -1.35, Y1 - 1.3)
        porch(m, rnd)
        things(g, m["objetos"], rnd)
    elif KIND == "cecily":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(g)
        cecily_body(m, rnd)
        cecily_roof(m, rnd)
        dormer(m, rnd)
        stone_stack(m["pedra"], rnd, 4.4)
        cecily_porch(m, rnd)
        things(g, m["objetos"], rnd)
    elif KIND == "ben":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(g)
        cottage_body(m, rnd)
        roof(m, rnd)
        chimney(m["pedra"], rnd, -.95, Y1 - 1.1)
        workshop(m, rnd)
        bow(g, m["objetos"])
        rails(g)
        things(g, m["objetos"], rnd)
    elif KIND == "lia":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(g)
        lia_body(m, rnd)
        barn_roof(m, rnd)
        terrace(m, rnd)
        things(g, m["objetos"], rnd)
    elif KIND == "toby":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(m["pedra"])
        toby_body(m, rnd)
        toby_wall(m, rnd)
        chimney(m["pedra"], rnd, W - .42, (Y0 + Y1) / 2)
        things(g, m["objetos"], rnd)
    elif KIND == "bea":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(m["pedra"])
        bea_body(m, rnd)
        thatch(m, rnd)
        rails(g)
        salt_pans(m, rnd)
        things(g, m["objetos"], rnd)
    elif KIND == "tess":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(m["pedra"])
        tess_body(m, rnd)
        roof(m, rnd)
        ridge_vent(m)
        big_stack(m["pedra"], rnd)
        fish_shed(m, rnd)
        rails(g)
        things(g, m["objetos"], rnd)
    elif KIND == "otto":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["pedra"], rnd)
        sill(m["pedra"])
        otto_body(m, rnd)
        toby_wall(m, rnd)
        forge(m, rnd)
        roof(m, rnd)
        things(g, m["objetos"], rnd)
        otto_yard(m, rnd)
    elif KIND == "lorraine":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(m["pedra"])
        lorraine_body(m, rnd)
        roof(m, rnd)
        chimney(m["pedra"], rnd, -1.3, 3.5)
        things(g, m["objetos"], rnd)
    elif KIND == "helen":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(g)
        helen_body(m, rnd)
        helen_porch(m, rnd)
        lab(m, rnd)
        hip_roof(m, rnd)
        chimney(m["pedra"], rnd, -1.3, 4.3)
        things(g, m["objetos"], rnd)
    elif KIND == "ignatius":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        m["pedra"].beam([P(0, -.02, -.06), P(0, Y0 + .05, -.06)], (2 * W + .06, .11), 4, up=Z)
        floor(tex(m, "lajota"), -W - .03, W + .03, -.02, Y0 + .02, 0)
        sill(m["pedra"])
        facade(m, rnd)
        nave(m, rnd)
        door(m["janela"])
        roof(m, rnd)
        cottage_roof(m, rnd)
        porch_hood(m, rnd)
        toby_wall(m, rnd)
        things(g, m["objetos"], rnd)
    elif KIND == "jo":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        porch_floor(m["piso"], rnd)
        sill(m["pedra"])
        tavern_body(m, rnd)
        tavern_porch(m, rnd)
        tavern_roof(m, rnd)
        tavern_stack(m)
        things(g, m["objetos"], rnd)
    elif KIND == "abel":
        foundation(m["pedra"], rnd)
        front_steps(m["pedra"], rnd)
        m["pedra"].beam([P(0, -.02, -.06), P(0, Y0 + .05, -.06)], (2 * W + .06, .11), 4, up=Z)
        floor(tex(m, "xadrez"), -W - .03, W + .03, -.02, Y0 + .02, 0)
        sill(m["pedra"])
        abel_body(m, rnd)
        wings(m, rnd)
        hip_roof(m, rnd)
        portico(m, rnd)
        abel_stacks(m)
        things(g, m["objetos"], rnd)
    else:
        stilts(g, m["piso"], m["estacas"], rnd)
        (shed_frame if SHED else frame)(g)
        railing(g)
        stairs(g)
        (shed_body if SHED else body)(m, rnd)
        (shed_roof if SHED else roof)(m, rnd)
        things(g, m["objetos"], rnd)
    PLANTS.clear()
    SOIL.clear()
    if KIND == "cecily":
        cecily_dress(m["janela"], g, m["objetos"], rnd)
    elif KIND == "ben":
        ben_dress(m["objetos"], rnd)
    elif KIND == "lia":
        lia_dress(m["objetos"], rnd)
    elif KIND == "toby":
        toby_dress(m["objetos"], rnd)
    elif KIND == "bea":
        bea_dress(m["objetos"], rnd)
    elif KIND == "tess":
        tess_dress(m["objetos"], rnd)
    elif KIND == "otto":
        otto_dress(m["objetos"], rnd)
    elif KIND == "lorraine":
        lorraine_dress(m["objetos"], rnd)
    elif KIND == "helen":
        helen_dress(m["objetos"], rnd)
    elif KIND == "ignatius":
        ignatius_dress(m, rnd)
    elif KIND == "jo":
        jo_dress(m, rnd)
    elif KIND == "abel":
        abel_dress(m, rnd)
    else:
        dress(name, g, m["objetos"], rnd)
    potted(name)
    for c in SOIL:   # terra por cima da borda do vaso (a borda e fechada): madeira escura da casa
        g.tube([c, c + Z * .008], [.135, .135], 3, n=10)
    if LEAN:  # casa velha: tudo acima do piso pende para um lado (as estacas e o piso continuam no prumo)
        for k, mesh in m.items():
            if k in ("estacas", "piso", "pedra"): continue
            for v in mesh.bm.verts:
                if v.co.z > 0:
                    v.co.x += LEAN * v.co.z
    m = {k: mesh for k, mesh in m.items() if len(mesh.bm.verts)}   # casa de pedra nao tem oitao de tabua
    every = list(m.values())
    for k, mesh in m.items():
        ob = B.finish(mesh, name if k == "estrutura" else name + "_" + k, [o for o in every if o is not mesh])
        S.mark(ob)
        if k == "porta":  # a origem fica na dobradica
            hinge = P(DOOR[0], Y0 - .02, 0)
            ob.data.transform(Matrix.Translation(-hinge))
            ob.location = hinge


# As pecas usam as medidas que use() poe aqui, por isso rodam neste mesmo espaco de nomes.
for _part in ("stilts", "style", "interior", "food", "objects", "furniture", "surfaces", "ironwork", "oficina", "salvage", "craft", "trunk", "rod", "wreck", "cottage", "marina", "jonah", "rook", "barlow", "cecily", "ben", "lia", "toby", "bea", "tess", "otto", "lorraine", "helen", "ignatius", "jo", "abel"):
    _file = os.path.join(os.path.dirname(os.path.abspath(__file__)), "houses", _part + ".py")
    with open(_file, encoding="utf-8") as _fh:
        exec(compile(_fh.read(), _file, "exec"), globals())

# casa: (enfeites, salas, quantos sorteios pular em rnd e em random). Os sorteios guardam a cara que cada casa ja tinha
# quando todas saiam de uma vez; casa nova usa 0, 0 e pode trocar a semente a vontade.
BUILD = {
    "marina": (marina_things, (marina_inside,), 0, 0),
    "jonah": (jonah_things, (jonah_inside,), 4390, 1704),
    "rook": (rook_things, (rook_inside,), 9145, 3370),
    "barlow": (barlow_things, (barlow_inside,), 11169, 4434),
    "cecily": (cecily_things, (cecily_inside, cecily_attic), 20133, 7842),
    "ben": (ben_things, (ben_inside,), 0, 0),
    "lia": (lia_things, (lia_inside,), 0, 0),
    "toby": (toby_things, (toby_inside,), 0, 0),
    "bea": (bea_things, (bea_inside,), 0, 0),
    "tess": (tess_things, (tess_inside,), 0, 0),
    "otto": (otto_things, (otto_inside,), 0, 0),
    "lorraine": (lorraine_things, (lorraine_inside, lorraine_upstairs), 0, 0),
    "helen": (helen_things, (helen_inside, helen_upstairs), 0, 0),
    "ignatius": (ignatius_things, (ignatius_inside,), 0, 0),
    "jo": (jo_things, (jo_inside, jo_upstairs), 0, 0),
    "abel": (abel_things, (abel_inside, abel_upstairs), 0, 0),
}


def build(name):
    things, rooms, skip, skip_global = BUILD[name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("houses")
    SPECIES.clear()
    load_species()
    rnd = random.Random(53)
    random.seed(53)
    for r, n in ((rnd, skip), (random, skip_global)):
        for _ in range(n): r.getrandbits(32)
    house(name, rnd, things)
    for room_ in rooms: room_(rnd)
    out = os.path.join(B.ROOT, "..", "game", "assets", "houses", name + ".glb")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK " + name)


if __name__ == "__main__":
    for name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else BUILD):
        build(name)
