"""Yildirim cafe set LOD: the shared CC0 cafe_set.glb (table and two folding chairs, ~3k triangles) collapse-decimated
to about 1.1k for the many terrace sets of the Yildirim start straight (High day budget 420k with cars beside the camera).

Run: blender.exe -b --factory-startup -P assets_src/world/tracks/istanbul_yildirim/decimate_cafe.py -- <in.glb> <out.glb> [target]
"""
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]
target = int(argv[2]) if len(argv) > 2 else 1100
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
objs = [o for o in bpy.data.objects if o.type == "MESH"]
tris0 = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)
for o in objs:
    m = o.modifiers.new("dec", "DECIMATE")
    m.ratio = min(1.0, target / float(tris0))
    m.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)
tris1 = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=False, export_apply=True)
print("RESULT tris %d -> %d" % (tris0, tris1))
