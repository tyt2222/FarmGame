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
        if pb.name.startswith("skirt"):  # sentado, a barra cai sobre as canelas e murcha de frente para tras
            depth = max(range(3), key=lambda i: abs(M.col[i].y))
            pb.scale = [1 - .42 * min(1, r[0] / 50) if i == depth else 1 for i in range(3)]
            if key: pb.keyframe_insert("scale", frame=frame)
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
    foot=curve((0, -15), (.09, 2), (.30, -7), (.50, 8), (.63, 6), (.78, -4), (.90, -13)),
    swing=curve((0, -24), (.22, -8), (.50, 19), (.66, 13), (.86, -14)),
    open=curve((0, 13), (.50, 5)), elbow=curve((.06, -40), (.56, -10)), cross=curve((.04, 20), (.54, 0)),
    adduct=2, lean=3, yaw=6, twist=9, roll=3.5, sway=.016, hop=0, nod=1.5, stance=.45)
RUN = dict(
    hip=curve((0, -40), (.12, -26), (.24, 4), (.38, 36), (.50, 30), (.66, -22), (.84, -58)),
    knee=curve((0, 20), (.11, 40), (.24, 27), (.38, 8), (.52, 62), (.66, 102), (.82, 70), (.93, 26)),
    foot=curve((0, -4), (.11, -16), (.24, -8), (.38, 20), (.54, 22), (.72, 2), (.88, -10)),
    swing=curve((0, -50), (.20, -30), (.44, 44), (.60, 52), (.80, 0)),
    open=curve((0, 16), (.30, 2), (.56, -10), (.80, 4)), elbow=curve((.04, -88), (.30, -62), (.58, -22), (.80, -58)),
    cross=curve((0, 44), (.30, 12), (.56, -6), (.80, 14)),
    adduct=5, lean=19, yaw=10, twist=17, roll=5, sway=.012, hop=.055, nod=3, stance=.34)


# passada masculina: quadril firme, pes um pouco afastados, bracos ao lado do corpo sem cruzar na frente
WALK_M = dict(WALK, foot=curve((0, -15), (.09, 2), (.30, -7), (.50, 17), (.63, 22), (.78, -2), (.90, -13)), adduct=-2, roll=1, sway=.008, yaw=4, twist=6,
    open=curve((0, 14), (.50, 11)), elbow=curve((.06, -24), (.56, -8)), cross=curve((.04, 3), (.54, 0)))
RUN_M = dict(RUN, foot=curve((0, -4), (.11, -16), (.24, -8), (.38, 30), (.54, 34), (.72, 4), (.88, -10)), adduct=-1, roll=1.5, sway=.006, yaw=6, twist=10,
    open=curve((0, 14), (.30, 10), (.56, 8), (.80, 11)), cross=curve((0, 8), (.30, 2), (.56, -2), (.80, 3)))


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


APOIO = (.075, -.03, -.150)                     # calcanhar e meio do pe: dao a altura do corpo
SOLA = (.12, .02, -.10, -.19, -.245)            # contorno inteiro, ate o bico do maior sapato


def soles(rig, ys=APOIO, xs=(.09,)):
    """Ponto mais baixo de cada pe na pose atual."""
    bpy.context.view_layer.update()
    out = []
    for n, s in (("L", 1), ("R", -1)):
        pb = rig.pose.bones["foot." + n]
        M = pb.matrix @ pb.bone.matrix_local.inverted()
        out.append(min((M @ Vector((s * x, y, 0)) for x in xs for y in ys), key=lambda v: v.z))
    return out


def keep_above(rig, rots, root):
    """Gira o tornozelo (ate 30 graus) para bico e calcanhar nao entrarem no chao; o resto sobe o corpo."""
    base, rots, extra = rots, dict(rots), 0.0
    for i in range(9):
        set_pose(rig, rots, root, key=False)
        bpy.context.view_layer.update()
        extra, moved = 0.0, False
        for n, s in (("L", 1), ("R", -1)):
            pb = rig.pose.bones["foot." + n]
            M = pb.matrix @ pb.bone.matrix_local.inverted()
            z, y = min(((M @ Vector((s * x, y, 0))).z, y) for x in (.03, .09, .15) for y in SOLA)
            if z >= -.001: continue
            extra = max(extra, -z)
            x0, x, ry, rz = base["foot." + n][0], *rots["foot." + n]
            # y e do sapato em repouso: negativo = bico, que sobe com o giro negativo
            new = min(max(x + math.copysign(math.degrees(math.atan2(-z, abs(y - .03))), y - .03), x0 - 30), x0 + 30)
            if i < 8 and abs(new - x) > .1:
                rots["foot." + n], moved = (new, ry, rz), True
        if not moved: break
    return rots, extra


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
    fixed = [keep_above(rig, d, r) for d, r in poses]
    lift = [e for _, e in fixed]
    lift = [max(e, (lift[i - 1] + lift[(i + 1) % n]) / 2) for i, e in enumerate(lift)]  # sem tranco
    poses = [(d, (r[0], r[1], r[2] + e)) for (d, _), (_, r), e in zip(fixed, poses, lift)]
    dip = []                              # entre dois quadros o pe descreve um arco que pode furar o chao
    for i, (d, r) in enumerate(poses):
        e, q = poses[(i + 1) % n]
        set_pose(rig, {b: tuple((x + y) / 2 for x, y in zip(d[b], e[b])) for b in d}, tuple((x + y) / 2 for x, y in zip(r, q)), key=False)
        dip.append(max(0.0, -min(v.z for v in soles(rig, SOLA, (.03, .09, .15)))))
    poses = [(d, (r[0], r[1], r[2] + max(dip[i - 1], dip[i]))) for i, (d, r) in enumerate(poses)]
    zs = [r[2] for _, r in poses]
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
    bpy.context.scene.render.fps = FPS  # sem isto o export usa 24 e tudo toca 25% mais lento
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

    def sit(lean, b=0.0):
        """Sentado no banco do barco (ver SEAT em build_boat.py), pes apoiados adiante. As maos vao para os remos no jogo."""
        d = arms((-38, 26, 0), fl=(-30, 0, 0))
        d.update({"pelvis": (lean * .30, 0, 0), "spine": (lean * .40 + b, 0, 0), "chest": (lean * .30 + b, 0, 0), "head": (-lean * .62 - b, 0, 0)})
        for n, sd in (("L", 1), ("R", -1)):
            # as pernas partem da bacia: descontam a inclinacao dela para os pes nao sairem do lugar
            d["thigh." + n] = (-80 - lean * .30, -5 * sd, 0)
            d["shin." + n] = (58, 3 * sd, 0)
            d["foot." + n] = (16, 2 * sd, 0)
            d["skirt." + n] = (60, 0, 0)
        return d, (0, 0, -.235)

    def chair(t, thigh=-84, shin=86):
        """Sentado em banco ou cadeira: canelas a prumo (cabem debaixo da mesa e antes do balcao) e maos no colo."""
        d, root = sit(2, 1.2 * s(t))
        d.update(arms((-26, 14, 0), fl=(-46, -8, 0)))
        for n, sd in (("L", 1), ("R", -1)):
            d["thigh." + n] = (thigh, -5 * sd, 0)
            d["shin." + n] = (shin, 3 * sd, 0)
            d["foot." + n] = (-2 - thigh - shin, 2 * sd, 0)
        return d, root

    def sitting_down(t, thigh=-84, shin=86):
        """De pe a sentado, com os pes no lugar: a canela fica a prumo e o corpo vai a frente antes de descer (ver SitDown, no jogo)."""
        u = t / (2 * math.pi)
        k = u * u * (3 - 2 * u)
        a, _ = idle(0)
        b, root = chair(0, thigh, shin)
        d = {n: tuple(x + (y - x) * k for x, y in zip(a.get(n, (0, 0, 0)), b.get(n, (0, 0, 0)))) for n in set(a) | set(b)}
        over = math.sin(math.pi * k)
        for n, r in (("spine", 13), ("chest", 11), ("head", -14), ("upperarm.L", -20), ("upperarm.R", -20)):
            v = d.get(n, (0, 0, 0))
            d[n] = (v[0] + r * over, v[1], v[2])
        drop = (1 - math.cos(math.radians(thigh * k))) / (1 - math.cos(math.radians(thigh)))
        return d, (0, 0, root[2] * drop)

    def board(t, lead, trail):
        """Passa pela borda do barco: a perna 'lead' vai primeiro. Comeca e termina em pe. Ver Boat.climb."""
        def step(lean, legs, arm, fore, root):
            d = arms((arm, 28, 0), fl=(fore, 0, 0))
            d.update({"pelvis": (lean * .2, 0, 0), "spine": (lean * .5, 0, 0), "chest": (lean * .3, 0, 0), "head": (-lean * .55, 0, 0)})
            for n, sd, (th, kn, ft, sk) in ((lead, 1 if lead == "L" else -1, legs[0]), (trail, 1 if trail == "L" else -1, legs[1])):
                d["thigh." + n] = (th, -5 * sd, 0)
                d["shin." + n] = (kn, 3 * sd, 0)
                d["foot." + n] = (ft, 2 * sd, 0)
                d["skirt." + n] = (sk, 0, 0)
            return d, (0, 0, root)
        keys = [(0.0, idle(0)),
                (0.30, step(32, ((-32, 48, -14, 0), (-32, 48, -14, 0)), -55, -25, -.07)),
                (0.58, step(36, ((-105, 108, 0, 40), (-8, 22, -14, 0)), -48, -20, -.03)),
                (0.88, step(28, ((-85, 45, 4, 30), (18, 105, 10, 0)), -40, -30, -.04)),
                (1.22, step(20, ((-30, 44, -12, 24), (-42, 76, -22, 25)), -32, -22, -.09)),
                (1.60, idle(0))]
        u = t / (2 * math.pi) * 1.6
        i = 0
        while i < len(keys) - 2 and u > keys[i + 1][0]:
            i += 1
        (t0, (d0, r0)), (t1, (d1, r1)) = keys[i], keys[i + 1]
        k = min(1.0, max(0.0, (u - t0) / (t1 - t0)))
        k = k * k * (3 - 2 * k)
        mix = lambda p, q: tuple(x + (y - x) * k for x, y in zip(p, q))
        return {n: mix(d0.get(n, (0, 0, 0)), d1.get(n, (0, 0, 0))) for n in set(d0) | set(d1)}, mix(r0, r1)

    # ---- pesca. As maos vao para a vara no jogo (fishing.gd); aqui fica o corpo
    def stand(lean, crouch=6, twist=0, head=None):
        d, _ = idle(0)
        d.update({"spine": (lean * .55, 0, twist * .5), "chest": (lean * .45, 0, twist * .5), "head": (-lean * .6 if head is None else head, 0, -twist * .8)})
        for n, sd in (("L", 1), ("R", -1)):
            d["thigh." + n] = (-crouch, -9 * sd, 0)
            d["shin." + n] = (2 * crouch, 0, 0)
            d["foot." + n] = (-crouch, 9 * sd, 14 * sd)
        return d, (0, 0, -.52 * (1 - math.cos(math.radians(crouch))) - .006)

    def keyed(length, keys):
        def fn(t):
            u = t / (2 * math.pi) * length
            i = 0
            while i < len(keys) - 2 and u > keys[i + 1][0]: i += 1
            (t0, (d0, r0)), (t1, (d1, r1)) = keys[i], keys[i + 1]
            k = min(1.0, max(0.0, (u - t0) / (t1 - t0)))
            k = k * k * (3 - 2 * k)
            mix = lambda p, q: tuple(x + (y - x) * k for x, y in zip(p, q))
            return {n: mix(d0.get(n, (0, 0, 0)), d1.get(n, (0, 0, 0))) for n in set(d0) | set(d1)}, mix(r0, r1)
        return fn

    def windup(t):
        d, r = stand(-11 + 1.5 * s(2 * t), 9 + s(2 * t), -22)
        d["upperarm.L"], d["forearm.L"] = (-48, 12, 0), (-30, 0, 0)  # o braco livre aponta para o alvo
        return d, r

    def show(t):
        d, r = stand(-5, 5 + 4 * s(2 * t), 4 * s(t), -4)
        d["head"] = (-5, 6 * s(t), 5 * s(t))
        return d, r

    up, _ = sit(3)
    rise = dict(up)
    rise.update({"pelvis": (14, 0, 0), "spine": (20, 0, 0), "chest": (12, 0, 0), "head": (-24, 0, 0)})
    for n in "LR": rise["thigh." + n], rise["shin." + n], rise["foot." + n], rise["skirt." + n] = (-80, 0, 0), (84, 0, 0), (-18, 0, 0), (30, 0, 0)
    make(rig, "levantar", .9, keyed(.9, [(0, sit(3)), (.36, (rise, (0, 0, -.20))), (.9, idle(0))]), 2)
    make(rig, "pescar_espera", 3.0, lambda t: stand(4 + 1.2 * s(t), 7 + .8 * s(t), 1.5 * s(t)))
    make(rig, "pescar_armar", 1.2, windup)
    make(rig, "pescar_lancar", .9, keyed(.9, [(0, stand(-13, 10, -24)), (.10, stand(-16, 12, -26)), (.28, stand(25, 17, 12)), (.50, stand(12, 10, 5)), (.9, stand(4, 7))]), 1)
    make(rig, "pescar_fisgar", .5, keyed(.5, [(0, stand(6, 9)), (.10, stand(12, 12)), (.28, stand(-17, 20)), (.5, stand(-10, 18))]), 1)
    make(rig, "pescar_puxar", 1.1, lambda t: stand(-10 + 5 * s(t), 18 + 3 * c(t), 6 * s(t)), 2)
    make(rig, "pescar_mostrar", 1.6, show, 2)
    make(rig, "pescar_triste", 1.5, keyed(1.5, [(0, stand(-6, 12)), (.25, stand(10, 9, 0, 14)), (.55, stand(17, 8, 8, 24)), (.85, stand(17, 8, -8, 24)), (1.1, stand(14, 8, 5, 20)), (1.5, stand(3, 6))]), 2)

    make(rig, "parado", 3.0, idle)
    make(rig, "embarcar_L", 1.6, lambda t: board(t, "L", "R"), 2)
    make(rig, "embarcar_R", 1.6, lambda t: board(t, "R", "L"), 2)
    make(rig, "sentado", 3.0, lambda t: sit(3, 1.2 * s(t)))
    make(rig, "sentado_cadeira", 3.0, chair)
    make(rig, "sentar_cadeira", .8, sitting_down)
    make(rig, "sentar_banqueta", .8, lambda t: sitting_down(t, -66, 112))
    make(rig, "sentado_banqueta", 3.0, lambda t: chair(t, -66, 112))      # alta: pes recolhidos debaixo dela, sem furar o balcao
    # fase 0 = remos la na frente, prontos para a puxada; metade do ciclo = tronco para tras, maos no peito
    make(rig, "remar", 1.6, lambda t: sit(6 + 21 * c(t - .12) + 3 * c(2 * t)), 2)
    make_gait(rig, "andar", .90, WALK)
    make_gait(rig, "correr", .60, RUN)
    make_gait(rig, "andar_m", .90, WALK_M)
    make_gait(rig, "correr_m", .60, RUN_M)
    make(rig, "acenar", 2.4, wave, 2)
    make(rig, "maos_na_cintura", 3.0, hips)
