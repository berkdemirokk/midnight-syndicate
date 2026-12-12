"""Aurelion: removes the dark trim patch on the top of the nose (the source body's old centre lamp glass, left as a dark
housing by apply_signatures): it read as a sticker-like dark badge plate under the light blade. Every LOD, last "post" step.
blender -b --factory-startup -P aurelion_nose.py -- [lod ...]"""
import os
import sys

import bmesh
import bpy

CAR = "bosfor_yildirim"
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for lod in [int(a) for a in argv] or [0, 1, 2, 3]:
    path = os.path.join(ROOT, "game", "assets", "vehicles", CAR, "%s_lod%d.glb" % (CAR, lod))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    trim = bpy.data.objects["trim"]
    if trim.get("nose_clean") == 1:
        continue
    bm = bmesh.new()
    bm.from_mesh(trim.data)
    names = [m.name if m else "" for m in trim.data.materials]
    mw = trim.matrix_world
    kill = [f for f in bm.faces if names[f.material_index] == "M_Trim" and f.normal.z > 0.8
            and abs((mw @ f.calc_center_median()).x) < 0.30 and -1.92 < (mw @ f.calc_center_median()).y < -1.70
            and 0.44 < (mw @ f.calc_center_median()).z < 0.56]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(trim.data)
    bm.free()
    print("[nose] lod%d faces removed: %d" % (lod, len(kill)))
    trim["nose_clean"] = 1
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_materials="EXPORT",
                              export_extras=True, export_apply=False, export_yup=True, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False,
                              export_copyright="\"Hypercar\" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0, modified")
