"""stage1: body + glass + wheels only (shape iteration)."""
import json, os, sys, math
import bpy
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import body_engine as PB
import parts as PP
argv = sys.argv[sys.argv.index("--") + 1:]
cfg = json.load(open(argv[0]))
bpy.ops.wm.read_factory_settings(use_empty=True)
P = PB.Platform(cfg)
mats = PP.materials()
body = PB.build_cage(P)
PB.subdivide(body, cfg["subd_levels"])
wheel_pos = [tuple(w) for w in cfg["wheels"]]
lip, liner = PB.arches_with_lip(body, wheel_pos, cfg["arch"]["radius_pad"], cfg["arch"]["width"])
import bpy
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True); lip.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = "Body"
body.data.materials.clear(); body.data.materials.append(mats["M_Paint"])
liner.data.materials.append(mats["Arch"])
glass = PP.split_glazing(body, cfg["glazing"], mats)
print("dims", tuple(body.dimensions))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=argv[1], export_format="GLB", use_selection=True, export_apply=True, export_normals=True, export_materials="EXPORT")
