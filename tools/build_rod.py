"""As partes da vara de pesca e a bancada do Otto: game/assets/rod.glb. As pecas sao as da oficina, em tools/houses/rod.py.
Uso: python tools/dev.py modelo vara. No jogo: RodParts (rod_parts.gd) monta a vara; RodBench troca as partes.

Todas no espaco da vara de pe (origem no meio do punho); so a manivela tem a origem no eixo dela (Fishing.CRANK). canico e fio tem a
forma "curva", a vara vergada. fio_C_L e carretel_M_L: a linha L no canico C e no molinete M."""
import math, os, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_houses as H

PIVOT = V((.037, -H.R_AXIS, H.R_UP))
KINDS = "ABC"


def flex(co):      # a mesma curva de fishing.gd (TIP_BENT)
    k = max(0, (co.z - .20) / (H.R_TIP - .20))
    return V((0, -.40 * k ** 2, -.20 * k ** 2.6))


def part(name, draw, bends=False, sheet="vara"):
    m = {}
    draw(m)
    ob = H.B.finish(m["t_" + sheet], name)
    if bends:
        ob.shape_key_add(name="Basis")
        key = ob.shape_key_add(name="curva")
        for v, d in zip(ob.data.vertices, key.data): d.co = v.co + flex(v.co)


def bench(m):
    """O tampo, deitado em X, com um couro no meio onde fica a vara, a morsa e uns carreteis."""
    g = H.tex(m, "sucata")
    for k in range(8):
        y = -.62 + k * .235
        H.plank_(g, V((-1.5, y, -.034 - .004 * (k % 2))), V((1.5, y, -.034 - .004 * (k % 2))), .229, .06, H.Z, (H.Q_PLANK2, H.Q_WET, H.Q_PLANK2)[k % 3], seed=k)
    H.plank_(g, V((-1.5, -.76, -.05)), V((1.5, -.76, -.05)), .05, .11, H.Z, H.Q_BARK)
    H.plank_(H.tex(m, "vara"), V((-.86, -.075, .001)), V((.72, -.075, .001)), .46, .016, H.Z, H.V_LEATHER)
    H.vise(m, V((.10, .40, 0)), V((-.34, -.94, 0)).normalized(), 1.0)
    H.rod_spool(m, V((-.02, -.45, 0)), -H.Y, "B")
    H.rod_spool(m, V((-.15, -.42, 0)), -H.Y, "A")


bpy.ops.wm.read_factory_settings(use_empty=True)
H.B.MAT = bpy.data.materials.new("rod")
O, F = V((0, 0, 0)), -H.Y
for i, k in enumerate(KINDS):
    part("canico_%d" % i, lambda m: H.rod_cane(m, O, F, k), True)
    part("cabo_%d" % i, lambda m: H.rod_cane(m, O, F, k, .40))      # so o cabo, para o icone
    part("molinete_%d" % i, lambda m: H.rod_reel(m, O, F, k, "A", "corpo"))
    part("manivela_%d" % i, lambda m: H.rod_reel(m, -PIVOT, F, k, "A", "manivela"))
    part("rolo_%d" % i, lambda m: H.rod_spool(m, O, F, k))
    for j, l in enumerate(KINDS):
        part("fio_%d_%d" % (i, j), lambda m: H.rod_line(m, O, F, l, k), True)
        part("carretel_%d_%d" % (i, j), lambda m: H.rod_reel(m, O, F, k, l, "linha"))
for sheet in ("sucata", "vara", "ferraria"):
    part("bancada_" + sheet, bench, sheet=sheet)
bpy.ops.export_scene.gltf(filepath=os.path.join(H.B.ROOT, "..", "game", "assets", "rod.glb"), export_format="GLB", export_yup=True,
                          export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("EXPORT_OK vara")
