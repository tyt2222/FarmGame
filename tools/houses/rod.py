"""As partes da vara de pesca (vara.png): canico, molinete e linha, em tres versoes cada.
Tudo no espaco da vara de pe: origem no meio do punho, Z para a ponta, a frente (f) para o lado do molinete e da linha. As medidas
do canico (ponta, curva) e o eixo do molinete sao iguais em todas as versoes, para qualquer combinacao encaixar."""
V_WOOD, V_MAHOGANY, V_BAMBOO, V_NODE = px(0, 0, 64, 16), px(0, 16, 64, 16), px(0, 32, 64, 16), px(0, 48, 64, 8)
V_CORK, V_CLOTH, V_LEATHER, V_IRON, V_BRASS, V_SHADE = (px(0, y, 64, 12) for y in (56, 68, 80, 92, 104, 116))
V_RED, V_BLUE, V_PALE = px(64, 0, 64, 16), px(64, 16, 64, 16), px(64, 68, 64, 16)
V_LINES = {k: px(64, y, 64, 12) for k, y in (("A", 32), ("B", 44), ("C", 56))}
R_TIP, R_AXIS, R_UP = 1.10, .088, .135              # altura da ponta; o eixo do molinete: a frente do punho e em que altura


def rod_at(c, f):
    """Um ponto do canico: altura e quanto a frente do meio dele (ja curvado)."""
    return lambda z, out=0.0: c + Z * z + f * (.15 * max(0, z / R_TIP) ** 2.1 + out)


def rod_cane(m, c, f, kind, top=9.0):
    """top: corta o canico nesta altura, para ver o cabo de perto."""
    g, x, p = tex(m, "vara"), Z.cross(f), rod_at(c, f)
    def tb(zs, radii, uv, n=8):
        k = [i for i, z in enumerate(zs) if z <= top]
        if len(k) < 2: return
        tubo(g, [p(zs[i]) for i in k], [radii[i] for i in k] if isinstance(radii, list) else radii, x, uv, n)
    band = lambda z, r, uv, h=.012: tb([z - h, z - h * .8, z + h * .8, z + h], [r - .003, r + .0045, r + .0045, r - .003], uv)
    def guide(z, shaft, r, uv):
        if z > top: return
        band(z, shaft, uv, .014)
        ring_(g, p(z, shaft + r + .010), r, .0052, Z, uv)
        tubo(g, [p(z, shaft - .002), p(z, shaft + .012)], .0075, x, uv, 6)
    if kind == "A":                                  # do antigo pescador: madeira gasta e pano enrolado
        tb([-.176, -.168, -.134, -.112], [.024, .036, .038, .031], V_WOOD)
        tb([-.114, .070], .0305, V_CLOTH)
        for i in range(5): tb([-.108 + i * .036, -.104 + i * .036, -.080 + i * .036, -.076 + i * .036], [.030, .0355, .0355, .030], V_CLOTH)
        tb([.066, .080, .175, .212], [.032, .0375, .036, .026], V_WOOD)
        tb([.21, .36, .52, .68, .84, .98, 1.10], [.0240, .0230, .0210, .0190, .0165, .0145, .0115], V_WOOD)
        for z, s, r in ((.250, .0240, .017), (.50, .0215, .014), (.74, .0180, .012), (.94, .0150, .010)): guide(z, s, r, V_IRON)
        band(1.092, .0125, V_IRON, .014)
    elif kind == "B":                                # bambu: gomos claros, cabo de cortica
        tb([-.178, -.171, -.150, -.142], [.020, .031, .032, .027], V_NODE)
        tb([-.146, -.136, -.06, .02, .064, .074], [.026, .0325, .0345, .0335, .0325, .026], V_CORK, 10)
        band(.082, .0285, V_RED, .010)
        cuts = [.079, .205, .335, .465, .59, .71, .825, .93, 1.02, 1.10]
        rad = lambda z: .0265 - .0165 * (z / 1.10) ** 1.1
        for a, b in zip(cuts, cuts[1:]):
            tb([a, a + .012, (a + b) / 2, b - .012, b], [rad(a) + .0035, rad(a) + .0005, rad((a + b) / 2) - .001, rad(b) + .0005, rad(b) + .0035], V_BAMBOO)
        for z in cuts[1:-1]: tb([z - .006, z - .004, z + .004, z + .006], [rad(z) + .001, rad(z) + .0055, rad(z) + .0055, rad(z) + .001], V_NODE)
        for z, r in ((.270, .015), (.525, .013), (.765, .011), (.975, .009)): guide(z, rad(z) - .001, r, V_RED)
        band(1.092, .0110, V_RED, .012)
    else:                                            # alto-mar: grosso, envernizado, com latao
        tb([-.172, -.166, -.143, -.134], [.022, .031, .035, .031], V_BRASS)
        tb([-.138, -.128, .058, .068], [.028, .0335, .0345, .029], V_LEATHER, 10)
        for z in (-.092, -.036, .020): band(z, .0345, V_SHADE, .007)
        band(.078, .0345, V_BRASS, .014)
        tb([.088, .100, .180, .222], [.031, .0355, .0335, .0265], V_MAHOGANY)
        tb([.218, .38, .54, .70, .85, .98, 1.10], [.0245, .0238, .0226, .0210, .0188, .0168, .0140], V_MAHOGANY)
        for z, s, r in ((.250, .0242, .020), (.53, .0229, .018), (.76, .0206, .015), (.955, .0172, .012)): guide(z, s, r, V_BRASS)
        band(1.088, .0150, V_BRASS, .016)


def spokes_(g, c, x, f, r, n, t, uv):
    """Roda aberta: aro, raios e cubo."""
    ring_(g, c, r, t * 1.35, x, uv)
    for k in range(n):
        d = f * math.cos(math.tau * k / n + .3) + Z * math.sin(math.tau * k / n + .3)
        tubo(g, [c + d * .012, c + d * r], t * .85, x, uv, 6)
    tubo(g, [c - x * .008, c + x * .008], .017, f, uv, 8)


def rod_reel(m, c, f, kind, line="A", only=""):
    """Molinete no eixo, com a linha enrolada e a manivela em +x. only: so "corpo", "linha" ou "manivela", para o jogo montar."""
    g, x = tex(m, "vara"), Z.cross(f)
    o = c + f * R_AXIS + Z * R_UP
    body, wound, turns = (only in ("", k) for k in ("corpo", "linha", "manivela"))
    ax = lambda a, b, r, uv, n=14: (wound if uv is V_LINES[line] else body) and tubo(g, [o + x * a, o + x * (a + .003), o + x * (b - .003), o + x * b], [r - .004, r, r, r - .004], f, uv, n)
    def crank(at, knob, metal, reach=.052):
        if not turns: return
        tubo(g, [o + x * (at - .010), o + x * (at + .010)], .0125, f, metal, 8)
        a = o + x * (at + .004)
        tubo(g, [a, a - Z * reach], [.0085, .0070], x, metal, 6)
        k = a - Z * reach
        tubo(g, [k, k + x * .006, k + x * .014, k + x * .040, k + x * .048], [.008, .012, .017, .018, .011], f, knob, 8)
    foot = lambda metal, w: body and tubo(g, [c + f * .026 + Z * R_UP, o - f * .012], [w * 1.15, w], x, metal, 6)
    if kind == "A":                                  # madeira e ferro
        for s in (-1, 1):
            ax(s * .028 - .008, s * .028 + .008, .064, V_WOOD)
            ax(s * .028 - .004, s * .028 + .004, .0675, V_IRON)
            ax(s * .038 - .003, s * .038 + .003, .020, V_IRON, 8)
        ax(-.022, .022, .050, V_LINES[line])
        foot(V_IRON, .015)
        crank(.046, V_WOOD, V_IRON)
    elif kind == "B":                                # latao aberto: leve e rapido
        for s in (-1, 1) if body else (): spokes_(g, o + x * s * .024, x, f, .066, 6, .0062, V_BRASS)
        ax(-.018, .018, .046, V_LINES[line])
        foot(V_BRASS, .012)
        crank(.036, V_RED, V_BRASS, .058)
    else:                                            # tambor largo de alto-mar
        for s in (-1, 1):
            ax(s * .044 - .010, s * .044 + .010, .062, V_BLUE, 16)
            ax(s * .034 - .004, s * .034 + .004, .0665, V_BRASS, 16)
            ax(s * .055 - .003, s * .055 + .003, .030, V_BRASS, 10)
        ax(-.031, .031, .046, V_LINES[line])
        for k in range(4) if body else ():           # colunas que juntam os dois lados
            d = f * math.cos(math.tau * k / 4 + .8) + Z * math.sin(math.tau * k / 4 + .8)
            tubo(g, [o + d * .058 - x * .036, o + d * .058 + x * .036], .0055, f, V_BRASS, 6)
        foot(V_BRASS, .019)
        crank(.064, V_LEATHER, V_BRASS, .060)
        if not turns: return
        a = o + x * .068                             # contrapeso
        tubo(g, [a, a + Z * .034], [.0080, .0070], x, V_BRASS, 6)
        tubo(g, [a + Z * .030, a + Z * .036, a + Z * .048, a + Z * .054], [.007, .012, .012, .007], x, V_BRASS, 8)


def rod_spool(m, c, f, kind):
    """A linha guardada: o carretel, para o cartao da peca."""
    g, x = tex(m, "vara"), Z.cross(f)
    rim, hub = {"A": (V_PALE, V_WOOD), "B": (V_MAHOGANY, V_IRON), "C": (V_BLUE, V_BRASS)}[kind]
    tk = lambda zs, rs, uv, n=14: tubo(g, [c + Z * z for z in zs], rs, f, uv, n)
    tk([0, .004, .014, .018], [.044, .050, .050, .044], rim)
    tk([.082, .086, .096, .100], [.044, .050, .050, .044], rim)
    tk([.016, .024, .050, .076, .084], [.038, .0445, .0465, .0445, .038], V_LINES[kind])
    tk([.098, .104, .106], [.017, .017, .012], hub, 10)
    out = f * .85 + x * .53                          # a ponta solta
    tubo(g, [c + out * .046 + Z * .040, c + out * .058 + Z * .022, c + out * .066 + Z * .004, c + out * .10 + Z * .004], .0038, out.cross(Z).normalized(), V_LINES[kind], 6)


def rod_line(m, c, f, kind, cane="A", top=9.0):
    """A linha que corre do molinete pelos passadores, ate a ponta."""
    g, x, p = tex(m, "vara"), Z.cross(f), rod_at(c, f)
    stops = {"A": ((.250, .051), (.50, .0455), (.74, .040), (.94, .035)), "B": ((.270, .048), (.525, .0425), (.765, .036), (.975, .030)),
             "C": ((.250, .0540), (.53, .0520), (.76, .0456), (.955, .0392))}[cane]
    pts = [c + f * (R_AXIS - .010) + Z * (R_UP + .046)]
    for z, o in stops + ((R_TIP - .006, .016),):
        a, q = pts[-1], p(z, o)
        pts += [a.lerp(q, .5) + f * .006, q]
    pts = [q for q in pts if (q - c).z <= top]
    if len(pts) > 1: tubo(g, pts, {"A": .0038, "B": .0052, "C": .0036}[kind], x, V_LINES[kind], 5)


def lean_(m, draw, deg, turn=0):
    """Desenha, vira em volta do eixo e deita para o lado, so para caber na folha."""
    draw()
    r = Matrix.Rotation(math.radians(deg), 3, "Y") @ Matrix.Rotation(math.radians(turn), 3, "Z")
    for g in m.values(): bmesh.ops.rotate(g.bm, verts=g.bm.verts[:], cent=(0, 0, 0), matrix=r)


def rod_whole(m, c, f, cane, reel, line, top=9.0):
    rod_cane(m, c, f, cane, top)
    rod_line(m, c, f, line, cane, top)
    rod_reel(m, c, f, reel, line)


OFICINA.update({
    "vara": {k: lambda m, c, f, k=k: lean_(m, lambda: rod_whole(m, c, f, k, k, k), 42, 70) for k in "ABC"},
    "canico": {k: lambda m, c, f, k=k: lean_(m, lambda: rod_cane(m, c, f, k, .40), 30, 55) for k in "ABC"},
    "molinete": {k: lambda m, c, f, k=k: turned_(m, lambda: rod_reel(m, c, f, k, k), -52) for k in "ABC"},
    "linha": {k: lambda m, c, f, k=k: rod_spool(m, c, f, k) for k in "ABC"},
})
