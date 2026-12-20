"""Animacoes em loop. Rotacoes sao dadas em eixos do mundo (graus): X=flexao, Y=abrir braco, Z=girar."""
import math
import bpy
from mathutils import Matrix, Vector
from rig import ARM_DIR

FPS = 30


def set_pose(rig, rots, root=(0, 0, 0), frame=1, key=True):
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        r = rots.get(pb.name, (0, 0, 0))
        X, Y, Z = (Matrix.Rotation(math.radians(a), 3, ax) for a, ax in zip(r, "XYZ"))
        R = Z @ Y @ X
        if pb.name.startswith("upperarm"):
            R = X @ Y @ Z  # abaixa primeiro, balanca depois
        elif pb.name.startswith("forearm"):  # X dobra o cotovelo (negativo = para frente)
            sd = 1 if pb.name.endswith("L") else -1
            R = Y @ Matrix.Rotation(math.radians(r[0] * sd), 3, Vector((-sd * ARM_DIR.z, 0, ARM_DIR.x)))
        M = pb.bone.matrix_local.to_3x3()
        q = (M.inverted() @ R @ M).to_quaternion()
        if q.w < 0: q.negate()
        pb.rotation_quaternion = q
        if key: pb.keyframe_insert("rotation_quaternion", frame=frame)
        if pb.name == "pelvis":
            pb.location = M.inverted() @ Vector(root)
            if key: pb.keyframe_insert("location", frame=frame)


def arms(l=(0, 26, 0), r=None, fl=(-14, 0, 0), fr=None):
    """Y positivo abaixa o braco esquerdo; o direito e espelhado."""
    r = r or l
    fr = fr or fl
    m = lambda a: (a[0], -a[1], -a[2])
    return {"upperarm.L": l, "upperarm.R": m(r), "forearm.L": fl, "forearm.R": m(fr)}


def curve(*keys):
    """Curva periodica (fase 0..1) que passa pelas chaves, sem exigir simetria entre ida e volta."""
    n = len(keys)
    def f(p):
        p %= 1
        for i in range(n):
            a, b = keys[i], keys[(i + 1) % n]
            t1 = b[0] + (1 if i == n - 1 else 0)
            q = p + (1 if p < a[0] else 0)
            if a[0] <= q <= t1: break
        z, c = keys[i - 1], keys[(i + 2) % n]
        h = t1 - a[0]
        slope = lambda k0, k1, k2: (k2[1] - k0[1]) / (((k1[0] - k0[0]) % 1) + ((k2[0] - k1[0]) % 1))
        m0, m1, t = slope(z, a, b) * h, slope(a, b, c) * h, (q - a[0]) / h
        return (2 * t ** 3 - 3 * t * t + 1) * a[1] + (t ** 3 - 2 * t * t + t) * m0 + (3 * t * t - 2 * t ** 3) * b[1] + (t ** 3 - t * t) * m1
    return f


# fase 0 = calcanhar esquerdo toca o chao. Negativo = para frente (coxa, braco, cotovelo); joelho positivo dobra.
WALK = dict(
    hip=curve((0, -25), (.12, -20), (.30, 0), (.50, 21), (.62, 12), (.76, -18), (.89, -29)),
    knee=curve((0, 5), (.12, 17), (.30, 7), (.50, 16), (.63, 52), (.76, 46), (.90, 10)),
    foot=curve((0, -15), (.09, 2), (.30, -7), (.50, 17), (.63, 22), (.78, -2), (.90, -13)),
    swing=curve((0, -24), (.22, -8), (.50, 19), (.66, 13), (.86, -14)),
    open=curve((0, 13), (.50, 5)), elbow=curve((.06, -40), (.56, -10)), cross=curve((.04, 20), (.54, 0)),
    adduct=2, lean=3, yaw=6, twist=9, roll=3.5, sway=.016, hop=0, nod=1.5, stance=.45)
RUN = dict(
    hip=curve((0, -40), (.12, -26), (.24, 4), (.38, 36), (.50, 30), (.66, -22), (.84, -58)),
    knee=curve((0, 20), (.11, 40), (.24, 27), (.38, 8), (.52, 62), (.66, 102), (.82, 70), (.93, 26)),
    foot=curve((0, -4), (.11, -16), (.24, -8), (.38, 30), (.54, 34), (.72, 4), (.88, -10)),
    swing=curve((0, -50), (.20, -30), (.44, 44), (.60, 52), (.80, 0)),
    open=curve((0, 16), (.30, 2), (.56, -10), (.80, 4)), elbow=curve((.04, -88), (.30, -62), (.58, -22), (.80, -58)),
    cross=curve((0, 44), (.30, 12), (.56, -6), (.80, 14)),
    adduct=5, lean=19, yaw=10, twist=17, roll=5, sway=.012, hop=.055, nod=3, stance=.34)


def gait(g):
    def f(t):
        p = t / (2 * math.pi)
        d = {}
        for n, sd, q in (("L", 1, p), ("R", -1, p + .5)):
            d["thigh." + n] = (g["hip"](q), g["adduct"] * sd, 0)
            d["shin." + n] = (g["knee"](q), 0, 0)
            d["foot." + n] = (g["foot"](q), -g["adduct"] * sd, 0)
            a = q + .5 - .03  # o braco acompanha a perna oposta, com pequeno atraso
            d["upperarm." + n] = (g["swing"](a), g["open"](a) * sd, 0)
            d["forearm." + n] = (g["elbow"](a - .04), g["cross"](a - .04) * sd, 0)
        c = lambda lag=0: math.cos(2 * math.pi * (p - lag))        # +1 = perna esquerda a frente
        b = lambda lag=0: math.cos(4 * math.pi * (p - .10 - lag))  # +1 = peso cai em cada passo
        side = math.sin(2 * math.pi * (p + .02))                   # +1 = peso na perna esquerda
        le, y, w, r, nod = g["lean"], g["yaw"], g["twist"], g["roll"], g["nod"]
        d["pelvis"] = (le * .15, r * side, -y * c())
        d["spine"] = (le * .45 + nod * b(.02), -r * .9 * side, (y + w * .35) * c(.02))
        d["chest"] = (le * .40 + nod * .6 * b(.05), -r * .5 * side, w * .65 * c(.05))
        d["head"] = (-le * .80 - nod * 1.2 * b(.09), r * .4 * side, -w * .9 * c(.06))
        u = (p % .5) / .5
        air = math.sin(math.pi * (u - .74) / .26) if u > .74 else 0
        return d, (g["sway"] * side, 0, g["hop"] * air)
    return f


def soles(rig):
    """Altura e avanco do ponto mais baixo de cada pe na pose atual."""
    bpy.context.view_layer.update()
    out = []
    for n, s in (("L", 1), ("R", -1)):
        pb = rig.pose.bones["foot." + n]
        M = pb.matrix @ pb.bone.matrix_local.inverted()
        out.append(min(((M @ Vector((s * .09, y, 0))) for y in (.075, -.03, -.150)), key=lambda v: v.z))
    return out


def make_gait(rig, name, length, g):
    """Assenta o pe mais baixo no chao em cada quadro: o sobe e desce do corpo vem das pernas."""
    rig.animation_data.action = None
    n, poses, ankle = round(length * FPS), [], []
    for f in range(n):
        rots, root = gait(g)(2 * math.pi * f / n)
        set_pose(rig, rots, (root[0], root[1], 0), key=False)
        ft = soles(rig)
        ankle.append(rig.pose.bones["foot.L"].head.y)
        poses.append((rots, (root[0], root[1], root[2] - min(v.z for v in ft))))
    zs = [r[2] for _, r in poses]
    poses = [(d, (r[0], r[1], (zs[i - 1] + 2 * zs[i] + zs[(i + 1) % n]) / 4)) for i, (d, r) in enumerate(poses)]
    i0, i1 = round(.08 * n), round(g["stance"] * n)  # trecho em que o pe esquerdo esta apoiado
    print("PASSO", name, "velocidade natural %.2f m/s" % ((ankle[i1] - ankle[i0]) * FPS / (i1 - i0)), "altura", round(min(zs), 3), round(max(zs), 3))
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data.action = act
    for f in range(n + 1):
        set_pose(rig, *poses[f % n], f)


def make(rig, name, length, fn, step=3):
    rig.animation_data_create()
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data.action = act
    n = int(length * FPS)
    for f in list(range(0, n, step)) + [n]:
        rots, root = fn(2 * math.pi * f / n)
        set_pose(rig, rots, root, f)


def build(rig):
    s, c = math.sin, math.cos

    def idle(t):
        b = s(t)
        d = arms((0, 9 + 1.5 * b, 0), fl=(-13 - 2 * b, -7, 0))
        d.update({"chest": (1.5 * b, 0, 0), "spine": (1 * b, 0, 0), "head": (-2 * b, 0, 4 * s(t)),
                  "thigh.L": (0, -7, 0), "thigh.R": (0, 7, 0), "foot.L": (0, 7, 14), "foot.R": (0, -7, -14)})
        return d, (0, 0, -.003 + .003 * b)

    def wave(t):
        d, r = idle(t)
        d["upperarm.R"] = (0, 64, 0)
        d["forearm.R"] = (0, 46 + 18 * s(3 * t), 0)
        d["head"] = (0, 5, 0)
        return d, r

    def hips(t):  # maos na cintura
        d, r = idle(t)
        d.update(arms((14, -16, 0), fl=(-18, 88, 0)))
        d["chest"] = (-3 + 1.5 * s(t), 0, 0)
        return d, r

    make(rig, "parado", 3.0, idle)
    make_gait(rig, "andar", .90, WALK)
    make_gait(rig, "correr", .60, RUN)
    make(rig, "acenar", 2.4, wave, 2)
    make(rig, "maos_na_cintura", 3.0, hips)
