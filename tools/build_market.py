"""Gera game/assets/market.glb: a faca da peixeira (o calcamento da praca e do terrain.gdshader).
Uso: blender -b --factory-startup -P tools/build_market.py

faca tem a origem no punho e a lamina em +Y. Ver Market em market.gd.
"""
import os, sys
import bpy
from mathutils import Vector as V

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_boat as B
import build_shore as S

P = lambda x, y, z: V((x, y, z))
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def knife():
    g = S.Mesh()
    g.beam([P(0, -.06, 0), P(0, .08, 0)], (.035, .03), 3, up=Z)                       # cabo
    g.beam([P(0, .08, 0), P(0, .095, 0)], (.04, .036), 1, up=Z)
    g.loft([[P(-.004, y, -.018), P(.004, y, -.018), P(.004, y, w), P(-.004, y, w)] for y, w in ((.095, .032), (.25, .030), (.31, .004))], 0)
    S.mark(B.finish(g, "faca"))


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B.MAT = bpy.data.materials.new("market")
    knife()
    for ob in bpy.data.objects:
        print("TRIS", ob.name, sum(len(p.vertices) - 2 for p in ob.data.polygons))
    bpy.ops.export_scene.gltf(filepath=os.path.join(B.ROOT, "..", "game", "assets", "market.glb"), export_format="GLB", export_yup=True,
                              export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    print("EXPORT_OK mercado")
