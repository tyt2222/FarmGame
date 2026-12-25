"""O que boia no mar e o gancho que puxa: game/assets/salvage.glb. As pecas sao as da oficina, em tools/houses/salvage.py.
Uso: python tools/dev.py modelo sucata. No jogo: Flotsam (o que boia) e Hook (o gancho)."""
import os, sys
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_houses as H

PARTS = {"tabuas": H.drift_plank, "tora": H.drift_log, "feixe": H.drift_bundle, "caixote": H.crate_plain, "caixote_azul": H.crate_blue, "barril": H.cask,
         "gancho_A": H.grapnel, "gancho_B": H.wood_grapnel, "gancho_C": H.boat_hook}

bpy.ops.wm.read_factory_settings(use_empty=True)
H.B.MAT = bpy.data.materials.new("salvage")
for name, draw in PARTS.items():
    m = {}
    draw(m, H.P(0, 0, 0), -H.Y)
    H.B.finish(m["t_sucata"], name)
m = {}
H.teddy(m, H.P(0, 0, 0), -H.Y, 1)      # o ursinho da Nina: o mesmo da cama dela, com a pintura de pelucia.png
H.B.finish(m["t_pelucia"], "ursinho")
bpy.ops.export_scene.gltf(filepath=os.path.join(H.B.ROOT, "..", "game", "assets", "salvage.glb"), export_format="GLB", export_yup=True,
                          export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("EXPORT_OK sucata")
