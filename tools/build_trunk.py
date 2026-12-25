"""O bau do jogador: game/assets/trunk.glb, com "bau" (a caixa) e "bau_tampa" (origem na dobradica). As versoes sao as da oficina, em
tools/houses/trunk.py. Uso: python tools/dev.py modelo bau. No jogo: Trunk (game/scripts/places/trunk.gd)."""
import os, sys
import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_houses as H

KIND = "A"
bpy.ops.wm.read_factory_settings(use_empty=True)
H.B.MAT = bpy.data.materials.new("trunk")
m = {}
H.trunk_box(m, H.P(0, 0, 0), -H.Y, KIND)
H.B.finish(m["t_bau"], "bau")
m = {}
H.trunk_lid(m, H.P(0, 0, 0), -H.Y, H.Z, KIND)
_, d, h = H.TRUNKS[KIND]["size"]
H.B.finish(m["t_bau"], "bau_tampa").location = H.P(0, d / 2, h + .007)
bpy.ops.export_scene.gltf(filepath=os.path.join(H.B.ROOT, "..", "game", "assets", "trunk.glb"), export_format="GLB", export_yup=True,
                          export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
print("EXPORT_OK bau")
